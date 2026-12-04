{
  programs.plasma = {
    enable = true;

    workspace = {
      enableMiddleClickPaste = false;
      theme = "breeze-dark";
      colorScheme = "GruvboxColors";
      cursor = {
        theme = "Breeze";
        size = 24;
      };
      # lookAndFeel = "org.kde.breezedark.desktop";
      iconTheme = "Fluent-purple-dark";
      wallpaper = ./../../../public/wallpaper.png;
      soundTheme = "ocean";
      splashScreen = {
        theme = "Breeze";
      };
      windowDecorations = {
        library = "org.kde.kwin.aurorae";
        theme = "__aurorae__svg__Utterly-Round-Dark-Solid";
      };
    };

    powerdevil = {
      AC = {
        displayBrightness = 80;
        keyboardBrightness = 50;
        whenLaptopLidClosed = "lockScreen";
        # PowerDevil only honours the locked timeout while turning the display
        # off when idle is on, so the unlocked one is the longest it allows
        # (about a week) to keep the display on while in use.
        turnOffDisplay = {
          idleTimeout = 600000;
          idleTimeoutWhenLocked = "immediately";
        };
      };
      battery = {
        displayBrightness = 80;
        keyboardBrightness = 0;
        whenLaptopLidClosed = "sleep";
        turnOffDisplay.idleTimeoutWhenLocked = "immediately";
      };
      lowBattery = {
        whenLaptopLidClosed = "sleep";
        turnOffDisplay.idleTimeoutWhenLocked = "immediately";
      };
    };

    kwin = {
      nightLight = {
        enable = true;
        mode = "constant";
        temperature = {
          day = 5900;
          night = 5900;
        };
      };
    };

    input = {
      keyboard = {
        layouts = [
          { layout = "us"; }
          {
            layout = "us";
            variant = "dvorak";
          }
        ];
        options = [
          "caps:backspace"
        ];
      };

      mice = [
        {
          enable = true;
          name = "Logitech PRO X Wireless";
          vendorId = "046d";
          productId = "c094";
          acceleration = 0.15;
          accelerationProfile = "none";
        }
        {
          enable = true;
          name = "Logitech USB Receiver";
          vendorId = "046d";
          productId = "c547";
          acceleration = 0.15;
          accelerationProfile = "none";
        }
      ];

      touchpads = [
        {
          enable = true;
          name = "ELAN0676:00 04F3:3195 Touchpad";
          vendorId = "04f3";
          productId = "3195";
          accelerationProfile = "default";
          disableWhileTyping = true;
          leftHanded = false;
          middleButtonEmulation = false;
          naturalScroll = false;
          pointerSpeed = 0;
          tapToClick = true;
        }
      ];
    };

    configFile = {
      kwinrc.Xwayland.Scale = 1.25;
      # Set to false from System Settings at some point; plasma-manager has no
      # option for it.
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;
    };
  };
}
