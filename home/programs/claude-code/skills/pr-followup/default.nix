{ pkgs }:
import ../shared-skill.nix { inherit pkgs; } {
  name = "pr-followup";
  title = "Following up on reviewed pull requests";
  description = "Use when the user wants to know whether pull requests they reviewed can be approved now. Checks each one for commits pushed since their review, verifies every review point against the new code, runs the tests and reports which are ready.";
  argumentHint = "[PR numbers or author]";
  body = ./body.md;
}
