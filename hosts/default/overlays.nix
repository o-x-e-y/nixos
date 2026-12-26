{ inputs, ... }:
{
  nixpkgs.overlays = [
    inputs.zed-extensions.overlays.default
    inputs.oxeylyzer.overlays.default
    inputs.rusty-teams.overlays.default
    (final: _: {
      claude-desktop =
        inputs.llm-agents.packages.${final.stdenv.hostPlatform.system}.claude-desktop.override
          (prev: {
            # The app's sandbox shows root-owned files as nobody's, and
            # ssh refuses such a config. Bind user-owned copies over them.
            buildFHSEnv =
              args:
              prev.buildFHSEnv (
                args
                // {
                  extraPreBwrapCmds = args.extraPreBwrapCmds + ''
                    ssh_config_args() {
                      local dir="$XDG_RUNTIME_DIR/claude-desktop-ssh" n=0 i
                      mkdir -p "$dir"
                      for i in "$HOME/.ssh/config" $(sed -n 's/^Include //p' /etc/ssh/ssh_config); do
                        [ -f "$i" ] || continue
                        install -m 600 "$i" "$dir/$n"
                        echo --ro-bind "$dir/$n" "$(realpath "$i")"
                        n=$((n + 1))
                      done
                    }
                  '';
                  extraBwrapArgs = args.extraBwrapArgs ++ [ "$(ssh_config_args)" ];
                }
              );
          });
    })
  ];
}
