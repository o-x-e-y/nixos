# One document rendered for both harnesses, so the two can't drift: as two
# files, coach's had drifted 41 lines apart by 2 Sep 2026. Claude Code
# substitutes $ARGUMENTS and expands !`date`, dsh does neither, so its copy
# names the request in prose and asks for the date to be run. The frontmatter
# keys differ too, and dsh wants an H1.
#
# @HOME_TOWN@ and @HOME_STOP@ come from sops at load time, so the repo never
# holds them; Claude Code needs `Bash(cat /run/secrets/home-*)` for those.
#
# A body without @TASK_INPUT@ comes through unchanged: Claude Code appends the
# arguments itself when the command never mentions them. A body with @TODAY@
# needs `Bash(date:*)` in allowedTools for Claude Code to expand it.
#
# `tokens` fills in the same text for both harnesses; `claudeCodeTokens` and
# `dshTokens` replace the defaults below for one of them.
{ pkgs }:
{
  name,
  title,
  description,
  body,
  # Also the summary dsh's catalog shows, so it decides when this gets loaded.
  skillDescription ? description,
  argumentHint ? null,
  allowedTools ? null,
  tokens ? { },
  claudeCodeTokens ? { },
  dshTokens ? { },
}:

let
  inherit (pkgs) lib;

  render =
    defaults: overrides:
    let
      all = defaults // tokens // overrides;
    in
    builtins.replaceStrings (builtins.attrNames all) (builtins.attrValues all) (builtins.readFile body);
in
{
  # A string, not a path: home-manager's claude-code module routes `commands`
  # entries through `if lib.isPath content then source else text`, and a
  # derivation is neither a path nor a string as far as that check is concerned.
  commandText = lib.concatStringsSep "\n" (
    [
      "---"
      "description: ${description}"
    ]
    ++ lib.optional (argumentHint != null) "argument-hint: ${argumentHint}"
    ++ lib.optional (allowedTools != null) "allowed-tools: ${allowedTools}"
    ++ [
      "---"
      ""
      (render {
        "@TODAY@" = ''Today: !`date +"%A %-d %B %Y (%Y-%m-%d)"`'';
        "@HOME_TOWN@" = "!`cat /run/secrets/home-town`";
        "@HOME_STOP@" = "!`cat /run/secrets/home-stop`";
        "@TASK_INPUT@" = ''
          **The request:**

          $ARGUMENTS'';
      } claudeCodeTokens)
    ]
  );

  # A directory, as dsh's tool-skill scanner expects: one SKILL.md per
  # subdirectory. Invocation keys are left unset, so the skill is both in the
  # model's catalog and typeable as a slash command.
  skills = pkgs.runCommand "dsh-skills-${name}" { } ''
    mkdir -p "$out/${name}"
    cp ${pkgs.writeText "SKILL.md" ''
      ---
      name: ${name}
      description: ${skillDescription}
      ---

      # ${title}

      ${render {
        "@TODAY@" =
          ''Run `date +"%A %-d %B %Y (%Y-%m-%d)"` first; everything below that says "today" reads against what it prints.'';
        "@HOME_TOWN@" = "the town in `/run/secrets/home-town`";
        "@HOME_STOP@" = "the coordinates in `/run/secrets/home-stop`";
        "@TASK_INPUT@" =
          "Take the request as written: the text that came with the invocation, or the question this was loaded for.";
      } dshTokens}
    ''} "$out/${name}/SKILL.md"
  '';
}
