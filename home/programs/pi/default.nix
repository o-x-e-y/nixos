{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  cfg = config.apps.pi;

  llm-server = config.apps.local-llm.server;

  context = import ../claude-code/context.nix { inherit lib; };

  inherit (import ../../theme.nix) colors;
  bg = colors.background;
  fg = colors.foreground;
  gray = builtins.elemAt colors.bright 0;
  muted = builtins.elemAt colors.normal 7;
  bg1 = builtins.elemAt colors.normal 0;
  red = builtins.elemAt colors.bright 1;
  green = builtins.elemAt colors.bright 2;
  yellow = builtins.elemAt colors.bright 3;
  blue = builtins.elemAt colors.bright 4;
  purple = builtins.elemAt colors.bright 5;
  aqua = builtins.elemAt colors.bright 6;

  # theme.nix has no tinted backgrounds, so the message and tool panels mix
  # a palette colour into the background.
  tint =
    percent: hex:
    lib.concatMapStrings
      (
        i:
        let
          channel = s: lib.fromHexString (builtins.substring i 2 s);
        in
        lib.fixedWidthString 2 "0" (
          lib.toHexString ((channel hex * percent + channel bg * (100 - percent)) / 100)
        )
      )
      [
        0
        2
        4
      ];

  piTheme =
    lib.mapAttrsRecursive (_: hex: "#${hex}") {
      colors = {
        accent = yellow;
        border = blue;
        borderAccent = yellow;
        borderMuted = gray;
        success = green;
        error = red;
        warning = builtins.elemAt colors.normal 3;
        inherit muted;
        dim = gray;
        text = fg;
        thinkingText = gray;
        selectedBg = tint 25 blue;
        scrollbarTrack = bg1;
        scrollbarThumb = gray;
        searchMatchBg = tint 30 yellow;
        userMessageBg = tint 18 blue;
        userMessageText = fg;
        customMessageBg = tint 18 purple;
        customMessageText = muted;
        customMessageLabel = purple;
        toolPendingBg = bg1;
        toolSuccessBg = tint 15 green;
        toolErrorBg = tint 15 red;
        toolTitle = fg;
        toolOutput = muted;
        mdHeading = yellow;
        mdLink = blue;
        mdLinkUrl = gray;
        mdCode = aqua;
        mdCodeBlock = green;
        mdCodeBlockBorder = gray;
        mdQuote = muted;
        mdQuoteBorder = gray;
        mdHr = gray;
        mdListBullet = aqua;
        toolDiffAdded = green;
        toolDiffRemoved = red;
        toolDiffContext = muted;
        syntaxComment = gray;
        syntaxKeyword = red;
        syntaxFunction = aqua;
        syntaxVariable = blue;
        syntaxString = green;
        syntaxNumber = purple;
        syntaxType = yellow;
        syntaxOperator = fg;
        syntaxPunctuation = muted;
        thinkingOff = gray;
        thinkingMinimal = builtins.elemAt colors.normal 4;
        thinkingLow = blue;
        thinkingMedium = aqua;
        thinkingHigh = yellow;
        thinkingXhigh = purple;
        thinkingMax = red;
        bashMode = green;
      };
      export = {
        pageBg = bg;
        cardBg = bg1;
        infoBg = tint 30 yellow;
      };
    }
    // {
      "$schema" = "https://pi.dev/schemas/theme.schema.json";
      name = "nixos";
      appearance = "dark";
    };

  agents = import ./agents { inherit config lib pkgs; };

  # pr-followup stays out: `gh pr review` posts to a team's repo. coach loads
  # 14.5k tokens.
  skills = lib.mapAttrs (name: skill: "${skill.skills}/${name}") (
    removeAttrs
      (import ../claude-code/skills {
        inherit pkgs;
        boxdUser = config.apps.boxd.user;
      })
      [
        "pr-followup"
        "coach"
      ]
  );

  pi = pkgs.writeShellApplication {
    name = "pi";
    runtimeInputs = [
      pkgs.curl
      pkgs.jq
    ];
    text = ''
      # pi only takes a subcommand as its first argument, so these skip the
      # flag below, and they don't need the model either.
      case "''${1:-}" in
        install | remove | uninstall | update | list | config | auth | mcp)
          exec ${lib.getExe pkgs.pi-coding-agent} "$@"
          ;;
      esac

      health=${llm-server.url}/health
      for _ in $(seq 120); do
        curl -sf "$health" >/dev/null && break
        sleep 0.5
      done
      if ! curl -sf "$health" >/dev/null; then
        echo "The local model server is not up; see journalctl --user -u local-llm" >&2
        exit 1
      fi
      exec ${lib.getExe pkgs.pi-coding-agent} --exclude-tools 'mcp__gcal__*' "$@"
    '';
  };
  # Input can come from curl, so the model gets no tools to act on what a page
  # tells it.
  llm = pkgs.writeShellApplication {
    name = "llm";
    text = ''
      exec ${lib.getExe pi} -p --no-session --no-tools --no-skills \
        --no-extensions --no-context-files --no-mcp --no-prompt-templates \
        --no-themes --system-prompt ${lib.escapeShellArg systemPrompt} "$@"
    '';
  };

  systemPrompt = "Do what the request asks with the input you are given. Reply with only the result, without a preamble or closing remarks, so it can be piped into another program.";
in
{
  options.apps.pi = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable pi, a minimal coding harness, on the local model";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.apps.local-llm.enable;
        message = "apps.pi runs on the local model, so it needs apps.local-llm.enable.";
      }
    ];

    home.packages = [ llm ];

    home.file.".pi/agent/skills".source = pkgs.linkFarm "pi-skills" skills;
    home.file.".pi/agent/extensions/exit.ts".source = ./exit.ts;
    home.file.".pi/agent/extensions/cd.ts".source = ./cd.ts;
    home.file.".pi/agent/agents/calendar.md".text = agents.calendar;
    home.file.".pi/agent/agents/web.md".text = agents.web;
    # Agent files apply to every model, so all of them have to be up to it.
    home.file.".pi/agent/agents/general-purpose.md" = lib.mkIf (lib.all (
      model: model.pi.generalAgent or false
    ) llm-server.models) { text = agents.general-purpose; };
    # The model server has a slot for the main session and one for a subagent;
    # a third, where a model has it, is for auto mode's checks. An unknown agent
    # type would otherwise fall back to one with every tool.
    home.file.".pi/agent/subagents.json".text = builtins.toJSON {
      disableDefaultAgents = true;
      fallbackSubagent = "none";
      toolDescriptionMode = "compact";
      maxConcurrentForeground = 1;
      workflowsEnabled = false;
      schedulingEnabled = false;
    };
    # It names no model, so the session's own decides and none gets unloaded.
    home.file.".pi/agent/extensions/pi-automode-classifier/config.json".text = builtins.toJSON (
      import ./automode.nix
    );
    home.file.".pi/agent/themes/nixos.json".source =
      (pkgs.formats.json { }).generate "pi-theme.json"
        piTheme;
    # pi-startup-header draws the header instead.
    home.file.".pi/agent/open-tui.json".text = builtins.toJSON { header = false; };

    # Google's OAuth server has no dynamic client registration, so pi signs in
    # with a client of our own from Google Cloud.
    home.file.".pi/agent/mcp.json".source = (pkgs.formats.json { }).generate "pi-mcp.json" {
      mcpServers.gcal = {
        url = "https://calendarmcp.googleapis.com/mcp/v1";
        description = "Google Calendar: the user's calendars, events and free time";
        exposure = "direct";
        oauth = {
          clientId = "59030903070-gefdp91nep12nufq7o91lejqdiksa3vp.apps.googleusercontent.com";
          clientSecret = "!cat ${osConfig.sops.secrets.gcal-pi-secret.path}";
          callbackPort = 8765;
          scope = lib.concatMapStringsSep " " (s: "https://www.googleapis.com/auth/calendar.${s}") [
            "calendarlist.readonly"
            "events"
            "events.freebusy"
          ];
        };
      };
    };

    programs.pi-coding-agent = {
      enable = true;
      package = pi;
      # pi installs settings.packages with npm.
      extraPackages = [ pkgs.nodejs ];
      mutableSettings = true;
      context = context.render (
        removeAttrs (context.paragraphs { }) [ "subagents" ]
        // {
          calendar = ''
            The user plans their days in Google Calendar: shifts (the ESS Shifts
            calendar), rides, meals, films and school. You can't read it yourself:
            the `calendar` agent can. When a request involves time or planning,
            such as when something is, whether it fits, or how to get somewhere,
            ask it before anything else. Treat its answer as the plan,
            but details in an event can be out of date, and what the user says wins.
            Ask it to create, change or delete an event only after the user has
            confirmed exactly what, and say in the request that they did.
          '';
        }
      );
      settings =
        lib.optionalAttrs (llm-server.default.pi ? defaultLevel) {
          defaultThinkingLevel = llm-server.default.pi.defaultLevel;
        }
        // {
          defaultProvider = "local";
          defaultModel = llm-server.default.id;
          theme = "nixos";
          # Extensions run inside pi with the user's full permissions, and
          # pi-automode-classifier only gates the model's tool calls, not extensions.
          # Versions are pinned, so a package only changes when its version here
          # does: audit a package independently before adding it or bumping it.
          packages = [
            "npm:pi-claude-shimmer@1.0.8"
            "npm:pi-open-tui@0.4.10"
            "npm:pi-startup-header@0.4.0"
            "npm:@nicknisi/pi-stash@0.2.2"
            # Installed for the web agent, which loads its fetch tool itself; the
            # main session gets none of it.
            {
              source = "npm:pi-quiver@6.19.0";
              extensions = [ ];
              prompts = [ ];
            }
            "npm:pi-automode-classifier@0.5.1"
            # Its workflow skill is for SubagentWorkflow, which subagents.json
            # turns off.
            # Starts a turn after a `!` command, as Claude Code does; `!!` stays
            # output-only.
            "npm:pi-bang@0.1.1"
            {
              source = "npm:@tintinweb/pi-subagents@0.26.3";
              skills = [ ];
            }
          ];
        };
      # pi-stash takes ctrl+s. alt+s works in any terminal; the ctrl+shift keys
      # its README suggests need the Kitty keyboard protocol.
      keybindings = {
        "app.models.save" = [ "alt+s" ];
        "app.thinking.save" = [ "alt+s" ];
        "app.session.toggleSort" = [ "alt+s" ];
      };
      models.providers.local = {
        baseUrl = "${llm-server.url}/v1";
        api = "openai-completions";
        apiKey = "!cat ${llm-server.apiKeyFile}";
        models = map (
          model:
          {
            inherit (model) id name contextWindow;
            reasoning = true;
          }
          // lib.optionalAttrs model.images {
            input = [
              "text"
              "image"
            ];
          }
          // model.pi.model
        ) llm-server.models;
      };
    };
  };
}
