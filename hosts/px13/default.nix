{
  config,
  inputs,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.asus-proart-px13-hn7306eac
  ];

  networking.hostName = "px13";

  modules.actual.enable = true;
  modules.backup = {
    enable = true;
    paths =
      let
        home = "/home/${config.mainUser.username}";
      in
      [
        "/var/lib/actual"
        "${home}/.local/share/bank-cli/bank.db"
        "${home}/.config/bank-cli/categories.toml"
        "${home}/.config/payday/settings.toml"
      ];
  };

  sops.secrets = lib.genAttrs [ "bank-key" "bank-app-id" "actual-api-key" ] (_: {
    owner = config.mainUser.username;
  });

  home-manager.sharedModules = [
    {
      apps.local-llm.models = [
        "muse-glimmer"
        "qwen4"
      ];
    }
  ];

  # For the muse-glimmer model: without this cache its Gufo is a ROCm source
  # build. Rebuild once with the cache before adding that model.
  nix.settings.extra-substituters = [ "https://gufo.cachix.org" ];
  nix.settings.extra-trusted-public-keys = [
    "gufo.cachix.org-1:rfZe3n4lHINgyoACKzs5EthIZmBNvEyCCtufUpth0PE="
  ];

  # By default the GPU can only map half of RAM, 32 of the 64 GB, which is
  # too little for a 30-40 GB model plus its context. 12582912 4 KiB pages
  # is 48 GiB, leaving 16 for everything else.
  boot.kernelParams = [
    "ttm.pages_limit=12582912"
    "ttm.page_pool_size=12582912"
  ];
}
