{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "t14";

  home-manager.sharedModules = [ { apps.local-llm.models = [ "minicpm5" ]; } ];
}
