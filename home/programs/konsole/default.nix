{
  config,
  lib,
  mainUser,
  ...
}:
let
  cfg = config.apps.konsole;
  username = mainUser.username;
  theme = import ../../theme.nix;
  inherit (theme) colors;

  rgb =
    hex:
    lib.concatMapStringsSep "," (i: toString (lib.fromHexString (builtins.substring i 2 hex))) [
      0
      2
      4
    ];

  # Konsole's Faint shade is the normal colour and Intense the bright one.
  entry = name: normal: intense: {
    ${name}.Color = rgb normal;
    "${name}Faint".Color = rgb normal;
    "${name}Intense".Color = rgb intense;
  };

  vim-dark-hard =
    lib.mergeAttrsList (
      [
        (entry "Background" colors.background colors.background)
        (entry "Foreground" colors.foreground colors.foreground)
      ]
      ++ lib.imap0 (
        i: normal: entry "Color${toString i}" normal (builtins.elemAt colors.bright i)
      ) colors.normal
    )
    // {
      General.Description = "Vim Dark Hard";
    };
in
{
  options.apps.konsole = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Konsole settings";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.konsole = {
      enable = true;
      customColorSchemes = {
        gruvbox-material-hard-dark = ./gruvbox-material-hard-dark.colorscheme;
        gruvbox-dark-hard = ./gruvbox-dark-hard.colorscheme;
        inherit vim-dark-hard;
      };
      defaultProfile = username;

      profiles."${username}" = {
        colorScheme = "vim-dark-hard";
        font = {
          name = theme.font.family;
          size = theme.font.size.terminal;
        };
        extraConfig = {
          MainWindow = {
            MenuBar = "Disabled";
          };
          KonsoleWindow = {
            AllowMenuAccelerators = true;
            RemoveWindowTitleBarAndFrame = true;
          };
          SearchSettings = {
            SearchRegExpression = true;
          };
          Scrolling = {
            HistorySize = 5000;
          };
        };
      };
    };
  };
}
