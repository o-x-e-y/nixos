{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.bash;

  # `claude-hash` comes from home/programs/claude-code.
  update = pkgs.writeShellApplication {
    name = "update";
    runtimeInputs = [
      pkgs.jq
      pkgs.nix-update
    ];
    text = ''
      cd ~/nixos

      nix flake update --commit-lock-file
      nix-update --flake gufo --commit

      pin=hosts/default/claude-code-pin.json
      new=$(claude-hash)
      echo "$new" >"$pin"
      git diff --quiet HEAD -- "$pin" \
        || git commit -m "Update claude code to $(jq -r .version "$pin")" "$pin"
    '';
  };
in
{
  options.apps.bash = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable bash settings";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ update ];

    programs.bash = {
      enable = true;
      historyControl = [ "ignoreboth" ]; # ignore both duplicates and space in history
      shellAliases = {
        "ls" = "ls --color=auto";
        "ll" = "ls --color=auto -l";
        "grep" = "grep --color=auto";
        "hgrep" = "history | grep";
        ".." = "cd ..";
        "rebuild" = "sudo nixos-rebuild switch --flake ~/nixos#${osConfig.networking.hostName}";
        "trash-size" = "du -sb ~/.local/share/Trash | cut -f1 | numfmt --to=iec-i --suffix=B";
        "rebuild-boot" = "sudo /nix/var/nix/profiles/system/bin/switch-to-configuration boot";
      };
    };
  };
}
