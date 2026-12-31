{
  pkgs,
  config,
  inputs,
  ...
}:
{
  imports = [
    ./desktop.nix
    ./flatpak.nix
    ./fonts.nix
    ./hardware.nix
    ./lid.nix
    ./locale.nix
    ./nix-settings.nix
    ./overlays.nix
    ./secrets.nix
    ./../../modules
  ];

  modules = {
    kanata = {
      enable = true;
      layouts = [
        "gust"
        "gust-adaptive"
        "qwerty"
      ];
    };
    opentabletdriver.enable = true;
    searx.enable = true;
  };

  wheelwizardOverride = {
    enable = true;
    version = "2.6.2";
    hash = "sha256-FAPl0ZcFYgk4VR6EUROQlc6ZcJNCH+K4xYPzvhI3k2E=";

    dolphin = {
      version = "2609a";
      hash = "sha256-0yQVW7Q3EKqfGihVA9I8Ucs0Hn/QVGVXuZ8ePbCZ5TQ=";
    };

    wiicompiled = {
      version = "0.2.34";
      hash = "sha256-fOrUVcom55bQ8xK/TGvYA3w9a2Ob/uf48GMuI52Hcmg=";
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.networkmanager.enable = true;

  home-manager = {
    extraSpecialArgs = {
      inherit inputs;
      mainUser = config.mainUser;
    };
    useGlobalPkgs = true;
    useUserPackages = true;
    sharedModules = [
      inputs.plasma-manager.homeModules.plasma-manager
      inputs.zed-extensions.homeManagerModules.default
    ];
    users = {
      "${config.mainUser.username}" = import ./home.nix;
    };
  };

  programs.firefox.enable = true;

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

  services.openssh.enable = true;
}
