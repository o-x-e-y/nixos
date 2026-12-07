Check the pull requests the user reviewed for work pushed since that review, and say which ones can be approved now. The user decides; you verify.

@TASK_INPUT@

Run `gh`, the tests and the build the way the repo's CLAUDE.md and your memory for the project say.

## Which pull requests

- If the request names pull requests or an author, take those.
- Otherwise take every open pull request someone else opened on which the user (`gh api user --jq .login`) left a review or a comment.

## What changed since the review

For each pull request, find the user's last review and every comment of theirs after it. A later comment can narrow or replace the review's points; the most recent one decides what is still asked.

- `gh api repos/{owner}/{repo}/pulls/<n>/reviews` gives each review's `commit_id`: the head the user reviewed. New work is `<commit_id>..<head>`. When the head equals `commit_id`, nothing was pushed.
- Don't go by commit dates. A commit made before the review can be pushed after it, and a rebase rewrites them.
- When `commit_id` is no longer an ancestor of the head (a force push), compare the trees: `git diff <commit_id> <head>`.
- Read the timeline (`gh api repos/{owner}/{repo}/issues/<n>/timeline`) for replies, re-requested reviews and force pushes. A re-requested review without new commits gives you nothing to check; say so.

## Checking the new work

When there are new commits, go through the review point by point:

- Check each point against the diff, not against the author's reply. A point is fixed, partly fixed, still open, or answered with a reason the user has to weigh.
- Read the new diff as a review in its own right: a fix can add a bug, break another caller or contradict the docs.
- For code: check the head out in a worktree in the scratchpad (`git worktree add --detach <scratchpad>/pr-<n> <head>`), and run the repo's tests and linters there.
- For a new regression test: restore the fixed files to `commit_id` and run that test. It has to fail there and pass on the head. If it passes without the fix, it doesn't test the fix.
- For docs: check the claims that changed against the code and files on the base branch. If the structure changed and the repo has a docs build, run it.
- Note the merge state and the CI checks.
- Afterwards, `trash-put` the worktree and run `git worktree prune`.

## Report

One short table: each pull request, whether anything was pushed since the review, and its verdict:

- **ready to approve**
- **not yet**, with the points still open
- **nothing new**

Under it, put what you verified and how, for each pull request that is ready, and anything new you found. Also say what you couldn't run, and why.

Approving, commenting and requesting changes are visible to the whole team. Do them only when the user says so for that pull request. When you approve, give one or two sentences of what you verified as the body, then check that `reviewDecision` changed.

If the user asks you to check again later, wait inside one shell command (`sleep 600`), then run the whole check again. For repeated checks, suggest `/loop`.
