{
  config,
  lib,
  ...
}:
let
  cfg = config.modules.actual;
in
{
  options.modules.actual = {
    enable = lib.mkEnableOption "Actual Budget on localhost";
  };

  config = lib.mkIf cfg.enable {
    services.actual = {
      enable = true;
      settings = {
        hostname = "127.0.0.1";
        port = 5006;
      };
    };
  };
}
