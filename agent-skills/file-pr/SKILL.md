---
name: file-pr
description: File a concise pull request. Use when the user asks to file, open, or create a PR.
---

# File PR

Before filing, check whether a PR for this branch already exists. Review the
diff locally against the base branch to make sure its contents match the goal.
The base is the repository's default branch (`gh repo view --json
defaultBranchRef`), which is not always `main`.

Follow the repository's own PR rules first (`AGENTS.md`, `CLAUDE.md`,
contributing docs, a PR template). They win over this skill where they differ.

PR titles usually become commit messages, so follow the repository's title
conventions. Look at recently merged PRs and Git history for examples. Prefer a
concise, human-readable title that explains why the change matters:

BAD

> ❌ perf(server): negotiate permessage-deflate on the websocket

GOOD

> ✅ perf(server): cut websocket frame size by 70%+ with gzipping

Open the description with a simple explanation of the problem based on the
user's original prompt, then briefly explain the solution. Do not lead with an
implementation inventory:

BAD

> ❌ Removed implicit workspace carry-over from every "new thread" entry point (cmd+n / cmd+shift+o, sidebar v1/v2 buttons, command palette). New threads inherit only the project from context; branch, worktree, and env mode always come from the configured defaults. Deleted buildContextualThreadOptions, startNewThreadInProjectFromContext, and the v1 sidebar's seed-context machinery.

GOOD

> ✅ My "new worktree" default was ignored when starting new threads on existing worktrees. Super unintuitive. Now your preferences always apply.

Include a brief Verification section stating how you proved the change (repro
command output, temporary test run before cleanup, scenario run, or
before/after captures). When no permanent test cleared the repo's bar, write
`Tests kept: none` and show the proof instead.

If merging has an effect beyond the code (it deploys to a live site, releases
to production, loads data, or changes a suppression or privacy rule), say so
in one line.

End the description with one attribution line naming the model and harness
that made the changes, for example `Created with <model> in <harness>.` It
replaces any default "Generated with" footer. Include subagent models that
wrote part of the change. Use the human-readable model name reported by the
harness, runtime info, or model catalog rather than a raw slug. Treat models
reported by the harness as public by default; do not omit or replace a known
model name because it is newer than your training cutoff or unfamiliar. Use the
harness name alone only when the harness does not expose a model identity, and
never substitute another model's name.

Before submission, check the title, description, quotes, and attachments for
secrets and private details. For this work that also means client names and
figures that are not public, survey or interview responses, counts that have
not been through suppression, and IDI output that has not been checked.
Screenshots count.

Open a real PR rather than a draft so review bots run. If `gh pr create` fails
because the GraphQL rate limit is used up, open it through REST with
`gh api repos/<owner>/<repo>/pulls -f title=... -f head=... -f base=... -F body=@<file>`. If the user also asked
to babysit it, continue with the `babysit-pr` skill.

Do not post a follow-up PR comment unless it serves the user's request. When a
comment is needed, use the `leaving-pr-comments` skill.
