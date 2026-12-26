{
  description = "Nixos main config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zed-extensions = {
      url = "github:DuskSystems/nix-zed-extensions";
    };

    nix-flatpak = {
      url = "github:gmodena/nix-flatpak/?ref=latest";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    oxeylyzer = {
      url = "github:o-x-e-y/oxeylyzer";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pathe-cli = {
      url = "github:o-x-e-y/pathe-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    canvas-cli = {
      url = "github:o-x-e-y/canvas-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ortec-mcp = {
      url = "github:o-x-e-y/ortec-mcp";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    route-cli = {
      url = "github:o-x-e-y/route-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Local until it has a remote. Commits there only arrive here after
    # `nix flake update bank-cli`.
    bank-cli = {
      url = "git+file:///home/oxey/Repos/bank-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    weather-cli = {
      url = "github:o-x-e-y/weather-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deepseek-harness.url = "github:moraxyc/deepseek-harness.nix";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rusty-teams = {
      url = "github:danieldaeschle/rusty-teams/v0.10.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Its nixpkgs doesn't follow ours: upstream only tests against its own pin.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # Pins the Gufo it was tested with. Its nixpkgs doesn't follow ours, because
    # that build isn't in Gufo's cache.
    muse-glimmer.url = "github:franzmoca/muse-glimmer-gufo-extension/v0.6.0";

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-flatpak,
      sops-nix,
      pathe-cli,
      ortec-mcp,
      route-cli,
      weather-cli,
      bank-cli,
      canvas-cli,
      deepseek-harness,
      disko,
      ...
    }@inputs:
    let
      mkHost =
        modules:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };

          modules = modules ++ [
            ./hosts/default/main-user.nix
            ./hosts/default/claude-code-override.nix

            {
              mainUser = {
                enable = true;
                username = "oxey";
              };

              claudeCodeOverride = {
                enable = true;
              }
              // nixpkgs.lib.importJSON ./hosts/default/claude-code-pin.json;

              nixpkgs.overlays = [
                pathe-cli.overlays.default
                ortec-mcp.overlays.default
                route-cli.overlays.default
                weather-cli.overlays.default
                bank-cli.overlays.default
                canvas-cli.overlays.default
                (final: _: {
                  # Upstream's cachix only holds dsh built from its own pinned
                  # nixpkgs; applying its overlay to ours changes every hash
                  # and compiles dsh locally.
                  dsh =
                    (import deepseek-harness.inputs.nixpkgs {
                      inherit (final.stdenv.hostPlatform) system;
                      overlays = [ deepseek-harness.overlays.default ];
                    }).dsh;
                })
              ];

              home-manager.sharedModules = [
                deepseek-harness.homeModules.default
                pathe-cli.homeManagerModules.default
                ortec-mcp.homeManagerModules.default
                route-cli.homeManagerModules.default
                weather-cli.homeManagerModules.default
                bank-cli.homeManagerModules.default
                canvas-cli.homeManagerModules.default
              ];
            }

            sops-nix.nixosModules.sops

            home-manager.nixosModules.home-manager
          ];
        };

      mkLaptop =
        host:
        mkHost [
          host
          ./hosts/default/configuration.nix
          ./hosts/default/wheelwizard-override.nix
          nix-flatpak.nixosModules.nix-flatpak
        ];
    in
    {
      # For nix-update, which finds a package through the flake's outputs.
      packages.x86_64-linux.gufo =
        nixpkgs.legacyPackages.x86_64-linux.callPackage ./home/programs/local-llm/gufo.nix
          { };

      nixosConfigurations.px13 = mkLaptop ./hosts/px13;
      nixosConfigurations.t14 = mkLaptop ./hosts/t14;

      nixosConfigurations.vps = mkHost [
        ./hosts/vps
        disko.nixosModules.disko
      ];

      templates = {
        rust = {
          path = ./templates/rust;
          description = "Rust template with flake and .envrc";
        };
        bun = {
          path = ./templates/bun;
          description = "Bun template with flake and .envrc";
        };
      };
    };
}
