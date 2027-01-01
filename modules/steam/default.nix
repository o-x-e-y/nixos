{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.steam;
in
{
  options.modules.steam.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Enable Steam with GE-Proton, GameMode and MangoHud";
  };

  config = lib.mkIf cfg.enable {
    programs.steam = {
      enable = true;
      extraCompatPackages = [ pkgs.proton-ge-bin ];
    };
    programs.gamemode.enable = true;
    environment.systemPackages = [ pkgs.mangohud ];
  };
}
