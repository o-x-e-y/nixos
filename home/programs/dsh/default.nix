{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.dsh;

  cronometer = import ../claude-code/cronometer/server.nix {
    inherit pkgs;
    timeZone = osConfig.time.timeZone;
  };

  settingsFormat = pkgs.formats.yaml { };

  dshHome =
    if config.programs.dsh.home != null then
      config.programs.dsh.home
    else
      "${config.home.homeDirectory}/.dsh";

  settingsFile = settingsFormat.generate "dsh-settings.yaml" cfg.settings;

  yq = lib.getExe pkgs.yq-go;

  # Nothing in dsh asks before `canvas assignment` or plain `ledger` (both
  # write); only the skill text does. ortec isn't loaded here yet, and
  # pr-followup stays out because `gh pr review` posts to a team's repo.
  skillDirs = lib.mapAttrsToList (_: skill: skill.skills) (
    removeAttrs
      (import ../claude-code/skills {
        inherit pkgs;
        boxdUser = config.apps.boxd.user;
      })
      [
        "ortec"
        "pr-followup"
      ]
  );

  dsh-usage = pkgs.callPackage ./usage.nix { inherit (pkgs) dsh; };

  context = import ../claude-code/context.nix { inherit lib; };

  # To pin a bundle ahead of upstream, copy its package.nix and state the
  # pnpmDeps hash. Overriding `src` alone silently reuses upstream's pnpmDeps
  # FOD, whose name and hash don't change, and pnpm dies offline.

  # The VPS imports dsh without the local-llm module.
  localLlm = config.apps.local-llm or { enable = false; };

  # How dsh sets thinking on each of apps.local-llm's models.
  localThinking = {
    minicpm5 = {
      reasoningEfforts = {
        off = null;
        high = "high";
      };
      compat.thinkingFormat = "qwen-chat-template";
    };
    # qwen-chat-template only toggles thinking, so use the generic template
    # form to pass Qwen4's own effort names.
    qwen4 = {
      reasoningEfforts = {
        off = null;
        low = "low";
        medium = "high";
        high = "xhigh";
      };
      compat = {
        thinkingFormat = "chat-template";
        chatTemplateKwargs = {
          enable_thinking."$var" = "thinking.enabled";
          preserve_thinking = true;
          reasoning_effort = {
            "$var" = "thinking.effort";
            omitWhenOff = true;
          };
        };
      };
    };
    muse-glimmer = {
      reasoningEfforts = {
        # Sent as an effort: without one, Glimmer thinks at its server's default.
        off = "none";
        low = "low";
        medium = "medium";
        high = "high";
        xhigh = "xhigh";
      };
      compat.thinkingFormat = "openai";
    };
  };

  # `{ __jsExpr = ...; }` stands in for a `!!js` tag, which writeYAML can't
  # emit; dsh evaluates both the same way.
  #
  # A patch REPLACES the targeted row's whole `config`, so any row touched here
  # restates every key it means to keep.
  cordisPatch = [
    # Off in the web profile; stated here so every profile matches.
    {
      id = "skill-filesystem";
      disabled = false;
      config.customSkillDirs = skillDirs;
    }
    {
      id = "tool-skill";
      disabled = false;
    }
    # The tui bundle turns this off (dsh-tui/cordis.patch.yml:56).
    {
      id = "agent-instructions";
      disabled = false;
      config.maxBytes = 65536;
    }
    # `input` and `reasoningEfforts` have no usable default for a hand-declared
    # model. maxTokensField and supportsUsageInStreaming are stated because
    # pi-ai treats an endpoint it doesn't recognise as OpenAI itself.
    {
      id = "llm-pi-ai";
      config.providers = {
        anthropic.apiKeyEnv = "ANTHROPIC_API_KEY";
      }
      // lib.optionalAttrs localLlm.enable {
        # Gufo and llama-server ignore auth, but pi-ai needs a key or an
        # Authorization header.
        ${localLlm.server.engine} = {
          displayName = "Local (${localLlm.server.engine})";
          api = "openai-completions";
          baseURL = "${localLlm.server.url}/v1";
          headers.Authorization = "Bearer unused";
          # Thinking on by default, as in pi ("high" is Qwen4's xhigh).
          reasoning = "high";
          models = map (model: {
            inherit (model) id name contextWindow;
            # Leave room in the window for the prompt: DSH sends this as
            # max_tokens.
            maxTokens = 32768;
            input = [ "text" ] ++ lib.optional model.images "image";
            inherit (localThinking.${model.id}) reasoningEfforts;
            compat = localThinking.${model.id}.compat // {
              maxTokensField = "max_tokens";
              supportsUsageInStreaming = true;
              supportsDeveloperRole = false;
            };
          }) localLlm.server.models;
        };
      };
    }
    {
      insert = [
        # Credentials come from the dsh() env below; this file is
        # world-readable in the store.
        {
          id = "mcp-cronometer";
          name = "@deepseek-ai/dsh-mcp-client";
          config = {
            serverName = "cronometer";
            transport = "stdio";
            inherit (cronometer) command args;
            # An unset variable resolves to undefined and fails the whole
            # boot; `?? ''` turns it into an auth failure on this server.
            env = {
              CRONOMETER_USERNAME.__jsExpr = "process.env.CRONOMETER_USERNAME ?? ''";
              CRONOMETER_PASSWORD.__jsExpr = "process.env.CRONOMETER_PASSWORD ?? ''";
            }
            // cronometer.env;
          };
        }
      ];
    }
  ];
  # The TUI profile always carries a web host. `port: 0` keeps a second TUI or
  # the dsh-web unit from hitting EADDRINUSE on 3080. Not in cordisPatch
  # because headless has no webserver row, and patching a missing row warns.
  tuiPatch = [
    {
      id = "webserver";
      config = {
        host.__jsExpr = "ctx.webStartup.host ?? '127.0.0.1'";
        port.__jsExpr = "ctx.webStartup.port ?? 0";
        compression = "gzip";
        compressionLevel = 1;
        compressionThresholdBytes = 1024;
      };
    }
    # A foreground run inherits BROWSER, so every TUI launch opened a tab.
    # printUrl must stay true: dshBundleCheckHook greps the boot log for the
    # `dsh web: <url>` line it prints.
    {
      id = "web-runtime";
      config = {
        openBrowser = false;
        printUrl = true;
        surfaceContext = true;
        trustedHosts.__jsExpr = "ctx.webStartup.trustedHosts";
      };
    }
  ];

  # dsh-TUI's peerDependencies stop before this kernel, so dsh refuses to load
  # it, though mk-dsh-bundle builds it against this exact kernel. A grant only
  # matches an exact pair, so both versions are interpolated and a bump
  # re-grants. Keys are npm names, not Nix attribute names.
  bundleVersionExemptions = {
    nix-tui = {
      "@deepseek-harness-tui/dsh-tui" = pkgs.dsh.bundles.tui.version;
    };
  };

  exemptionFile =
    grants:
    pkgs.writeText "dsh-version-exemptions.json" (
      builtins.toJSON (
        lib.mapAttrs' (
          name: version: lib.nameValuePair "${name}@${version}" [ pkgs.dsh.dsh.version ]
        ) grants
      )
    );

in
{
  options.apps.dsh = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable DeepSeek Harness (dsh)";
    };

    settings = lib.mkOption {
      type = settingsFormat.type;
      default = { };
      example = lib.literalExpression ''
        {
          some-plugin = {
            command = "some-plugin-server";
            recallBudgetTokens = 1200;
          };
        }
      '';
      description = ''
        Declared `$DSH_HOME/settings.yaml` entries, keyed by the namespace each
        plugin registers. Merged into the existing file on activation: declared
        keys win, everything else the web UI wrote is left alone.

        This is the escape hatch for plugins that register their configuration
        through the settings service instead of a Cordis config schema -- those
        cannot be reached from the profile patch at all.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    apps.dsh.settings = {
      agent-default-model = {
        provider = "deepseek-official";
        model = "deepseek-flash";
      };
    };

    # No calendar: dsh has no Google Calendar connection.
    home.file."${dshHome}/AGENTS.md".text = context.render (
      removeAttrs (context.paragraphs { subagentModel = "deepseek-flash"; }) [ "calendar" ]
    );

    programs.dsh = {
      enable = true;

      package = pkgs.dsh.dsh;

      patch = cordisPatch;

      profiles = {
        tui = {
          bundles = [
            pkgs.dsh.bundles.tui
            pkgs.dsh.bundles.mneme
            pkgs.dsh.bundles.context
            dsh-usage
          ];
          patch = tuiPatch;
        };
        web = {
          bundles = [
            pkgs.dsh.bundles.web-app
            pkgs.dsh.bundles.mneme
            pkgs.dsh.bundles.context
            pkgs.dsh.bundles.turn-rewind
            pkgs.dsh.bundles.experimental-forge-bundle
          ];
        };
        headless = {
          bundles = [ pkgs.dsh.bundles.headless ];
        };
      };

      defaultProfile = config.programs.dsh.profiles.web.materializedName;
    };

    # Not autostarted: idle it costs ~275 MB and holds 3080 open,
    # unauthenticated, with a live API key. `systemctl --user start dsh-web`.
    # --no-open because the unit inherits BROWSER from the session manager.
    services.dsh = {
      enable = true;
      autoStart = false;
      extraArguments = [ "--no-open" ];
      environmentFile = osConfig.sops.templates."dsh-env".path;
    };

    # dsh has no file-based credential path (`!!js` has no `require`, the MCP
    # client no envFile), so keys have to be environment variables. A function
    # rather than login exports keeps them out of every other process.
    # ANTHROPIC_API_KEY has no sops secret yet; the -r guard leaves it unset.
    programs.bash.initExtra = lib.mkAfter ''
      dsh() {
        local pair var file
        for pair in \
          "DEEPSEEK_API_KEY=${osConfig.sops.secrets.deepseek-api-key.path}" \
          "CRONOMETER_USERNAME=${osConfig.sops.secrets.cronometer-email.path}" \
          "CRONOMETER_PASSWORD=${osConfig.sops.secrets.cronometer-password.path}" \
          "ANTHROPIC_API_KEY=/run/secrets/anthropic-api-key"
        do
          var=''${pair%%=*}
          file=''${pair#*=}
          if [ -z "''${!var:-}" ] && [ -r "$file" ]; then
            local -x "''${var?}"
            printf -v "$var" '%s' "$(< "$file")"
          fi
        done
        command dsh "$@"
      }
    '';

    # Merged rather than linked: the web UI writes to settings.yaml.
    home.activation.dshSettings = lib.mkIf (cfg.settings != { }) (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dsh_settings=${lib.escapeShellArg "${dshHome}/settings.yaml"}
        $DRY_RUN_CMD mkdir -p "$(dirname "$dsh_settings")"
        if [ -e "$dsh_settings" ]; then
          $DRY_RUN_CMD ${yq} eval-all --inplace \
            'select(fileIndex == 0) * select(fileIndex == 1)' \
            "$dsh_settings" ${settingsFile}
        else
          $DRY_RUN_CMD install -m 0644 ${settingsFile} "$dsh_settings"
        fi
      ''
    );

    # After "dsh", which creates the profile directories: the seeder won't
    # adopt one created here. An unparseable file is replaced, since dsh reads
    # it as granting nothing anyway.
    home.activation.dshBundleExemptions = lib.hm.dag.entryAfter [ "writeBoundary" "dsh" ] (
      lib.concatStringsSep "\n" (
        lib.mapAttrsToList (profile: grants: ''
          compat=${lib.escapeShellArg "${dshHome}/profiles/${profile}/compatibility.json"}
          if [ -e "$compat" ] && $DRY_RUN_CMD ${yq} -e '.' "$compat" >/dev/null 2>&1; then
            $DRY_RUN_CMD ${yq} eval-all --inplace \
              'select(fileIndex == 0) + select(fileIndex == 1)' \
              "$compat" ${exemptionFile grants}
          else
            $DRY_RUN_CMD install -m 0644 ${exemptionFile grants} "$compat"
          fi
        '') bundleVersionExemptions
      )
    );
  };
}
