{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.mainUser.username;
in
{
  sops = {
    defaultSopsFile = ./../../secrets/secrets.yaml;
    age.keyFile = "/home/${user}/.config/sops/age/keys.txt";

    secrets =
      lib.genAttrs
        [
          "canvas-api-key"
          # minecraft server addresses
          "grahp-city"
          "grahp-survival"
          "discord-thingy-token"
          "deepseek-api-key"
          "dashscope-api-key"
          "cronometer-email"
          "cronometer-password"
          "intervals_icu_key"
          # ids the coach skill and intervals-icu read at run time, kept out of this repo
          "intervals-icu-athlete-id"
          "gcal-id"
          "garmin-connect-email"
          "garmin-connect-password"
          "justwatch-email"
          "justwatch-password"
          "ortec-email"
          "ortec-password"
          "git_fhict_token"
          # fine-grained PAT for gh, scoped to the repos Claude may touch
          "github_token"
          "github_innergames_token"
          "ns-api-key"
          "routes-api-key"
          # places near home, kept out of the repo; skills and weather read them
          "home-town"
          "home-stop"
          "home-weather"
          "weather-places"
          "gcal-pi-secret"
        ]
        (_: {
          owner = user;
        })
      // {
        github_ssh_key = {
          owner = user;
          path = "/home/${user}/.ssh/id_ed25519_github";
          mode = "0600";
        };
      };

    templates."dsh-env" = {
      content = ''
        DEEPSEEK_API_KEY=${config.sops.placeholder.deepseek-api-key}
        DASHSCOPE_API_KEY=${config.sops.placeholder.dashscope-api-key}
        CRONOMETER_USERNAME=${config.sops.placeholder.cronometer-email}
        CRONOMETER_PASSWORD=${config.sops.placeholder.cronometer-password}
      '';
      owner = user;
      mode = "0600";
    };

    # the names `route --from` and `--to` accept
    templates."route-places" = {
      content = ''
        home-stop: ${config.sops.placeholder.home-stop}
      '';
      owner = user;
      mode = "0600";
    };

    templates."git-credentials-fhict" = {
      content = ''
        username=oxey
        password=${config.sops.placeholder.git_fhict_token}
      '';
      owner = user;
      mode = "0600";
    };
  };

  environment.systemPackages = [ pkgs.sops ];
}
