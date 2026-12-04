{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.claude-code;
  server = import ./server.nix {
    inherit pkgs;
    timeZone = osConfig.time.timeZone;
  };
in
{
  config = lib.mkIf cfg.enable {
    # Only `programs.mcp.servers` runs env file refs through
    # `wrapEnvFilesCommand`; `programs.claude-code.mcpServers` would write the
    # values verbatim into a world-readable /nix/store JSON. Credentials must
    # therefore be declared here, and read from /run/secrets at spawn time.
    programs.mcp = {
      enable = true;

      servers.cronometer = server // {
        env = server.env // {
          CRONOMETER_USERNAME.file = "/run/secrets/cronometer-email";
          CRONOMETER_PASSWORD.file = "/run/secrets/cronometer-password";
        };
      };
    };
  };
}
