{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "gufo";
  version = "0.46.0";

  # Gufo's flake needs its own binary cache or a long ROCm build. The release
  # archive bundles every library, glibc included.
  src = fetchurl {
    url = "https://github.com/gufo-org/gufo/releases/download/v${finalAttrs.version}/gufo-v${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-P0KW+cq3UQU4RCnStbvlAsbRGDqzokpg6VF8EICb/mI=";
  };

  installPhase = ''
    runHook preInstall
    mkdir $out
    cp -r . $out
    runHook postInstall
  '';

  # bin/gufo starts the bundled loader with the bundled libraries, so there is
  # nothing to patch.
  dontFixup = true;

  meta = {
    description = "Inference engine for AMD Ryzen AI machines";
    homepage = "https://github.com/gufo-org/gufo";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "gufo";
  };
})
