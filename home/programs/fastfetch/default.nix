{
  config,
  lib,
  ...
}:
let
  cfg = config.apps.fastfetch;
in
{
  options.apps.fastfetch = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable fastfetch package";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.fastfetch = {
      enable = true;
      settings = {
        logo = {
          type = "command-raw";
          source = "cat \"$(shuf -n1 -e ${./../../../public/ansi-23}/*)\"";
        };
        display = {
          separator = ": ";
          color = "green";
        };
        general = {
          thread = true;
        };
        modules = [
          {
            type = "title";
            format = "{#red}[{#}{6}{7}{8} {#magenta}{3}{#red}]{#}";
            color = {
              user = "yellow";
              at = "cyan";
              host = "blue";
            };
          }
          {
            type = "separator";
            string = "-";
            length = 30;
          }
          "os"
          "host"
          "kernel"
          "uptime"
          "packages"
          "shell"
          "de"
          "wm"
          "wmtheme"
          "theme"

          "break"
          {
            type = "cpu";
            showPeCoreCount = true;
            temp = true;
          }
          {
            type = "gpu";
            driverSpecific = true;
            temp = true;
            format = "{name} ({core-count}) @ {frequency} - {temperature} ({dedicated-used} / {dedicated-total}, {dedicated-percentage-num})";
          }
          {
            type = "memory";
            format = "{} / {}";
          }
          {
            type = "physicaldisk";
            key = "Disk";
          }
          {
            type = "display";
            format = "{width}x{height} @ {preferred-refresh-rate} in {inch}\" [{type}]";
          }
          {
            type = "battery";
            temp = true;
            format = "{4} - [{5}]";
          }

          "break"
          {
            type = "weather";
            timeout = 1000;
          }

          "break"
          "version"
          "break"
          "colors"
        ];
      };
    };
  };
}
