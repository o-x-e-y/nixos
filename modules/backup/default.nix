{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.backup;
  user = config.mainUser.username;

  unit = "restic-backups-drive";
  staging = "/run/${unit}/databases";
  excludes = "/run/${unit}/excludes";
  rcloneConfig = "/var/lib/${unit}/rclone.conf";

  # Prints what to back up. A plain copy of a database in use can be broken, so
  # sqlite copies those, and the originals are left out.
  prepare = pkgs.writeShellApplication {
    name = "backup-prepare";
    runtimeInputs = [
      pkgs.findutils
      pkgs.sqlite
    ];
    text = ''
      mkdir -p ${staging}
      : > ${excludes}
      for path in ${lib.escapeShellArgs cfg.paths}; do
        path=$(realpath -e "$path")
        while IFS= read -r -d "" file; do
          if [[ $(head -c 15 "$file" | tr -d '\0') == "SQLite format 3" ]]; then
            mkdir -p "${staging}$(dirname "$file")"
            sqlite3 -readonly "$file" ".backup '${staging}$file'"
            printf '%s\n' "$file" "$file-wal" "$file-shm" "$file-journal" >> ${excludes}
          fi
        done < <(find "$path" -type f -print0)
        # A path that is itself a database is already among the copies.
        [[ -f ${staging}$path ]] || echo "$path"
      done
      echo ${staging}
    '';
  };

  login = pkgs.writeShellApplication {
    name = "backup-login";
    runtimeInputs = [
      pkgs.gnugrep
      pkgs.rclone
    ];
    text = ''
      if [[ $EUID -ne 0 ]]; then
        echo "run this with sudo" >&2
        exit 1
      fi
      umask 077
      mkdir -p "$(dirname ${rcloneConfig})"
      set -a
      # shellcheck disable=SC1091
      source ${config.sops.templates."backup-env".path}
      set +a
      export RCLONE_CONFIG=${rcloneConfig}
      export RCLONE_CONFIG_DRIVE_TYPE=drive
      export RCLONE_CONFIG_DRIVE_SCOPE=drive.file
      # Without this Google only gives a refresh token at the first login ever.
      export RCLONE_CONFIG_DRIVE_AUTH_URL="https://accounts.google.com/o/oauth2/auth?prompt=consent"
      # Not `config reconnect`: that doesn't save the login when the remote
      # comes from the environment. This prints the login, so hide it.
      rclone config create drive drive scope=drive.file --auto-confirm >/dev/null
      if ! grep -q refresh_token ${rcloneConfig}; then
        echo "Google gave a login that ends within the hour; try again" >&2
        exit 1
      fi
      rclone lsd drive: --retries 1 --low-level-retries 1 >/dev/null
      echo "Logged in. Start the first backup with: sudo systemctl start ${unit}"
    '';
  };
in
{
  options.modules.backup = {
    enable = lib.mkEnableOption "a daily encrypted backup to Google Drive";

    paths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = ''
        Files and folders to back up. SQLite databases in them are restored to
        ${staging}, under their original path.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets = lib.genAttrs [
      "backup-drive-id"
      "backup-drive-secret"
      "backup-drive-password"
    ] (_: { });

    sops.templates."backup-env".content = ''
      RCLONE_CONFIG_DRIVE_CLIENT_ID=${config.sops.placeholder.backup-drive-id}
      RCLONE_CONFIG_DRIVE_CLIENT_SECRET=${config.sops.placeholder.backup-drive-secret}
    '';

    environment.systemPackages = [ login ];

    services.restic.backups.drive = {
      repository = "rclone:drive:backup";
      initialize = true;
      passwordFile = config.sops.secrets.backup-drive-password.path;
      environmentFile = config.sops.templates."backup-env".path;
      rcloneConfigFile = rcloneConfig;
      rcloneConfig = {
        type = "drive";
        # Only the files the backup made itself.
        scope = "drive.file";
      };
      dynamicFilesFrom = lib.getExe prepare;
      extraBackupArgs = [ "--exclude-file=${excludes}" ];
      pruneOpts = [
        # Otherwise a change to the paths starts a separate history.
        "--group-by host"
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 12"
      ];
      runCheck = true;
      # An hour after bank-cli.
      timerConfig = {
        OnCalendar = "09:00";
        Persistent = true;
      };
    };

    # A missed run starts on waking, often before the Wi-Fi is up.
    systemd.services.${unit} = {
      onFailure = [ "backup-failed.service" ];
      startLimitIntervalSec = 7200;
      startLimitBurst = 6;
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "10min";
        # Otherwise every failed try sends the message, not just the last one.
        RestartMode = "direct";
        StateDirectory = unit;
        StateDirectoryMode = "0700";
      };
    };

    systemd.services.backup-failed = {
      description = "Tell the user that the backup failed";
      serviceConfig = {
        Type = "oneshot";
        User = user;
      };
      script = ''
        export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
        ${lib.getExe pkgs.libnotify} --app-name=backup "Backup failed" "See: journalctl -u ${unit}"
      '';
    };
  };
}
