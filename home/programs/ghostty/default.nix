{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.ghostty;
  theme = import ../../theme.nix;
  inherit (theme) colors;
in
{
  options.apps.ghostty = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Ghostty terminal emulator";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.ghostty = {
      enable = true;

      settings = {
        font-family = theme.font.family;
        font-size = theme.font.size.terminal;

        theme = "vim-dark-hard";

        # Matches Konsole's RemoveWindowTitleBarAndFrame / disabled menu bar.
        window-decoration = "none";
      };

      themes.vim-dark-hard = {
        palette = lib.imap0 (i: color: "${toString i}=#${color}") (colors.normal ++ colors.bright);
        background = colors.background;
        foreground = colors.foreground;
        cursor-color = colors.foreground;
      };
    };

    programs.plasma.hotkeys.commands."launch-ghostty" = {
      name = "Launch Ghostty";
      key = "Ctrl+Alt+T";
      command = "${pkgs.ghostty}/bin/ghostty";
    };

    # Make Ghostty the default terminal emulator. Dolphin's "Open Terminal"
    # and other KDE apps launch it via KTerminalLauncherJob, which reads
    # TerminalService (a desktop-file id) from kdeglobals [General].
    programs.plasma.configFile.kdeglobals.General = {
      TerminalApplication = "ghostty";
      TerminalService = "com.mitchellh.ghostty.desktop";
    };
  };
}
