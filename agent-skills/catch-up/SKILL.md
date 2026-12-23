---
name: catch-up
description: Trigger this if the user says 'catch up' or 'catch me up'. Gets the user back into an old thread. Checks whether the work is still needed against live GitHub, Asana, shared files, messages and data releases, then either drops it and cleans up, or brings it up to date and summarizes where it stands.
---

# Catch Up

Get the user back into flow on an old thread with minimal cognitive load, or
clear it out if the work is no longer needed.

Pick the mode from what the thread produced:

- **PR thread:** the thread has a branch, PR or issue on GitHub.
- **Other work:** the thread produced an analysis, document, deck, dashboard,
  IDI script or NeSI job with no PR.

A thread with both runs both sets of checks and gives one summary.

## What "catch up" authorizes

- **On GitHub:** closing this thread's own PRs/issues, posting the teammate
  handoff comment, rebasing with `--force-with-lease`. Never merge or close a
  teammate's PR. Use `leaving-pr-comments` for every GitHub comment.
- **Everywhere:** cleaning up task-started resources and settling the thread
  on Drop.
- **Not authorized:** changing Asana (completing, reassigning, commenting),
  sending or replying to messages, changing anything in SharePoint, or
  submitting, cancelling or changing a NeSI job. Report what you found and let
  the user act.

## 1. Check if the work is still needed

Check only the sources this thread touches. If a source cannot be reached
(connector not signed in, no SSH session to NeSI), say which check was skipped;
do not guess its answer.

### PR thread

Fetch latest `origin` and verify against live GitHub and the current default
branch:

- Was our PR already merged or closed?
- Does the problem still exist on the default branch (not fixed, removed, or
  obsoleted by newer architecture)?
- Is a core teammate already further along (merged fix or further-along open
  PR)?
- Is it still significant enough to deserve the user's attention?

### Other work

- **Asana:** is the task this thread serves completed, reassigned, re-scoped
  or re-dated? Are there comments since the thread last ran?
- **The deliverable:** was the shared copy (SharePoint, Teams, a shared drive)
  edited since this thread last touched it, and by whom? Read only.
- **Messages:** did the client or a colleague reply, change the brief, or
  already receive the deliverable (Outlook, Teams, Slack)?
- **Data drift:** did the inputs move? A newer IDI refresh than the code
  targets (`write-idi-code`'s `references/refresh_notes.md`), a new release of
  a published source the analysis uses, input files modified since the last
  run, or a changed suppression or confidentiality rule.
- **Running resources:** NeSI jobs this thread submitted (by recorded job ID),
  and local processes it started.

### Decide

Choose **DROP** only when the evidence is clear: the work was delivered,
superseded, or cancelled. Choose **CONTINUE** when the work is still needed or
when dropping is a borderline call.

## 2A. DROP — close, notify, clean up, settle

1. **Close (PR thread only):** Close this thread's open PR(s) and obsolete
   issues we opened, with a one-line reason. If closing in favor of a
   teammate's *open* PR, leave the shared bug/feature issue open for their PR
   to close.
2. **Notify (PR thread only):** If closed in favor of a teammate's open PR,
   comment on their PR saying ours (link it) was closed in favor of theirs and
   asking them to let the user know directly if theirs won't merge.
3. **Clean up:** Stop task-started processes and resources (dev servers,
   watchers, tunnels, preview processes, temp databases/branches) strictly by
   recorded handle (task ID, PID after checking its command line, DB/branch
   name) — never by port, process name, or pattern. Delete only this thread's
   own scratch files. Leave shared data, unhandled items, user-owned dirty
   worktree files, anything in SharePoint, and output files the user may still
   want untouched, and note them. A NeSI job that is still queued or running:
   report its job ID and ask before cancelling. In T3 Code, call
   `unwatch_pull_request` if watching.
4. **Settle:** If every close and comment succeeded, call `t3_thread_organize`
   with `settle` as your last tool call when in T3 Code, then post a brief
   receipt. On any failure, report the blocker and leave the thread unsettled.

In the receipt for other work, name anything the user may want to do
themselves (complete the Asana task, tell the client).

## 2B. CONTINUE — bring up to date and ELI5

1. **Bring up to date (PR thread):**
   - Check base-branch changes since divergence for conceptual conflicts
     (changed APIs, invariants, or deleted/moved paths) — a clean rebase does
     not prove the implementation still fits.
   - If the goal still holds but the implementation no longer fits, stop before
     pushing and note the smallest credible rewrite in the ELI5.
   - Otherwise rebase onto the freshly fetched base (use a disposable worktree
     if the active one has uncommitted user edits), verify intent with
     `git range-diff`, run focused checks for the touched area, and push with
     `--force-with-lease` against the pre-rebase head SHA.
   - With no PR yet, rebase a clean local branch onto latest base and leave
     dirty edits untouched.
2. **Bring up to date (other work):**
   - A clean re-run does not prove the numbers still fit. If the data, the
     brief or the shared copy moved, say what moved and what it changes.
   - Re-run only when it is cheap and local, and nothing built on the old
     numbers has been sent. Otherwise leave the outputs as they are and put the
     smallest credible update in the ELI5.
   - If a colleague edited the shared copy, do not overwrite or merge it.
     Report the difference from this thread's version.
3. **ELI5:** Leave the thread unsettled and summarize in plain English so the
   user can scan it in 15 seconds (no commit logs, diff play-by-play or file
   inventories):
   - **What this is:** one sentence on the problem and why it still matters.
   - **Where it's at:** PR/issue link or file path and Asana task, what's
     built, what has been sent, what moved since (rebase, data, brief), and
     live CI/review state.
   - **What's left:** 1–3 bullets on actual blockers or remaining work.
   - **Next step:** one concrete action or single decision, recommendation
     first.
