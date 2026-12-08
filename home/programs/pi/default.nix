{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.pi;

  # nixpkgs' llama-cpp (1.1.0, build 12774) predates MiniCPM5 support, which
  # landed in b12847. Drop this override once nixpkgs catches up.
  llama-cpp =
    (pkgs.llama-cpp.override { vulkanSupport = true; }).overrideAttrs
      (old: {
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

  model = "${config.home.homeDirectory}/models/MiniCPM5-15B-A2.5B-Q4_K_M.gguf";
  port = 9317;
  contextWindow = 32768;

  context = import ../claude-code/context.nix { inherit lib; };

  # pr-followup stays out: `gh pr review` posts to a team's repo.
  skills = lib.mapAttrs (name: skill: "${skill.skills}/${name}") (
    removeAttrs (import ../claude-code/skills {
      inherit pkgs;
      boxdUser = config.apps.boxd.user;
    }) [ "pr-followup" ]
  );

  # Each session starts a unit that wants llama-server and lives until pi
  # (which keeps this script's PID through exec) exits; with StopWhenUnneeded,
  # systemd unloads the model once the last one is gone. Not a systemd-run
  # --scope around pi: Konsole moves a tab's foreground process back into its
  # own cgroup, which empties the scope and stops the server mid-load.
  pi = pkgs.writeShellApplication {
    name = "pi";
    runtimeInputs = [ pkgs.curl ];
    text = ''
      systemd-run --user --collect --quiet \
        --property=Wants=llama-server.service \
        --property=After=llama-server.service \
        ${pkgs.coreutils}/bin/tail --pid=$$ -f /dev/null

      health=http://127.0.0.1:${toString port}/health
      for _ in $(seq 120); do
        curl -sf "$health" >/dev/null && break
        sleep 0.5
      done
      if ! curl -sf "$health" >/dev/null; then
        echo "llama-server is not up; see journalctl --user -u llama-server" >&2
        exit 1
      fi
      exec ${lib.getExe pkgs.pi-coding-agent} "$@"
    '';
  };
in
{
  options.apps.pi = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable pi, a minimal coding harness, with a local MiniCPM5 llama-server";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ llama-cpp ];

    home.file.".pi/agent/skills".source = pkgs.linkFarm "pi-skills" skills;

    # Google's OAuth server has no dynamic client registration, so pi signs in
    # with a client of our own from Google Cloud.
    home.file.".pi/agent/mcp.json".source = (pkgs.formats.json { }).generate "pi-mcp.json" {
      mcpServers.gcal = {
        url = "https://calendarmcp.googleapis.com/mcp/v1";
        description = "Google Calendar: the user's calendars, events and free time";
        exposure = "direct";
        oauth = {
          clientId = "59030903070-gefdp91nep12nufq7o91lejqdiksa3vp.apps.googleusercontent.com";
          clientSecret = "!cat /run/secrets/gcal-pi-secret";
          callbackPort = 8765;
          scope = lib.concatMapStringsSep " " (s: "https://www.googleapis.com/auth/calendar.${s}") [
            "calendarlist.readonly"
            "events"
            "events.freebusy"
          ];
        };
      };
    };

    systemd.user.services.llama-server = {
      Unit = {
        Description = "llama.cpp server for MiniCPM5";
        StopWhenUnneeded = true;
      };
      Service.ExecStart = lib.concatStringsSep " " [
        (lib.getExe' llama-cpp "llama-server")
        "--model ${lib.escapeShellArg model}"
        "--alias minicpm5"
        "--host 127.0.0.1"
        "--port ${toString port}"
        "--n-gpu-layers 99"
        "--flash-attn on"
        "--ctx-size ${toString contextWindow}"
        "--parallel 1"
        "--temp 1.0"
        "--top-p 0.95"
        "--min-p 0"
      ];
    };

    programs.pi-coding-agent = {
      enable = true;
      package = pi;
      mutableSettings = true;
      # pi has no subagents.
      context = context.render (removeAttrs (context.paragraphs { }) [ "subagents" ]);
      settings = {
        defaultProvider = "llama-server";
        defaultModel = "minicpm5";
      };
      models.providers.llama-server = {
        baseUrl = "http://127.0.0.1:${toString port}/v1";
        api = "openai-completions";
        apiKey = "none";
        models = [
          {
            id = "minicpm5";
            name = "MiniCPM5 15B-A2.5B";
            reasoning = true;
            inherit contextWindow;
            compat.thinkingFormat = "qwen-chat-template";
          }
        ];
      };
    };
  };
}
