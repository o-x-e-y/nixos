{ pkgs }:
let
  description = "What is playing at Pathé -- a day's programme, when a given film plays (with booking links and time-of-day windows), what is new, and the arthouse (In the Picture), Pride Night and classics strands. Read-only from the public Pathé API; it cannot book a seat.";
in
import ../shared-skill.nix { inherit pkgs; } {
  name = "pathe";
  title = "What is playing at Pathé";
  inherit description;
  skillDescription = "${description} Use when asked what is playing at Pathé, when a film plays, or about a strand like arthouse or Pride Night.";
  argumentHint = "[wat draait er vanavond | wanneer draait <film> | nieuw | arthouse | pride | classics]";
  allowedTools = "Bash(pathe:*), Bash(date:*)";
  body = ./body.md;

  dshTokens = {
    "@TODAY@" = ''
      Run `date +"%A %-d %B %Y (%Y-%m-%d)"` first — the date rules below read
      against it, and relative phrases like "this weekend" are worked out from
      what it prints.'';

    "@TASK_INPUT@" = ''
      Then take the request as written — the text that came with the invocation,
      or the question this was loaded for. It may name a film, a cinema, a day,
      a strand, or none of those.'';
  };
}
