# WiiCompiled statically recompiles Mario Kart Wii to a native binary --
# no emulator, no PowerPC at runtime. That makes this a toolchain
# wrapper rather than a game: the setup translates *your* PAL RMCP01
# disc to C++ and compiles it, so the product lands in
# $XDG_DATA_HOME/WiiCompiled and never in the store.
#
# WheelWizard cannot drive it here. Recomp mode is gated behind
# OperatingSystem.IsWindows() in SettingsManager.IsRecompModeActive(),
# the settings section is hidden off-Windows, and the recomp services
# are never registered at all -- which is why Dolphin stays, and
# why this is driven from the command line instead.
{ lib, pkgs }:
let
  version = "0.2.34";
  hash = "sha256-fOrUVcom55bQ8xK/TGvYA3w9a2Ob/uf48GMuI52Hcmg=";

  bundle = pkgs.appimageTools.extract {
    pname = "wiicompiled-setup";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://github.com/patchzyy/Wiicompiled/releases/download/v${version}/WiiCompiled-Setup-x86_64.AppImage";
      inherit hash;
    };
  };

  # The AppImage carries its own clang/lld/cmake/ninja, built against a
  # glibc distro: lld needs libicui18n.so.70, and clang looks for
  # crtbeginS.o and -lgcc in a GCC sysroot no FHS tree here provides,
  # so CMake's compiler test fails before a line of the game builds.
  # Nixpkgs' toolchain just works -- its clang wrapper already knows
  # where its crt objects and libgcc are. local-build.sh also picks up
  # llvm-ar/llvm-ranlib from whatever directory --cc lives in, so
  # these have to sit together rather than being passed as bare paths.
  toolchain = pkgs.runCommand "wiicompiled-toolchain" { } ''
    mkdir -p $out/bin
    ln -s ${pkgs.clang}/bin/clang      $out/bin/clang
    ln -s ${pkgs.clang}/bin/clang++    $out/bin/clang++
    ln -s ${pkgs.lld}/bin/ld.lld       $out/bin/ld.lld
    ln -s ${pkgs.llvm}/bin/llvm-ar     $out/bin/llvm-ar
    ln -s ${pkgs.llvm}/bin/llvm-ranlib $out/bin/llvm-ranlib
    ln -s ${pkgs.cmake}/bin/cmake      $out/bin/cmake
    ln -s ${pkgs.ninja}/bin/ninja      $out/bin/ninja
  '';

  # Reimplements the AppImage's AppRun, which cannot be reused as-is:
  # it stages the bundled workspace with `cp -r` out of $HERE, and
  # $HERE is a store path here, so every copy lands read-only and the
  # next version's `rm -rf` of it fails. Same staging plus a chmod.
  dispatch = pkgs.writeShellScriptBin "wiicompiled-dispatch" ''
    set -euo pipefail

    root="''${XDG_DATA_HOME:-$HOME/.local/share}/WiiCompiled"
    workspace="$root/workspace"
    bundle=${bundle}

    stage() {
      mkdir -p "$workspace/Launcher"
      if [ ! -f "$workspace/.bundle-version" ] ||
         [ "$(cat "$bundle/workspace/.bundle-version")" != "$(cat "$workspace/.bundle-version")" ]; then
        for dir in runtime aurora-main projects; do
          rm -rf "$workspace/$dir"
          cp -r "$bundle/workspace/$dir" "$workspace/$dir"
        done
        cp "$bundle/workspace/Launcher/local-build.sh" "$workspace/Launcher/local-build.sh"
        chmod -R u+w "$workspace"
        ${pkgs.patch}/bin/patch -p1 -d "$workspace" \
          < ${../../home/programs/wiicompiled/input-bindings-assign-analog.patch}
        # Last, so that a patch that stops applying fails every run instead
        # of only the first.
        cat "$bundle/workspace/.bundle-version" > "$workspace/.bundle-version"
      fi

      # Re-pointed on every run, exactly as AppRun does. CMake bakes
      # tool paths into build.ninja and ninja reruns any rule whose
      # command line changed, so the path string has to stay identical
      # across upgrades even as what it resolves to moves.
      [ -L "$workspace/toolchain" ] || rm -rf "$workspace/toolchain"
      [ -L "$workspace/native-prebuilt" ] || rm -rf "$workspace/native-prebuilt"
      ln -sfn "$bundle/usr/toolchain" "$workspace/toolchain"
      ln -sfn "$bundle/native-prebuilt" "$workspace/native-prebuilt"
    }

    # The setup writes its own launcher entries pointing straight at
    # the built binaries. Those resolve libstdc++ and zlib from the
    # sandbox, so a menu click outside it fails -- repoint them at the
    # wrappers, which re-enter the sandbox first.
    fix_desktop_entries() {
      local apps="''${XDG_DATA_HOME:-$HOME/.local/share}/applications"
      if [ -f "$apps/wiicompiled-base.desktop" ]; then
        sed -i 's|^Exec=.*|Exec=wiicompiled|' "$apps/wiicompiled-base.desktop"
      fi
      if [ -f "$apps/wiicompiled-retro-rewind.desktop" ]; then
        sed -i 's|^Exec=.*|Exec=wiicompiled-retro-rewind|' "$apps/wiicompiled-retro-rewind.desktop"
      fi
    }

    # local-build.sh links the game with the nixpkgs clang of the
    # day, which bakes that day's glibc store path in as the ELF
    # interpreter and leaves the binary with no RPATH. Nothing else
    # resolves its libraries: a nixpkgs ld.so searches only its own
    # lib directory and the ld.so.cache sitting at its own store
    # path, and buildFHSEnv shims the sandbox's generated cache into
    # whichever glibc *it* was built from. Those are the same file
    # only until nixpkgs moves glibc -- after that an already
    # compiled game dies on "libz.so.1: cannot open shared object
    # file", and once the old glibc is garbage collected it cannot
    # even exec. /lib64 inside the sandbox always resolves to the
    # current FHS glibc, so an interpreter pointed there survives
    # both, and the game never has to be recompiled for either.
    fix_interpreter() {
      local binary=$1 interp=/lib64/ld-linux-x86-64.so.2
      if [ "$(${pkgs.patchelf}/bin/patchelf --print-interpreter "$binary")" != "$interp" ]; then
        ${pkgs.patchelf}/bin/patchelf --set-interpreter "$interp" "$binary"
      fi
    }

    command=''${1:-}
    shift || true

    case "$command" in
      setup)
        stage
        # --fuse-ld resolves ld.lld off PATH, not off --cc's directory.
        export PATH=${toolchain}/bin:$PATH
        "$bundle/usr/bin/wiicompiled-setup" \
          --workspace "$workspace" \
          --translator-bin "$bundle/usr/bin/translator-cli" \
          --disc-tool-bin "$bundle/usr/bin/nodtool" \
          --cc ${toolchain}/bin/clang \
          --cxx ${toolchain}/bin/clang++ \
          --fuse-ld lld \
          --cmake ${toolchain}/bin/cmake \
          --ninja ${toolchain}/bin/ninja \
          --native-prebuilt-dir "$workspace/native-prebuilt" \
          "$@"
        fix_desktop_entries
        ;;
      play)
        profile=$1
        shift
        case "$profile" in
          Base) binary="$root/Install/Base/WiiCompiled" ;;
          RetroRewind) binary="$root/Install/RetroRewind/RetroRewind" ;;
        esac
        if [ ! -x "$binary" ]; then
          echo "WiiCompiled is not installed yet. Build it with:" >&2
          echo "  wiicompiled-setup install --game /path/to/RMCP01.wbfs" >&2
          exit 1
        fi
        fix_interpreter "$binary"
        exec "$binary" "$@"
        ;;
      *)
        echo "usage: wiicompiled-dispatch {setup|play} ..." >&2
        exit 1
        ;;
    esac
  '';

  fhsArgs = pkgs.appimageTools.defaultFhsEnvArgs;

  fhs = pkgs.buildFHSEnv (
    fhsArgs
    // {
      name = "wiicompiled-fhs";
      runScript = "${dispatch}/bin/wiicompiled-dispatch";

      # The AppImage runner's stock environment ships no ICU, and
      # .NET refuses to start without it -- translator-cli dies in a
      # static constructor before it translates anything. Everything
      # else the translation and the game need (Vulkan, SDL's Wayland
      # and X11 backends, libstdc++, zlib) that environment already
      # has, which is why it is extended rather than replaced.
      targetPkgs = pkgs: (fhsArgs.targetPkgs pkgs) ++ [ pkgs.icu ];
    }
  );
in
pkgs.symlinkJoin {
  name = "wiicompiled-${version}";

  paths = [
    (pkgs.writeShellScriptBin "wiicompiled-setup" ''
      exec ${fhs}/bin/wiicompiled-fhs setup "$@"
    '')
    (pkgs.writeShellScriptBin "wiicompiled" ''
      exec ${fhs}/bin/wiicompiled-fhs play Base "$@"
    '')
    (pkgs.writeShellScriptBin "wiicompiled-retro-rewind" ''
      exec ${fhs}/bin/wiicompiled-fhs play RetroRewind "$@"
    '')
  ];

  # No desktop entries are shipped: the game does not exist until the
  # setup has compiled it, and the setup writes its own entries then
  # (repaired above).
  meta = {
    description = "Native PC port of Mario Kart Wii, made with static recompilation";
    homepage = "https://github.com/patchzyy/Wiicompiled";
    license = lib.licenses.gpl3Only;
    mainProgram = "wiicompiled";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
