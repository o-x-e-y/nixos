# Unlike the nixpkgs package this does not build from source. Doing that
# means keeping a regenerated NuGet lockfile in step with upstream (and
# since 2.5.0, with .NET 10), whereas the release asset only needs a new
# version + hash here -- the same
# deal as hosts/default/claude-code-override.nix.
{ lib, pkgs }:
let
  version = "2.6.2";
  hash = "sha256-FAPl0ZcFYgk4VR6EUROQlc6ZcJNCH+K4xYPzvhI3k2E=";

  # Releases ship one self-contained single-file binary: the runtime,
  # the managed assemblies and every native library sit bundled behind
  # the apphost, which finds them through absolute file offsets baked
  # in at publish time. patchelf shifts those offsets, so the usual
  # autoPatchelfHook repackaging dies at startup with "Arithmetic
  # overflow while reading bundle". The binary has to stay byte for
  # byte intact, which rules out patching its /lib64 interpreter and
  # leaves an FHS sandbox as the way to satisfy it -- the native
  # libraries it unpacks into a temp dir at runtime are equally
  # unpatchable, and resolve against the sandbox too.
  binary = pkgs.runCommand "wheelwizard-bin-${version}" { } ''
    install -Dm755 ${
      pkgs.fetchurl {
        url = "https://github.com/TeamWheelWizard/WheelWizard/releases/download/v${version}/WheelWizard_Linux";
        inherit hash;
      }
    } $out/bin/WheelWizard
  '';

  fhsEnv = pkgs.buildFHSEnv {
    name = "wheelwizard-fhs";
    runScript = "${binary}/bin/WheelWizard";

    # /etc/ssl/certs, /etc/fonts and /run come from the host, so TLS,
    # system fonts and the GPU driver need nothing declared here.
    targetPkgs =
      pkgs: with pkgs; [
        icu # .NET globalization
        openssl # .NET crypto and TLS
        zlib # System.IO.Compression.Native
        fontconfig
        freetype
        libglvnd # libGL, for Avalonia's renderer
        xdg-utils # the in-app "open folder"/"open link" buttons

        libx11
        libxcursor
        libxext
        libxi
        libxrandr
        libxrender
        libice
        libsm
      ];
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "wheelwizard";
  inherit version;

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    ln -s ${fhsEnv}/bin/wheelwizard-fhs $out/bin/WheelWizard

    # The release assets are the bare binary, so the desktop entries
    # and icon come from the nixpkgs package's source instead. They
    # only reference `WheelWizard` on PATH, so they stay valid across
    # versions even while this pin runs ahead of nixpkgs.
    install -Dm444 -t $out/share/applications \
      ${pkgs.wheelwizard.src}/Flatpak/io.github.TeamWheelWizard.WheelWizard.desktop \
      ${pkgs.wheelwizard.src}/Flatpak/io.github.TeamWheelWizard.WheelWizard-url-handler.desktop

    install -Dm444 ${pkgs.wheelwizard.src}/Flatpak/io.github.TeamWheelWizard.WheelWizard.png \
      $out/share/icons/hicolor/256x256/apps/io.github.TeamWheelWizard.WheelWizard.png

    runHook postInstall
  '';

  meta = {
    description = "WheelWizard, Retro Rewind Launcher";
    homepage = "https://github.com/TeamWheelWizard/WheelWizard";
    license = lib.licenses.gpl3Only;
    mainProgram = "WheelWizard";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
