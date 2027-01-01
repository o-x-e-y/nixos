{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "t14";

  modules.steam.enable = false;

  home-manager.sharedModules = [ { apps.local-llm.models = [ "minicpm5" ]; } ];
}
