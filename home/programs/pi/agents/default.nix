{
  config,
  lib,
  pkgs,
}:
let
  # Agents for @tintinweb/pi-subagents. Their extensions are loaded by path,
  # so the main session doesn't get them.
  agentFile = frontmatter: prompt: ''
    ---
    ${lib.concatStrings (lib.mapAttrsToList (k: v: "${k}: ${builtins.toJSON v}\n") frontmatter)}---

    ${prompt}'';

  agent = dir: import dir { inherit agentFile config pkgs; };
in
{
  calendar = agent ./calendar;
  web = agent ./web;
  general-purpose = agent ./general-purpose;
}
