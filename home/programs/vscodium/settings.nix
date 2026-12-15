{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.vscodium;
  host = ''(builtins.getFlake "${config.home.homeDirectory}/nixos").nixosConfigurations.${osConfig.networking.hostName}'';
  theme = import ../../theme.nix;
  font-size = theme.font.size.editor;
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings) {
    programs.vscodium = {
      profiles.default = {
        userSettings = {
          "git.autofetch" = true;
          "git.confirmSync" = false;
          "git.enableSmartCommit" = true;
          "git.mergeEditor" = true;
          "editor.fontSize" = font-size;
          "editor.fontFamily" = theme.font.family;
          "editor.formatOnSave" = true;
          "editor.rulers" = [ theme.lineLength ];
          "editor.wordWrap" = "wordWrapColumn";
          "editor.wordWrapColumn" = theme.lineLength;
          "debug.console.fontSize" = font-size;
          "terminal.integrated.fontSize" = font-size;
          "terminal.integrated.fontFamily" = theme.font.family;
          "window.autoDetectColorScheme" = true;
          "workbench.colorTheme" = "Vim Dark Hard";
          "workbench.iconTheme" = "gruvbox-material-icon-theme";
          "workbench.preferredDarkColorTheme" = "Vim Dark Hard";
          "workbench.preferredLightColorTheme" = "Gruvbox Dark Soft";
          "window.zoomLevel" = 0.2;
          "window.zoomPerWindow" = false;
          "files.autoSave" = "afterDelay";
          "files.autoSaveDelay" = 1000;
          "files.encoding" = "utf8";
          "files.insertFinalNewline" = true;
          "files.trimFinalNewlines" = true;
          "files.trimTrailingWhitespace" = true;
          "explorer.confirmDelete" = false;
          "explorer.confirmDragAndDrop" = false;
          "explorer.confirmPasteNative" = false;
          "files.associations" = {
            "*.h" = "c";
            "*.casm" = "asm-intel-x86-generic";
            "*.dof" = "json";
          };
          "[nix]"."editor.tabSize" = 2;
          "[markdown]"."editor.tabSize" = 4;
          "[javascript]"."editor.tabSize" = 2;
          "[typescript]"."editor.tabSize" = 2;
          "[typescriptreact]"."editor.tabSize" = 2;
          "[python]" = {
            "editor.defaultFormatter" = "charliermarsh.ruff";
            "editor.codeActionsOnSave"."source.organizeImports.ruff" = "explicit";
          };
          "nix.enableLanguageServer" = true;
          "nix.serverPath" = lib.getExe pkgs.nixd;
          "nix.serverSettings".nixd = {
            formatting.command = [ (lib.getExe pkgs.nixfmt) ];
            options = {
              nixos.expr = "${host}.options";
              home-manager.expr = "${host}.options.home-manager.users.type.getSubOptions []";
            };
          };
          "zig.path" = lib.getExe pkgs.zig;
          "zig.zls.path" = lib.getExe pkgs.zls;
          "database-client.autoSync" = true;
          "tinymist.serverPath" = lib.getExe pkgs.tinymist;
        };
      };
    };
  };
}
