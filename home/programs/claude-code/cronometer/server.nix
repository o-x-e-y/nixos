# The cronometer MCP server as both Claude Code (./default.nix) and dsh
# (../../dsh) launch it; each adds the credentials its own way.
#
# cronometer-api-mcp is not in nixpkgs, and nixpkgs' python3Packages.mcp
# (1.27.1) is below the >=1.29 it requires, so it is run from PyPI through uvx
# rather than built here. Pinned, and pointed at nixpkgs' Python so uv never
# downloads a non-NixOS interpreter.
{ pkgs, timeZone }:
{
  command = pkgs.lib.getExe' pkgs.uv "uvx";
  args = [
    "--python"
    "${pkgs.python314}/bin/python3"
    "cronometer-api-mcp==0.2.1"
  ];
  env = {
    CRONOMETER_ACCOUNT_TZ = timeZone;
    UV_PYTHON_DOWNLOADS = "never";
  };
}
