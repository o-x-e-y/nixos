{
  config,
  lib,
  osConfig,
  ...
}:
let
  cfg = config.apps.weather;
in
{
  options.apps.weather = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable the weather CLI";
    };
  };

  # Options from the weather-cli flake's module, kept out of ../claude-code so
  # it stays installed with claude-code off (dsh's coach skill uses it too).
  # The places are sops secrets, read at run time, so they stay out of the
  # store and this repo.
  config = lib.mkIf cfg.enable {
    programs.weather = {
      enable = true;
      homeFile = osConfig.sops.secrets.home-weather.path;
      placesFile = osConfig.sops.secrets.weather-places.path;
    };
  };
}
