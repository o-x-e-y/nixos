{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.modules.kanata;
in
{
  options.modules.kanata = {
    enable = lib.mkEnableOption "Enable kanata module";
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
          config = builtins.readFile ./../../dotfiles/kanata/kanata.kbd;
        };
      };
    };
  };
}
