{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.modules.kanata;

  layouts = lib.mapAttrs' (
    file: _: lib.nameValuePair (lib.removeSuffix ".nix" file) (import (./layouts + "/${file}"))
  ) (builtins.readDir ./layouts);

  mkLayout =
    name:
    let
      layout = layouts.${name};
    in
    ''
      (deflayer ${name}
      ${layout.layer})

      ${layout.config or ""}
    '';

  # @nxt, on right alt in every layout, goes to the layout after the current one.
  nextLayout =
    let
      following = lib.tail cfg.layouts ++ [ (lib.head cfg.layouts) ];
      mkCase = from: to: "((base-layer ${from})) (layer-switch ${to}) break";
    in
    ''
      (defalias nxt (switch
      ${lib.concatStringsSep "\n" (lib.zipListsWith mkCase cfg.layouts following)}
      ))
    '';
in
{
  options.modules.kanata = {
    enable = lib.mkEnableOption "Enable kanata module";

    layouts = lib.mkOption {
      type = lib.types.nonEmptyListOf (lib.types.enum (builtins.attrNames layouts));
      example = [
        "gust"
        "qwerty"
      ];
      description = "The layouts to install, from ./layouts. The first is active at startup, right alt cycles through them in order.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.kanata ];

    services.kanata = {
      enable = true;
      keyboards = {
        internalKeyboard = {
          # Empty while moving to the PX13: kanata then grabs every keyboard it
          # finds. Once the PX13 is set up, put its internal keyboard here
          # (`ls /dev/input/by-path/`).
          devices = [ ];
          extraDefCfg = ''
            process-unmapped-keys yes
            concurrent-tap-hold yes
          '';
          config = lib.concatStringsSep "\n" (
            [ (import ./shared.nix) ] ++ map mkLayout cfg.layouts ++ [ nextLayout ]
          );
        };
      };
    };
  };
}
