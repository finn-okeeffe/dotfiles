---
name: babysit-pr
description: Monitor a pull request through review and CI. Use when the user asks to monitor, watch, or babysit a PR.
---

# Babysit PR

## Waiting

Never write your own polling or `sleep` loop. Use one watcher per PR:

- **In T3 Code:** Handle current checks and comments first, then call
  `watch_pull_request` and end your turn. Call `unwatch_pull_request` before
  handing off, blocking, or asking the user a question.
- **Outside T3 Code:** Run the watcher from this skill's directory:
  `uv run --no-project python scripts/pr-wait <pr> [--repo owner/name] [--until ready|green|any-change]`
  (exit 0 = ready/merged, 1 = needs action, 2 = bad input). It prints one line
  per real event, so run it under a monitor tool or in the background when the
  harness has one.

If a wake needs no action, end your turn silently (never post "still waiting").
If watching fails on GitHub rate limits, check
`gh api rate_limit --jq .resources.graphql` and use REST endpoints
(`gh api repos/<owner>/<repo>/pulls/<n>` and `.../commits/<sha>/check-runs`)
when GraphQL is low.

## Codex review

The review bot on these repositories is Codex (`chatgpt-codex-connector`).

- It reviews when a PR opens for review, when a draft is marked ready, and when
  someone comments `@codex review`. It does **not** review again after a push.
- Its summary comment carries the state: the commit it reviewed, whether the
  review completed, and whether findings are still open. Findings arrive as
  inline review threads with a `P1`, `P2` or `P3` badge. A 👍 reaction on the
  PR means it finished with no findings.
- After a push that changes behavior, ask for a fresh review once by posting
  the comment `@codex review` exactly (no attribution callout, because the bot
  reads the comment), then keep watching. After a push that only changes docs,
  comments or formatting, do not ask again: the earlier review stands, and
  `pr-wait --until green` is the right wait.
- `pr-wait --until ready` waits for Codex to complete a review of the current
  head. On a repository without Codex review, use `--until green`.
- Comments from deploy bots (Cloudflare Pages previews) are status reports,
  not review.

## Reviews and CI

- Act only on checks and comments newer than the latest push. Verify every bot
  finding against the code before changing anything, and separate real breaks
  from CI flakes.
- Fix real bugs Codex catches, whatever the badge says. Dismiss false positives
  or low-value asks with a written reason and resolve the thread
  (`leaving-pr-comments`). Resolve a thread you fixed too, with a one-line note
  of the fix.
- Keep the PR small: prove each fix, keep a permanent test only if it clears
  the repo's testing bar, and prefer deleting or narrowing code. If review
  fixes start growing the PR meaningfully, stop immediately and check with the
  user.

## Base branch and merge

- The base is the repository's default branch, which is not always `main`
  (check with `gh repo view --json defaultBranchRef`). Run `git fetch` and
  check it before calling the PR ready or merging (`watch_pull_request` alerts
  on conflicts, not `BEHIND`). Rebase if `BEHIND`, `DIRTY`, or if new base
  commits touch this PR's files.
- If another PR makes this one obsolete, unwatch, report it, and ask before
  closing unless closure was authorized.
- Merge only if explicitly requested; otherwise unwatch and report that the PR
  is ready.
