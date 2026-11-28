{
  config,
  lib,
  ...
}:
let
  cfg = config.apps.claude-code;
in
{
  # The CLI itself is ../../weather (the weather-cli flake). A CLI rather than
  # an MCP server: the only hourly-capable one loads 17 tool schemas into every
  # session for the two that would get used.
  config = lib.mkIf cfg.enable {
    programs.claude-code.settings.permissions.allow = [ "Bash(weather:*)" ];
  };
}
