---
name: full-stop
description: Trigger this if the user says 'full stop', even as a closing "Full stop." that reads like emphasis. Finishes the task end-to-end and stops before the last step, which is the user's to take. That means a PR that is ready for them to merge, or a report, deck, analysis or dashboard that is ready for them to send.
---

# Full Stop

Complete the task end-to-end, then stop at the gate. The last step is the
user's: merging the PR, or sending, uploading or publishing the deliverable.
Never take that step.

Pick the mode from where the work lands:

- **PR mode:** the work lands as a GitHub pull request.
- **Deliverable mode:** the work lands as a file or result the user sends,
  uploads or presents (a report, deck, spreadsheet, analysis output,
  dashboard, IDI script).

If one task has both, run PR mode for the code and deliverable mode for the
rest.

## PR mode

### Permissions and guardrails

- You may commit, push, rebase, and `--force-with-lease` on this task's branch.
- You may run direct proof and tests without asking first (browser, device,
  app, dev server), overriding ask-first test rules.
- **Never merge**, enable auto-merge, enter a merge queue, push to the default
  branch, or delegate merging. Disable existing auto-merge and remove the PR
  from any merge queue before starting and before each push.

### Steps

1. **Finish the change:** Create a branch if on the default branch. Make the
   smallest change that solves the goal.
2. **Prove it:** Verify every change directly (repro before/after, repo checks,
   or running the app for UI/runtime work). Delete temporary repro tests unless
   they clear the repo's testing bar.
3. **Open the PR:** Rebase onto the latest default branch and open a real PR
   (not a draft) with `file-pr`: a short problem/fix summary, a Verification
   note (`Tests kept: none` is fine), and your model/harness blurb. Attach
   screenshots when they help and you have a way to upload them.
4. **Babysit to ready:** Once the PR is filed, use `babysit-pr`
   (`watch_pull_request` in T3 Code) to monitor CI and review bots. Prove any
   fixes before pushing.
5. **Stop at the gate:** Confirm on live GitHub that the PR is open, up to date
   with the base branch, mergeable, not draft/`WIP:`, auto-merge is off,
   required checks are green, and review bots/human requests are resolved. Stop
   watching and hand off.

### WIP on pushback

If the PR is open and the user pushes back in any way (disagrees, asks for
changes, or questions the diff), mark it WIP immediately before investigating or
editing:

1. Convert to draft (`gh pr ready --undo`) and prefix the title with `WIP:`.
2. Confirm auto-merge is off and not in a merge queue. (If already merged or
   closed, stop and report immediately.)
3. Keep draft + `WIP:` while iterating or if handing back unresolved. Once
   resolved and pushed, remove `WIP:` and mark ready (`gh pr ready`) so CI and
   bots run before stopping at the gate.

### Handoff

Report: PR link, head SHA, readiness state (ready / waiting on human approval /
blocked), proof, review outcome, risks, and explicit confirmation that the PR
is open, unmerged, and whether it is draft/WIP. Lead with a warning if merging
deploys to a live site, releases to production, or changes a suppression or
privacy rule.

## Deliverable mode

### Permissions and guardrails

- You may create and edit files in the task's working folder, run the
  analysis, render documents, and commit on this task's branch when the folder
  is a git repository.
- You may run direct proof without asking first (re-running the analysis,
  opening the rendered file, querying an open Power BI model).
- **Never** take the last step or anything like it:
  - send, schedule or reply to an email, Teams message or Slack message (write
    a draft only if the user asked for one)
  - create, change or delete anything in SharePoint; save the deliverable
    outside SharePoint and name the folder it is meant for
  - complete, reassign or comment on an Asana task
  - publish or deploy (Power BI service, a website, a shared dashboard)
  - submit anything to Stats NZ output checking
  - submit, cancel or change a NeSI job outside `run-python-on-nesi`'s
    review-and-approve step

### Steps

1. **Finish the work:** Make the smallest deliverable that meets the brief. Do
   not add analyses, breakdowns or sections nobody asked for.
2. **Prove the numbers:**
   - Re-run the analysis from its inputs in a clean session, so no stale
     object or cached file feeds the result.
   - Reconcile headline totals against something independent (a published
     figure, the previous version, a control total) and explain every
     difference.
   - Trace every number, chart and table in the deliverable to the output that
     produced it. When a number changes, update every place it appears.
   - Code that cannot run here (IDI code for the Data Lab): check it
     statically against the `write-idi-code` rules and say it has not run.
3. **Package it:**
   - Produce the real file format, open the rendered result, and look at every
     page or slide. A document that only exists as Markdown or as code is not
     packaged.
   - Scarlatti deliverables follow `scarlatti-designed-outputs`.
   - Run `copyedit-suite` on prose the user will send and apply the findings
     that are real.
4. **Review when the stakes call for it:** Run `sol-loop` when numbers go to a
   client, or code goes to the Data Lab or output checking, unless the user
   said not to. Follow its rules on what the reviewer may see.
5. **Stop at the gate:** Confirm the deliverable opens, the proof in step 2
   holds for the final file, and nothing was sent, uploaded or published. Hand
   off.

### Handoff

Report:

- the file path(s), and the folder or recipient they are meant for
- readiness state (ready to send / waiting on someone / blocked)
- proof: what was re-run, and what was reconciled against what
- what is unverified, and any risks
- review outcome, if a review ran
- the single action left for the user (send, upload, publish, submit)
- explicit confirmation that nothing was sent, uploaded, published or
  submitted, and that no Asana task changed

## Blockers

If blocked (cannot prove the work, ambiguous goal, obsolete PR or task, or an
out-of-scope action), stop watching any PR and ask the user with the question
tool (recommendation first).
