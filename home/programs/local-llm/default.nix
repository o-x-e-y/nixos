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

  # The release archive has no SDK to build an extension with, so this is
  # upstream's flake build.
  gufoMuse =
    inputs.muse-glimmer.inputs.gufo.lib.${pkgs.stdenv.hostPlatform.system}.withExtensionModules
      { extensions = [ inputs.muse-glimmer ]; };

  qwen4Dir = "${config.home.homeDirectory}/models/Qwen4-35B-A3B-UD-Q4_K_XL";
  museDir = "${config.home.homeDirectory}/models/Muse-Glimmer-1.5-30B-INT4";

  models = {
    minicpm5 = {
      engine = "llama-server";
      name = "MiniCPM5 15B-A2.5B";
      file = "${config.home.homeDirectory}/models/MiniCPM5-15B-A2.5B-Q4_K_M.gguf";
      flags = [
        "--temp 1.0"
        "--top-p 0.95"
        "--min-p 0"
      ];
      contextWindow = 65536;
      images = false;
    };
    qwen4 = {
      engine = "gufo";
      name = "Qwen4 35B-A3B";
      # Gufo loads the second part of a split GGUF by itself. It runs Qwen4 as
      # Q4 or Q8, not Q5, and needs the BF16 image projector.
      file = "${qwen4Dir}/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf";
      mmproj = "${qwen4Dir}/mmproj-BF16.gguf";
      flags = [
        "--speculative dflash2"
        "--dflash-model ${qwen4Dir}/Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf"
        "--temperature 1.0"
        "--top-p 0.95"
        "--top-k 20"
        "--min-p 0"
      ];
      contextWindow = 196608;
      images = true;
    };
    muse-glimmer = {
      engine = "gufo";
      package = gufoMuse;
      name = "Muse Glimmer 1.5 30B";
      # Meta's INT4 directories; the first one includes the image encoder.
      file = museDir;
      flags = [
        "--speculative dflash2"
        "--dflash-model ${museDir}-assistant"
        # For clients that send no effort, such as Zed; the default is xhigh.
        "--reasoning-effort low"
      ];
      contextWindow = 262144;
      images = true;
    };
  };
  enabled = map (id: models.${id} // { inherit id; }) cfg.models;
  # The assertion below keeps every model on one engine.
  default = builtins.head enabled;
  inherit (default) engine;
  port = 9318;

  serverCommand = {
    llama-server = lib.concatStringsSep " " (
      [
        (lib.getExe' llama-cpp "llama-server")
        "--model ${lib.escapeShellArg default.file}"
        "--alias ${default.id}"
        "--host 127.0.0.1"
        "--port ${toString port}"
        "--n-gpu-layers 99"
        "--flash-attn on"
        # A subagent gets its own slot in one shared KV pool. When it
        # runs, the waiting session's slot is saved to the RAM prompt cache and
        # cleared, then restored afterwards; 2 GiB holds one full window.
        "--ctx-size ${toString default.contextWindow}"
        "--parallel 2"
        "--sleep-idle-seconds 600"
        "--kv-unified"
        "--cache-ram 2048"
      ]
      ++ default.flags
    );
    # Gufo keeps the model in memory for as long as it runs, so llama-swap
    # starts it on the first request and stops it after ten idle minutes. It runs
    # one model at a time: a request for another one unloads the first.
    gufo = "${lib.getExe pkgs.llama-swap} --listen 127.0.0.1:${toString port} --config ${llamaSwapConfig}";
  };

  loadedId = "loaded";

  llamaSwapConfig = (pkgs.formats.yaml { }).generate "llama-swap.yaml" {
    # Would keep requests and replies readable in its web UI.
    captureBuffer = 0;
    models = lib.listToAttrs (
      map (
        model:
        lib.nameValuePair model.id {
          cmd = lib.concatStringsSep " " (
            [
              "${lib.getExe (model.package or gufo)} serve --host 127.0.0.1 --port \${PORT}"
              # One session for the main agent and one for a subagent.
              "--sessions 2"
              "llm"
              "--model ${model.file}"
            ]
            ++ lib.optional (model ? mmproj) "--mmproj ${model.mmproj}"
            ++ [
              "--served-model-name ${model.id}"
              "--context ${toString model.contextWindow}"
              # Enough for one full window; the default takes half of the free RAM.
              "--cache-ram-bytes ${toString (5 * 1024 * 1024 * 1024)}"
            ]
            ++ model.flags
          );
          checkEndpoint = "/ready";
          ttl = 600;
        }
      ) enabled
    );
    # The model that is loaded, or else the first one.
    selectors.${loadedId} = {
      strategy = "warm";
      targets = cfg.models;
      name = "Loaded model";
    };
  };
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
      default = [ "minicpm5" ];
      description = "The models to choose from, the default first. One runs at a time. Qwen4 needs up to 42 GB of GPU memory, more than the T14 has.";
    };
    server = lib.mkOption {
      type = lib.types.attrs;
      readOnly = true;
      default = {
        # OpenAI's API is under /v1.
        url = "http://127.0.0.1:${toString port}";
        inherit engine;
        models = map (lib.getAttrs [
          "id"
          "name"
          "contextWindow"
          "images"
        ]) enabled;
        defaultId = default.id;
        # For programs that don't care which model answers: it never unloads one.
        loadedId = if engine == "gufo" then loadedId else default.id;
      };
      description = "The server's address and models, for other programs";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.length enabled == 1 || lib.all (model: model.engine == "gufo") enabled;
        message = "apps.local-llm can only switch between Gufo models; llama-server runs a single one.";
      }
    ];

    home.packages = [ llama-cpp ] ++ lib.optional (engine == "gufo") gufo;

    systemd.user.services.${engine} = {
      Unit.Description = "${engine} for ${lib.concatMapStringsSep ", " (model: model.name) enabled}";
      Install.WantedBy = [ "default.target" ];
      Service.Restart = "on-failure";
      Service.ExecStart = serverCommand.${engine};
      # Units ordered after this one wait until the server answers.
      Service.ExecStartPost = pkgs.writeShellScript "${engine}-ready" ''
        until ${lib.getExe pkgs.curl} -sf http://127.0.0.1:${toString port}/health >/dev/null; do
          kill -0 "$MAINPID" 2>/dev/null || exit 1
          sleep 0.5
        done
      '';
      Service.TimeoutStartSec = 120;
    };
  };
}
