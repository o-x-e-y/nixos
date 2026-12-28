{
  config,
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  cfg = config.apps.payday;
  python = pkgs.python3.withPackages (ps: [ (ps.toPythonModule pkgs.ortec-cli) ]);

  payday = pkgs.writeShellApplication {
    name = "payday";
    runtimeInputs = [
      (pkgs.callPackage "${inputs.bank-cli}/nix/actual-cli/package.nix" { })
      config.programs.claude-code.finalPackage
      pkgs.libnotify
    ];
    runtimeEnv = {
      ACTUAL_KEY_FILE = osConfig.sops.secrets.actual-api-key.path;
      ORTEC_COMPANY = config.programs.ortec.company;
      ORTEC_USER_FILE = config.programs.ortec.userFile;
      ORTEC_PASS_FILE = config.programs.ortec.passwordFile;
    };
    text = ''exec ${lib.getExe python} ${./payday.py} "$@"'';
  };

  daily = pkgs.writeShellScript "payday-daily" ''
    if ! ${lib.getExe payday}; then
      ${lib.getExe pkgs.libnotify} --app-name=payday "Payday update failed" "See: journalctl --user -u payday"
      exit 1
    fi
  '';
in
{
  options.apps.payday = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.apps.bank-cli.enable;
      description = "Estimate the next pay from ORTEC after the daily bank-cli run, put it in Actual and the calendar, and check each pay that comes in";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ payday ];

    systemd.user.services = {
      payday = {
        Unit.Description = "Update the payday estimate";
        Service = {
          Type = "oneshot";
          ExecStart = daily;
        };
      };
      # After the bank run, so a pay that just came in is linked to the schedule
      # before its amount changes.
      bank-cli.Unit = {
        OnSuccess = "payday.service";
        OnFailure = "payday.service";
      };
    };
  };
}
