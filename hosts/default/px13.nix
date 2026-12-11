{ inputs, pkgs, ... }:
{
  imports = [ inputs.nixos-hardware.nixosModules.asus-proart-px13-hn7306eac ];

  # The profile requires Linux 7.0 or newer; the default 6.18 LTS lacks the
  # HN7306's audio quirk and asus-armoury support.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # By default the GPU can only map half of RAM, 32 of the 64 GB, which is
  # too little for a 30-40 GB model plus its context. 12582912 4 KiB pages
  # is 48 GiB, leaving 16 for everything else.
  boot.kernelParams = [
    "ttm.pages_limit=12582912"
    "ttm.page_pool_size=12582912"
  ];
}
