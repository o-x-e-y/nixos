{
  config,
  lib,
  osConfig,
  ...
}:
let
  cfg = config.apps.bank-cli;
in
{
  options.apps.bank-cli = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = osConfig.modules.actual.enable or false;
      description = "Enable bank-cli, which fetches bank transactions every day and sends them to Actual";
    };
  };

  # Options from the bank-cli flake's module.
  config = lib.mkIf cfg.enable {
    programs.bank-cli = {
      enable = true;
      model = config.apps.local-llm.server.loadedId;
      timer = "08:00";
    };
  };
}
