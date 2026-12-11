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

  # Both of those only act on the lid closing. Unplugging the charger with the
  # lid already shut, or a wakeup with it shut, left the laptop running.
  # Started by the resume hook rather than wanted by suspend.target: a suspend
  # requested from inside this unit would merge into its own running job, and
  # the resume after it would go unchecked.
  systemd.services.suspend-if-lid-closed-on-battery = {
    description = "Suspend if the lid is closed on battery";
    serviceConfig.Type = "oneshot";
    # The wait lets a lid that just opened, and woke the laptop, report it.
    script = ''
      sleep 5
      grep -q closed /proc/acpi/button/lid/*/state || exit 0
      # The charger's name comes from the firmware: AC here, ACAD or ADP1 on
      # other laptops.
      for supply in /sys/class/power_supply/*; do
        if [ "$(cat "$supply/type")" = Mains ] && [ "$(cat "$supply/online")" = 1 ]; then
          exit 0
        fi
      done
      docked=$(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager Docked)
      [ "$docked" = "b false" ] || exit 0
      systemctl suspend
    '';
  };

  powerManagement.resumeCommands = ''
    systemctl --no-block start suspend-if-lid-closed-on-battery.service
  '';

  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${config.systemd.package}/bin/systemctl --no-block start suspend-if-lid-closed-on-battery.service"
  '';
}
