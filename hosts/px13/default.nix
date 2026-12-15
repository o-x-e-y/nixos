{ inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.asus-proart-px13-hn7306eac
  ];

  networking.hostName = "px13";

  home-manager.sharedModules = [ { apps.pi.localModel = "qwen4"; } ];

  # By default the GPU can only map half of RAM, 32 of the 64 GB, which is
  # too little for a 30-40 GB model plus its context. 12582912 4 KiB pages
  # is 48 GiB, leaving 16 for everything else.
  boot.kernelParams = [
    "ttm.pages_limit=12582912"
    "ttm.page_pool_size=12582912"
  ];
}
