# The prompt shared by Claude Code, ../dsh and ../pi. Each harness renders
# the paragraphs it can act on, by name or by exclusion:
#   render (removeAttrs (paragraphs { }) [ "calendar" ])
{ lib }:
let
  order = [
    "environment"
    "code"
    "subagents"
    "privacy"
    "calendar"
  ];
in
{
  paragraphs =
    {
      subagentModel ? "sonnet",
    }:
    {
      environment = ''
        # Environment

        This machine is NixOS. If a package isn't available, run
        `nix-shell -p <package> --run "<command>"` rather than reporting it as missing.

        To delete files or directories, use `trash-put` rather than `rm`, so
        they can be restored with `trash-restore`.

        For weather, run the `weather` CLI (`weather --help`); it defaults to
        home.
      '';

      code = ''
        Use YAGNI principles when programming. Don't add comments unless the
        reason for something isn't clear from the code, for example when the
        obvious fix would break something. Explain other decisions in the
        commit message instead.

        Before saying something works, run whatever proves it. A regression
        test should fail without the fix. When debugging, find the cause before
        changing code, and after three fixes that didn't work, stop and rethink
        the approach.
      '';

      subagents = ''
        For jobs that are mostly reading or searching (lots of files, logs or
        docs to answer one question), use a subagent with model ${subagentModel}
        and ask it for a short answer. Do everything else yourself. Brief a
        subagent as if it knows nothing: give it the goal, the context it needs,
        what it shouldn't touch and the shape of the answer you want back. A
        subagent's report isn't proof: check the diff.
      '';

      privacy = ''
        The user's repos on GitHub are mostly public. Never put their personal
        data in code, tests, docs, skills or commit messages: their home or its
        coordinates, addresses from their calendar or trips, or anything else
        taken from their life. For examples, use made-up values or public places
        somewhere they don't go, such as Amsterdam or Groningen, not ones near
        home.
      '';

      calendar = ''
        The user plans their days in Google Calendar: shifts (the ESS Shifts
        calendar), rides, meals, films and school. When a request involves time or
        planning, such as when something is, whether it fits, or how to get
        somewhere, read the relevant days in the calendar before anything else.
        Treat what's there as the plan, but details in an event can be out of date,
        and what the user says wins.
      '';
    };

  render =
    selected:
    assert lib.assertMsg (lib.all (name: lib.elem name order) (lib.attrNames selected))
      "context.nix: every paragraph needs a place in `order`";
    lib.concatMapStringsSep "\n" (name: selected.${name}) (
      lib.filter (name: selected ? ${name}) order
    );
}
