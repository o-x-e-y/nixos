{
  pkgs,
  config,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
    ./flatpak.nix
    ./fonts.nix
    ./hardware.nix
    ./lid.nix
    ./locale.nix
    ./nix-settings.nix
    ./px13.nix
    ./secrets.nix
    ./../../modules
  ];

  modules = {
    kanata.enable = true;
    opentabletdriver.enable = true;
    searx.enable = true;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  home-manager = {
    extraSpecialArgs = {
      inherit inputs;
      mainUser = config.mainUser;
    };
    useGlobalPkgs = true;
    useUserPackages = true;
    users = {
      "${config.mainUser.username}" = import ./home.nix;
    };
  };

  programs.firefox.enable = true;

  services.openssh.enable = true;

  environment.systemPackages = with pkgs; [
    git
    nixd
    gcc
    nixfmt
    fd
    nix-index
  ];

  # systemd already caps the journal at 4G by default; this bounds it by age too.
  services.journald.settings.Journal = {
    MaxRetentionSec = "6month";
  };

  # Leave at the release version of the first install; read the docs before changing.
  system.stateVersion = "24.11";
}
