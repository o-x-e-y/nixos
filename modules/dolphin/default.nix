# Mario Kart Wii: WheelWizard + Dolphin + WiiCompiled, which are one setup
# rather than three alternatives. See ./mario-kart-wii.md for how they fit
# together, what the game image has to be, and the caveats.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.dolphin;

  # The latest release, which nixpkgs can lag behind. Only the version and hash
  # change, so unlike wheelwizard this builds from source.
  dolphin = pkgs.dolphin-emu.overrideAttrs (_old: rec {
    version = "2609a";

    src = pkgs.fetchFromGitHub {
      owner = "dolphin-emu";
      repo = "dolphin";
      tag = version;
      hash = "sha256-0yQVW7Q3EKqfGihVA9I8Ucs0Hn/QVGVXuZ8ePbCZ5TQ=";

      # Dolphin vendors its externals as submodules, and stamps the build
      # with the commit it came from -- the package's preConfigure feeds
      # that COMMIT file to cmake, so the fetch has to produce it.
      fetchSubmodules = true;
      leaveDotGit = true;
      postFetch = ''
        pushd $out
        git rev-parse HEAD 2>/dev/null >$out/COMMIT
        find $out -name .git -print0 | xargs -0 rm -rf
        popd
      '';
    };
  });
in
{
  options.modules.dolphin.enable = lib.mkEnableOption "Dolphin, with WheelWizard and WiiCompiled for Mario Kart Wii";

  config = lib.mkIf cfg.enable {
    # WheelWizard only installs and launches Retro Rewind; Dolphin is what
    # actually runs the game. WiiCompiled rides along because it consumes what
    # the pair produces: its --retro-dir wants the RetroRewind6 folder
    # WheelWizard installs under Dolphin's user directory.
    environment.systemPackages = [
      dolphin
      (pkgs.callPackage ./wheelwizard.nix { })
      (pkgs.callPackage ./wiicompiled.nix { })
    ];

    # The package ships $out/etc/udev/rules.d/51-usb-device.rules, which is what
    # lets Dolphin reach a GameCube controller adapter or a real Wiimote without
    # root. It does nothing unless udev is pointed at the package.
    services.udev.packages = [ dolphin ];
  };
}
