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
      plasma-manager,
      home-manager,
      zed-extensions,
      nix-flatpak,
      sops-nix,
      oxeylyzer,
      pathe-cli,
      ortec-mcp,
      route-cli,
      weather-cli,
      canvas-cli,
      deepseek-harness,
      llm-agents,
      disko,
      rusty-teams,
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

          {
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

            nixpkgs.overlays = [
              zed-extensions.overlays.default
              oxeylyzer.overlays.default
              rusty-teams.overlays.default
              (final: _: {
                claude-desktop =
                  llm-agents.packages.${final.stdenv.hostPlatform.system}.claude-desktop.override
                    (prev: {
                      # The app's sandbox shows root-owned files as nobody's, and
                      # ssh refuses such a config. Bind user-owned copies over them.
                      buildFHSEnv =
                        args:
                        prev.buildFHSEnv (
                          args
                          // {
                            extraPreBwrapCmds = args.extraPreBwrapCmds + ''
                              ssh_config_args() {
                                local dir="$XDG_RUNTIME_DIR/claude-desktop-ssh" n=0 i
                                mkdir -p "$dir"
                                for i in "$HOME/.ssh/config" $(sed -n 's/^Include //p' /etc/ssh/ssh_config); do
                                  [ -f "$i" ] || continue
                                  install -m 600 "$i" "$dir/$n"
                                  echo --ro-bind "$dir/$n" "$(realpath "$i")"
                                  n=$((n + 1))
                                done
                              }
                            '';
                            extraBwrapArgs = args.extraBwrapArgs ++ [ "$(ssh_config_args)" ];
                          }
                        );
                    });
              })
            ];

            home-manager.sharedModules = [
              plasma-manager.homeModules.plasma-manager
              zed-extensions.homeManagerModules.default
            ];
          }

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
