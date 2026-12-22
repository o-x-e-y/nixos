{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.apps.zed-editor;
  theme = import ../../theme.nix;
  host = ''(builtins.getFlake "${config.home.homeDirectory}/nixos").nixosConfigurations.${osConfig.networking.hostName}'';
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings) {
    programs.zed-editor = {
      userSettings = {
        edit_predictions = {
          provider = "zed";
          mode = "subtle";
        };
        base_keymap = "VSCode";
        ui_font_size = 16;
        buffer_font_size = theme.font.size.editor;
        # buffer_font_weight = 100;
        ui_font_family = "Noto Sans";
        buffer_font_family = theme.font.family;
        # buffer_font_family = "Noto Sans Mono";
        theme = {
          mode = "system";
          light = "Gruvbox Dark Soft";
          dark = "Gruvbox Dark Hard";
        };
        icon_theme = "JetBrains Icons Dark";
        autosave = {
          after_delay = {
            milliseconds = 1000;
          };
        };
        project_panel.dock = "left";
        outline_panel.dock = "left";
        collaboration_panel.dock = "left";
        git_panel.dock = "left";
        wrap_guides = [ theme.lineLength ];
        preferred_line_length = theme.lineLength;
        soft_wrap = "preferred_line_length";
        journal = {
          hour_format = "hour24";
        };
        file_types = {
          c = [
            "c"
            "h"
          ];
          Assembly = [ "*.casm" ];
          JSON = [ "*.dof" ];
        };
        languages = {
          Assembly = {
            show_edit_predictions = false;
          };
          Markdown = {
            tab_size = 4;
          };
          JavaScript = {
            tab_size = 2;
          };
          Rust = {
            # language_servers = ["rust-analyzer" "tailwindcss-language-server"];
          };
          Python = {
            language_servers = [
              "ty"
              "ruff"
            ];
            formatter = [
              { code_action = "source.organizeImports.ruff"; }
              { language_server.name = "ruff"; }
            ];
          };
          TypeScript = {
            tab_size = 2;
          };
          TSX = {
            tab_size = 2;
          };
          Nix = {
            tab_size = 2;
            language_servers = [ "nixd" ];
            formatter = {
              external = {
                command = "nixfmt";
                args = [ "{buffer_path}" ];
              };
            };
          };
        };
        lsp = {
          rust-analyzer = {
            initialization_options = {
              check = {
                command = "check";
              };
              cargo = {
                allFeatures = false;
              };
            };
          };
          nixd = {
            settings = {
              options = {
                nixos.expr = "${host}.options";
                home-manager.expr = "${host}.options.home-manager.users.type.getSubOptions []";
              };
            };
          };
          ty = {
            binary = {
              path = lib.getExe pkgs.ty;
              arguments = [ "server" ];
            };
          };
          ruff = {
            binary = {
              path = lib.getExe pkgs.ruff;
              arguments = [ "server" ];
            };
          };
          package-version-server = {
            binary = {
              path = lib.getExe pkgs.package-version-server;
            };
          };
          tailwindcss-language-server = {
            settings = {
              includeLanguages = {
              };
              tailwindCSS = {
                emmetCompletions = true;
              };
            };
          };
        };
        dap = {
          CodeLLDB =
            let
              code-lldb = pkgs.vscode-extensions.vadimcn.vscode-lldb;
            in
            {
              binary = "${code-lldb}/share/vscode/extensions/vadimcn.vscode-lldb/adapter/codelldb";
            };
        };
        agent = {
          dock = "right";
          threads_sidebar.position = "right";
          tool_permissions = {
            tools = {
              terminal = {
                always_allow = [
                  {
                    pattern = "^cargo\\s+test(\\s|$)";
                  }
                  {
                    pattern = "^ls\\b";
                  }
                  {
                    pattern = "^grep\\b";
                  }
                  {
                    pattern = "^cat\\b";
                  }
                ];
              };
            };
          };
          default_model = {
            provider = "zed.dev";
            model = "gemini-3.1-pro-preview";
            enable_thinking = false;
          };
          favorite_models = [ ];
          model_parameters = [ ];
        };
      };
    };
  };
}
