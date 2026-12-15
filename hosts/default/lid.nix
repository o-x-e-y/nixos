{ config, ... }:
{
  # PowerDevil owns the lid switch while Plasma runs -- it holds a logind
  # "handle-lid-switch" inhibitor -- and applies the per-profile
  # programs.plasma.powerdevil.*.whenLaptopLidClosed settings. These logind
  # settings cover the rest, such as the login screen, so keep both policies the
  # same: suspend on battery, never suspend on mains power.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  # PowerDevil only looks at the lid when it moves, after a resume or when a
  # monitor is unplugged, so unplugging the charger with the lid already shut
  # left the laptop running.
  systemd.services.suspend-if-lid-closed-on-battery = {
    description = "Suspend if the lid is closed on battery";
    serviceConfig.Type = "oneshot";
    script = ''
      grep -q closed /proc/acpi/button/lid/*/state || exit 0
      # The charger's name comes from the firmware: AC here, ACAD or ADP1 on
      # other laptops.
      for supply in /sys/class/power_supply/*; do
        if [ "$(cat "$supply/type")" = Mains ] && [ "$(cat "$supply/online")" = 1 ]; then
          exit 0
        fi
      done
      systemctl suspend
    '';
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${config.systemd.package}/bin/systemctl --no-block start suspend-if-lid-closed-on-battery.service"
  '';
}
