{
  config,
  lib,
  pkgs,
  ...
}:
let
  theme = import ../../theme.nix;
  inherit (theme) colors;
  normal = builtins.elemAt colors.normal;
  bright = builtins.elemAt colors.bright;

  rgb =
    hex:
    lib.concatMapStringsSep "," (i: toString (lib.fromHexString (builtins.substring i 2 hex))) [
      0
      2
      4
    ];

  colorSet = {
    BackgroundNormal = rgb colors.background;
    BackgroundAlternate = rgb (normal 0);
    ForegroundNormal = rgb colors.foreground;
    ForegroundInactive = rgb (bright 0);
    ForegroundActive = rgb (bright 5);
    ForegroundLink = rgb (bright 6);
    ForegroundVisited = rgb (bright 5);
    ForegroundNegative = rgb (bright 1);
    ForegroundNeutral = rgb colors.orange;
    ForegroundPositive = rgb (bright 2);
    DecorationFocus = rgb colors.darkPurple;
    DecorationHover = rgb (normal 5);
  };

  colorScheme = lib.generators.toINI { } {
    "ColorEffects:Disabled" = {
      Color = "56,56,56";
      ColorAmount = "0";
      ColorEffect = 0;
      ContrastAmount = "0.65";
      ContrastEffect = 1;
      IntensityAmount = "0.1";
      IntensityEffect = 2;
    };
    "ColorEffects:Inactive" = {
      ChangeSelectionColor = true;
      Color = "112,111,110";
      ColorAmount = "0.025";
      ColorEffect = 2;
      ContrastAmount = "0.1";
      ContrastEffect = 2;
      Enable = true;
      IntensityAmount = "0";
      IntensityEffect = 0;
    };
    "Colors:Button" = colorSet;
    "Colors:Selection" = colorSet // {
      BackgroundNormal = rgb colors.darkPurple;
      BackgroundAlternate = rgb (normal 5);
    };
    "Colors:Tooltip" = colorSet;
    "Colors:View" = colorSet;
    "Colors:Window" = colorSet;
    General = {
      Name = "Vim Dark Hard";
      shadeSortColumn = true;
    };
    KDE.contrast = 4;
    WM = {
      activeBackground = rgb colors.background;
      activeBlend = rgb colors.foreground;
      activeForeground = rgb colors.foreground;
      inactiveBackground = rgb colors.background;
      inactiveBlend = rgb (normal 0);
      inactiveForeground = rgb (normal 7);
    };
  };

  # plasma-apply-colorscheme skips a scheme that is already set, so the name
  # changes with the colours to get edits to theme.nix applied.
  colorSchemeName = "VimDarkHard-${
    builtins.substring 0 8 (builtins.hashString "sha256" colorScheme)
  }";

  gruvboxPlasma = pkgs.fetchgit {
    url = "https://www.opencode.net/adhe/gruvboxplasma.git";
    rev = "990c7c0a212ba8f845cfd28d8259ebdb35fc7d0a";
    hash = "sha256-Vyb46IrLXU0wD3H+K4yCW0nPtunHRrzYIVS4zmTOyiE=";
  };

  dolphinPlaces = [
    {
      path = "${config.home.homeDirectory}/Repos";
      title = "Repos";
      icon = "folder-code-symbolic";
    }
    {
      path = "${config.home.homeDirectory}/Workouts";
      title = "Workouts";
      icon = "folder-chart";
    }
  ];
in
{
  home.packages = [
    ((pkgs.fluent-icon-theme.override { colorVariants = [ "yellow" ]; }).overrideAttrs (old: {
      postPatch = old.postPatch + ''
        grep -rliZ ffcb52 install.sh src | xargs -0 sed -i "s/#ffcb52/#${bright 3}/gI"
      '';
    }))
    pkgs.utterly-round-plasma-style
  ];

  xdg.dataFile = {
    "color-schemes/${colorSchemeName}.colors".text = colorScheme;
    # Breeze Dark only ships colours and takes its SVGs from the theme named
    # "default", which this replaces. It has to live in ~/.local/share to win
    # over the system's default theme.
    "plasma/desktoptheme/default".source = "${gruvboxPlasma}/plasmatheme/GruvboxPlasma";
  };

  home.activation.dolphinPlaces = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.python3.withPackages (ps: [ ps.lxml ])}/bin/python3 ${./places.py} \
      "${config.xdg.dataHome}/user-places.xbel" ${lib.escapeShellArg (builtins.toJSON dolphinPlaces)}
  '';

  programs.plasma = {
    enable = true;

    workspace = {
      enableMiddleClickPaste = false;
      theme = "breeze-dark";
      colorScheme = colorSchemeName;
      cursor = {
        theme = "Breeze";
        size = 24;
      };
      iconTheme = "Fluent-yellow-dark";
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
        autoSuspend.action = "nothing";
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
        inhibitLidActionWhenExternalMonitorConnected = false;
        autoSuspend = {
          action = "sleep";
          idleTimeout = 600;
        };
        turnOffDisplay.idleTimeoutWhenLocked = "immediately";
      };
      lowBattery = {
        whenLaptopLidClosed = "sleep";
        inhibitLidActionWhenExternalMonitorConnected = false;
        autoSuspend = {
          action = "sleep";
          idleTimeout = 600;
        };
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
        {
          name = "ELAN0676:00 04F3:3195 Mouse";
          vendorId = "04f3";
          productId = "3195";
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

    shortcuts."KDE Keyboard Layout Switcher"."Switch to Next Keyboard Layout" = [ ];

    spectacle.shortcuts = {
      captureRectangularRegion = [
        "Print"
        "Meta+S"
      ];
      launch = "Meta+Shift+S";
    };

    configFile = {
      # Not workspace.lookAndFeel: that re-applies the whole global theme,
      # overriding the window decorations and splash screen set above.
      kdeglobals.KDE.LookAndFeelPackage = "org.kde.breezedark.desktop";
      # Removed so the accent comes from the colour scheme.
      kdeglobals.General.AccentColor = null;
      kwinrc.Xwayland.Scale = 1.25;
      # plasma-manager has no scrollMethod for mice; 4 is libinput's
      # scroll-on-button-down.
      kcminputrc."Libinput/1133/50503/Logitech USB Receiver".ScrollMethod = 4;
      kiorc.Confirmations = {
        ConfirmDelete = true;
        ConfirmEmptyTrash = true;
      };
      spectaclerc = {
        General = {
          clipboardGroup = "PostScreenshotCopyImage";
          launchAction = "UseLastUsedCapturemode";
        };
        GuiConfig.quitAfterSaveCopyExport = true;
        Annotations = {
          freehandStrokeWidth = 6;
          textFont = "Noto Sans,20,-1,0,500,0,0,0,0,0,0,0,0,0,0,1,Medium";
          textFontColor = "170,85,127";
        };
      };
      # Set to false from System Settings at some point; plasma-manager has no
      # option for it.
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;
    };
  };
}
