{
  pkgs,
  # The default only keeps this importable on its own.
  user ? "oxey",
}:

let
  description = builtins.replaceStrings [ "\n" ] [ " " ] ''
    The user's Letterboxd -- their watchlist, their ratings, what they have seen, and
    recommendations built on a profile of their taste. Read-only from public pages; it
    cannot rate, review, or add to a watchlist.'';
in
import ../shared-skill.nix { inherit pkgs; } {
  name = "boxd";
  title = "The user's Letterboxd";
  inherit description;
  skillDescription = builtins.replaceStrings [ "\n" ] [ " " ] ''
    ${description} Use when asked what to watch, what is on the watchlist, what they
    thought of a film, or for a film recommendation.'';
  argumentHint = "[${
    builtins.concatStringsSep " | " [
      "what should I watch tonight"
      "is <film> on my watchlist"
      "recommend me something"
      "what did I think of <film>"
    ]
  }]";
  allowedTools = "Bash(boxd:*), Bash(date:*)";
  body = ./body.md;

  tokens = {
    "@USER@" = user;
    # Rewritten by `/boxd refresh-taste`, which keeps the lines marked "by their
    # own account". Committed so every /boxd starts knowing the viewer at no
    # request cost; regenerate it when it drifts from the diary.
    "@TASTE@" = builtins.readFile ./taste.md;
  };

  dshTokens = {
    "@TODAY@" = ''
      Run `date +"%A %-d %B %Y (%Y-%m-%d)"` first if the request turns on the
      date at all — "tonight", "this weekend", "what came out this year".'';

    "@TASK_INPUT@" = ''
      Then take the request as written — the text that came with the
      invocation, or the question this was loaded for. It may name a film, a
      mood, a runtime, a decade, or none of those.'';
  };
}
