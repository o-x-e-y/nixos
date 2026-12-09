{
  config,
  lib,
  ...
}:
let
  cfg = config.modules.searx;
in
{
  options.modules.searx = {
    enable = lib.mkEnableOption "SearXNG on localhost, for pi's web agent";
  };

  config = lib.mkIf cfg.enable {
    sops.secrets.searx-secret-key = { };
    sops.templates."searx-env".content = ''
      SEARX_SECRET_KEY=${config.sops.placeholder.searx-secret-key}
    '';

    services.searx = {
      enable = true;
      environmentFile = config.sops.templates."searx-env".path;
      settings = {
        # DuckDuckGo answers every query with a CAPTCHA. Plain "google" is
        # disabled upstream; "google cse" is the Google engine that works.
        use_default_settings.engines.keep_only = [
          "google cse"
          "brave"
        ];
        server = {
          bind_address = "127.0.0.1";
          port = 8888;
          secret_key = "@SEARX_SECRET_KEY@";
          limiter = false;
        };
        search.formats = [
          "html"
          "json"
        ];
      };
    };
  };
}
