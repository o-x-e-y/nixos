{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.apps.vscodium;
in
{
  config = lib.mkIf (cfg.enable && cfg.useExtensions) {
    programs.vscodium = {
      profiles.default = {
        extensions =
          with pkgs.vscode-extensions;
          [
            ritwickdey.liveserver
            tamasfe.even-better-toml
            mechatroner.rainbow-csv
            davidanson.vscode-markdownlint
            kamikillerto.vscode-colorize
            myriad-dreamin.tinymist
            rust-lang.rust-analyzer
            tomoki1207.pdf
            cweijan.vscode-database-client2
            jebbs.plantuml
            jnoortheen.nix-ide
            jdinhlife.gruvbox
            charliermarsh.ruff
            astral-sh.ty
            vadimcn.vscode-lldb
            ziglang.vscode-zig
            james-yu.latex-workshop
            humao.rest-client
            mikestead.dotenv
            pkgs.vscode-extensions."13xforever".language-x86-64-assembly

            # bradlc.vscode-tailwindcss
            # austenc.tailwind-docs
            # bourhaouta.tailwindshades
            # huber-baste.msgpack
            # github.vscode-github-actions
            # ms-vscode.makefile-tools
            # qwtel.sqlite-viewer
          ]
          ++ pkgs.vscode-utils.extensionsFromVscodeMarketplace [
            {
              name = "vim-theme";
              publisher = "harryhopkinson";
              version = "1.1.8";
              sha256 = "sha256-W/OaCEhMbBkmtqIezTs0DJbZQyUVMshY3XiPPHcgf7Y=";
            }
            {
              name = "gruvbox-material-icon-theme";
              publisher = "jonathanharty";
              version = "1.1.5";
              sha256 = "sha256-86UWUuWKT6adx4hw4OJw3cSZxWZKLH4uLTO+Ssg75gY=";
            }
          ];
      };
    };
  };
}
