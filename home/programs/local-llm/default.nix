{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.local-llm;

  # Pinned past Qwen4 support (ggml-org/llama.cpp#33626, merged 2026-12-03),
  # which nixpkgs' build 12977 may or may not include.
  llama-cpp = (pkgs.llama-cpp.override { vulkanSupport = true; }).overrideAttrs (old: {
    version = "b13056";
    src = pkgs.fetchFromGitHub {
      owner = "ggml-org";
      repo = "llama.cpp";
      tag = "b13056";
      hash = "sha256-lE/w4gO6np/FBDVaSpweU2KAUsB+mnbMJX4Kbk7MJbo=";
    };
    npmDepsHash = "sha256-ogXf1Ay3TnCLbkMcXVHdZhxL3PzJdlMT+RyXpcy/Qrw=";
    cmakeFlags = old.cmakeFlags ++ [ "-DLLAMA_BUILD_NUMBER=13056" ];
  });

  gufo = pkgs.callPackage ./gufo.nix { };

  models = lib.mapAttrs' (
    file: _:
    lib.nameValuePair (lib.removeSuffix ".nix" file) (
      import (./models + "/${file}") { inherit config inputs pkgs; }
    )
  ) (builtins.readDir ./models);
  enabled = map (id: models.${id} // { inherit id; }) cfg.models;
  port = 9318;
  loadedId = "loaded";
  apiKeyFile = "${config.xdg.stateHome}/local-llm/api-key";

  # Each engine's entry in llama-swap's config.
  engines = {
    llama-server = model: {
      cmd = lib.concatStringsSep " " (
        [
          (lib.getExe' llama-cpp "llama-server")
          "--host 127.0.0.1"
          "--port \${PORT}"
          "--model ${model.file}"
          "--alias ${model.id}"
          "--n-gpu-layers 99"
          "--flash-attn on"
          # A subagent gets its own slot in one shared KV pool. When it
          # runs, the waiting session's slot is saved to the RAM prompt cache and
          # cleared, then restored afterwards; 2 GiB holds one full window.
          "--ctx-size ${toString model.contextWindow}"
          "--parallel 2"
          "--kv-unified"
          "--cache-ram 2048"
        ]
        ++ model.flags
      );
      checkEndpoint = "/health";
    };
    gufo = model: {
      cmd = lib.concatStringsSep " " (
        [
          "${lib.getExe (model.package or gufo)} serve --host 127.0.0.1 --port \${PORT}"
          # One session for the main agent and one for a subagent.
          "--sessions 2"
          "llm"
          "--model ${model.file}"
          "--served-model-name ${model.id}"
          "--context ${toString model.contextWindow}"
          # Enough for one full window; the default takes half of the free RAM.
          "--cache-ram-bytes ${toString (5 * 1024 * 1024 * 1024)}"
        ]
        ++ model.flags
      );
      checkEndpoint = "/ready";
    };
  };

  # llama-swap starts a model on its first request and stops it after ten idle
  # minutes. It runs one at a time: a request for another one unloads the first.
  llamaSwapConfig = (pkgs.formats.yaml { }).generate "llama-swap.yaml" {
    # Would keep requests and replies readable in its web UI.
    captureBuffer = 0;
    # Any web page can send requests to localhost, and llama-swap accepts every
    # origin.
    apiKeys = [ "\${env.LOCAL_LLM_API_KEY}" ];
    models = lib.listToAttrs (
      map (model: lib.nameValuePair model.id (engines.${model.engine} model // { ttl = 600; })) enabled
    );
    # The model that is loaded, or else the first one.
    selectors.${loadedId} = {
      strategy = "warm";
      targets = cfg.models;
      name = "Loaded model";
    };
  };

  serve = pkgs.writeShellScript "local-llm-serve" ''
    set -eu
    LOCAL_LLM_API_KEY=$(< ${lib.escapeShellArg apiKeyFile})
    export LOCAL_LLM_API_KEY
    exec ${lib.getExe pkgs.llama-swap} --listen 127.0.0.1:${toString port} --config ${llamaSwapConfig}
  '';
in
{
  options.apps.local-llm = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Run a local model server, which pi, dsh and Zed use";
    };
    models = lib.mkOption {
      type = lib.types.nonEmptyListOf (lib.types.enum (builtins.attrNames models));
      example = [ "minicpm5" ];
      description = "The models this machine can run, from ./models, the default first. One runs at a time. Qwen4 needs up to 42 GB of GPU memory, more than the T14 has.";
    };
    server = lib.mkOption {
      type = lib.types.attrs;
      readOnly = true;
      default = {
        # OpenAI's API is under /v1.
        url = "http://127.0.0.1:${toString port}";
        models = enabled;
        default = builtins.head enabled;
        # For programs that don't care which model answers: it never unloads one.
        inherit loadedId;
        # Every endpoint but /health wants the key in this file.
        inherit apiKeyFile;
      };
      description = "The server's address and models, for other programs";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      llama-cpp
    ]
    ++ lib.optional (lib.any (model: model.engine == "gufo") enabled) gufo;

    # Before the service (re)starts, which reads it.
    home.activation.localLlmApiKey = lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "writeBoundary" ] ''
      if [ ! -s ${lib.escapeShellArg apiKeyFile} ]; then
        run install -Dm600 <(head -c 32 /dev/urandom | base64) ${lib.escapeShellArg apiKeyFile}
      fi
    '';

    systemd.user.services.local-llm = {
      Unit.Description = "Local model server for ${
        lib.concatMapStringsSep ", " (model: model.name) enabled
      }";
      Install.WantedBy = [ "default.target" ];
      Service.Restart = "on-failure";
      Service.ExecStart = serve;
      # Units ordered after this one wait until the server answers.
      Service.ExecStartPost = pkgs.writeShellScript "local-llm-ready" ''
        until ${lib.getExe pkgs.curl} -sf http://127.0.0.1:${toString port}/health >/dev/null; do
          kill -0 "$MAINPID" 2>/dev/null || exit 1
          sleep 0.5
        done
      '';
      Service.TimeoutStartSec = 120;
    };
  };
}
