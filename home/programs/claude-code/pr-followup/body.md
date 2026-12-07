Check the pull requests the user reviewed for work pushed since that review, and say which ones can be approved now. The user decides; you verify.

@TASK_INPUT@

Run `gh`, the tests and the build the way the repo's CLAUDE.md and your memory for the project say.

## Which pull requests

- If the request names pull requests or an author, take those.
- Otherwise take every open pull request someone else opened on which the user left a review or a comment.

## What changed since the review

For each pull request, find the user's last review and every comment of theirs after it. A later comment can narrow or replace the review's points; the most recent one decides what is still asked.

- Each review records the commit it was made on. New work is what lies between that commit and the head. If they are the same, nothing was pushed.
- Commit dates don't tell you this. A commit made before the review can be pushed after it, and a rebase rewrites the dates. After a force push, the reviewed commit may no longer be in the branch, so compare the code itself.
- The pull request's timeline shows replies, re-requested reviews and force pushes. A re-requested review without new commits gives you nothing to check; say so.

## Checking the new work

When there are new commits, go through the review point by point:

- Check each point against the diff, not against the author's reply. A point is fixed, partly fixed, still open, or answered with a reason the user has to weigh.
- Read the new diff as a review in its own right: a fix can add a bug, break another caller or contradict the docs.
- For code: run the repo's tests and linters on the head, without touching the user's own checkout.
- A new regression test has to fail on the reviewed code and pass on the head. If it passes without the fix, it doesn't test the fix.
- For docs: check the claims that changed against the code and files on the base branch. If the structure changed and the repo has a docs build, run it.
- Note the merge state and the CI checks.

## Report

One short table: each pull request, whether anything was pushed since the review, and its verdict:

- **ready to approve**
- **not yet**, with the points still open
- **nothing new**

Under it, put what you verified and how, for each pull request that is ready, and anything new you found. Also say what you couldn't run, and why.

Approving, commenting and requesting changes are visible to the whole team. Do them only when the user says so for that pull request. When you approve, give one or two sentences of what you verified as the body, then check that the approval went through.

For repeated checks, `/loop` can run this on an interval.
