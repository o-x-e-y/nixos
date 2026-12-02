{
  config,
  lib,
  ...
}:
let
  cfg = config.apps.foot;
  theme = import ../../theme.nix;
  inherit (theme) colors;

  ansi =
    prefix: list:
    builtins.listToAttrs (lib.imap0 (i: value: lib.nameValuePair "${prefix}${toString i}" value) list);
in
{
  options.apps.foot = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable foot terminal emulator";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.foot = {
      enable = true;
      settings = {
        main = {
          font = "${theme.font.family}:size=${toString theme.font.size.terminal}";

          dpi-aware = false;
          pad = "12x12";
          initial-window-mode = "maximized";
        };
        cursor = {
          style = "beam";
          beam-thickness = "1.5";
        };
        colors = {
          inherit (colors) background foreground;
        }
        // ansi "regular" colors.normal
        // ansi "bright" colors.bright;
      };
    };
  };
}
