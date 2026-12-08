{ pkgs }:
let
  description = "Coach the rider's training (cycling, running, strength) from the current block's folder and its PLAN.md. Where things live, the tooling and data sources, the rider, and the rules two blocks earned.";
in
import ../shared-skill.nix { inherit pkgs; } {
  name = "coach";
  title = "Coaching the rider's training";
  description = "${description} Optionally pulls recent rides and nutrition.";
  skillDescription = "${description} Use when asked about training, a ride or run just done, FTP, fuelling, the session log, or whether a quality session should go ahead.";
  argumentHint = ''[notes, a question, and/or "pull the last N days"]'';
  allowedTools = "Read, Grep, Glob, Bash(date:*), Bash(intervals-icu:*), Bash(weather:*), Bash(nix-shell:*), Bash(python3:*), mcp__plugin_hm_cronometer__get_food_log, mcp__plugin_hm_cronometer__get_daily_nutrition, mcp__plugin_hm_cronometer__get_nutrition_scores, mcp__plugin_hm_cronometer__get_biometrics";
  body = ./body.md;

  claudeCodeTokens = {
    "@PROMPT@" = "prompt";

    "@TODAY@" = ''Today: !`date +"%A %-d %B %Y"`'';

    "@NO_PULL_PARA@" = ''
      **Nothing is pulled unless the prompt asks for it.** A bare `/coach`, or a question
      the repo already answers, reads files only. Fetch when the prompt asks for recent
      training ("pull the last 3 days", "how did this week go"), or when a claim needs
      evidence the repo does not hold.'';

    "@TASK_INPUT@" = ''
      Then:

      **$ARGUMENTS**

      It may carry notes on a ride just done, a question, a request to pull data, or
      several at once. Take it as written.'';

    "@EMPTY_CASE@" = "**Empty** — a bare `/coach`:";
  };

  dshTokens = {
    "@PROMPT@" = "request";

    "@TODAY@" = ''
      Run `date +"%A %-d %B %Y"` first — several rules below turn on where today sits
      in the block.'';

    "@NO_PULL_PARA@" = ''
      **Nothing is pulled unless the request asks for it.** A bare "how's the block
      going", or a question the repo already answers, reads files only. Fetch when the
      request asks for recent training ("pull the last 3 days", "how did this week go"),
      or when a claim needs evidence the repo does not hold.'';

    "@TASK_INPUT@" = ''
      Then take the request as written. It may carry notes on a ride just done, a
      question, a request to pull data, or several at once.'';

    "@EMPTY_CASE@" = "**Nothing specific** —";
  };
}
