---
name: sol-loop
description: Use when the user says "sol loop". Has a model from another provider (GPT-6.3 Astra for Claude's work, Claude Opus 5.6 for GPT's) review the work in a loop until both agents agree. Works on code changes (before or after a PR), on IDI and other analysis code the reviewer cannot run, and on the numbers and claims in a report, deck or dashboard.
---

# sol-loop

Have a second model, normally from a different provider, review the work in a
loop before the user sees it.

Make the smallest possible changes to satisfy the reviewer. Push back on scope
creep. If the work starts to grow meaningfully from review changes, stop
immediately.

## Reviewer

The reviewer comes from another provider than the model that did the work
(normally you):

- The user names a model or effort: use that.
- A Claude model did the work: use GPT-6.3 Astra (`gpt-6.3-astra`) at `high`
  reasoning effort.
- An OpenAI model did the work: always use Claude Opus 5.6 (`claude-opus-5-6`)
  at `high` effort.

**Fallback when OpenAI limits run out:** The user is on a smaller OpenAI plan
and regularly hits its usage limits. If Astra fails because of a usage limit,
use Claude Fable 5.2 (`claude-fable-5-2`) at `medium` effort instead. This is
the only case where a same-provider reviewer is fine without the user asking
for one. If the limit hits partway through the loop, give Fable the original
brief and the findings so far, and do not count the failed round. Tell the user
you fell back.

If the reviewer cannot be reached for any other reason, say so and stop.

Set the effort explicitly; do not rely on the model's default.

In T3 Code, start it with `delegate_task` and `role: "review"`, with the effort
in `target.options` (`reasoningEffort` for Astra, `effort` for Opus and Fable). Outside
T3 Code, use a native subagent or the provider's CLI on that model. One
reviewer at a time; it must not start subagents.

## What the reviewer may see

The brief and the files it names leave this machine for the reviewer's provider.

- Fine to send: code, methods, draft text, and aggregate outputs that are
  already cleared for release.
- Never send: microdata, IDI output that Stats NZ has not checked, raw survey
  or interview responses, or anything that identifies a person or a business.
  Review the code and the method instead, and describe the data's shape in
  words.
- A client-confidential draft: ask the user once whether another provider may
  read it, unless they have already said so for this project.

## Budget

- Up to 3 rounds. Up to 5 for security, auth, permissions, data loss,
  concurrency, confidentiality or suppression rules, IDI output code, numbers
  going to a client, or if the user asks.
- Stop early if a round only has nits, or if your edits are only docs,
  comments, formatting, or deleting redundant tests.

## 1. Scope

Pick the kind of work. It decides the brief in step 2.

- **Code change in a git repository:** check `git status --short` and keep
  unrelated changes out of scope (stop and ask if they overlap). Find the base
  commit (`git merge-base HEAD origin/<base-branch>` after `git fetch origin`,
  or `HEAD` for uncommitted work only). The base branch is the repository's
  default branch, which is not always `main`.
- **Analysis code the reviewer cannot run** (IDI SQL, R or Python for the Data
  Lab, a job that needs NeSI or data the reviewer may not see): the scope is
  the script files and the written definitions they implement.
- **Document, deck or dashboard:** the scope is the draft and the sources its
  numbers and claims must agree with (output tables, code, the brief).

Run the relevant checks before sending for review.

## 2. Review brief

Send the matching brief in round 1. Use absolute paths.

### Code change

```
Review only. Do not edit, commit, push, comment on PRs, or start subagents.
Repo: <abs path>
Base: <sha> (diff with `git diff <base> [-- <paths>]`, plus untracked files in `git status --short`)
Intent: <1-2 sentences>
Out of scope: <scope>
Checks: <results; note missing or pre-failing>

Read surrounding code. Find real bugs, broken callers, or mismatches with intent.
Skip style unless it hides a bug. Favor the smallest change.
Flag unneeded code, guards, or low-value tests (say whether to delete, trim, or fold).
Do not ask for tests on rare edge cases, UI polish, or nits. Only ask for a test if you name the realistic regression and why existing checks miss it.

Severity: blocker (intent is broken), should (real bug callers will hit), nit (everything else).
Reply format:
VERDICT: APPROVE or CHANGES
S1 [blocker|should|nit] <file>:<line> <issue>. Fix: <suggestion>
```

### Analysis code the reviewer cannot run

For IDI code, the table reference is the `write-idi-code` skill's
`references/data_dictionary/`, and the output rules are its
`references/output_rules.md`.

```
Review only. Static review: you have no access to the data and cannot run this code.
Do not edit files or start subagents.
Files: <abs paths>
Definitions: <population, time period, unit of analysis, measures, as agreed with the user>
Table reference: <abs path to the data dictionary, or the schema notes>
Output rules: <abs path, or "none">
Intent: <1-2 sentences>
Out of scope: <scope>

Check the code against the definitions and the table reference. Find:
- joins that duplicate or drop rows (name the key and its grain on each side)
- a population, date window or filter that does not match the definitions
- double counting, and denominators that do not match their numerators
- table or column names that are not in the table reference
- rounding, suppression or confidentiality rules that are missing, applied in the wrong order, or applied to the wrong layer
- steps that give a different answer when rerun (missing ordering, seeds, parameters)
Skip layout and style. Do not ask for extra breakdowns or analyses.

Severity: blocker (a released number would be wrong, or a confidentiality rule is broken), should (wrong for a realistic subset of the data), nit (everything else).
Reply format:
VERDICT: APPROVE or CHANGES
S1 [blocker|should|nit] <file>:<line> <issue>. Fix: <suggestion>
```

### Document, deck or dashboard

```
Review only. Do not edit files, send anything, or start subagents.
Draft: <abs path, plus the rendered file if layout carries meaning>
Sources: <abs paths of the output tables, code and brief the draft must agree with>
Intent: <who reads it and the question it answers>
Out of scope: prose style, formatting and branding
Checks: <what was reconciled against what>

Check every number, chart and claim against the sources. Find:
- a number, label or chart that does not match its source
- wrong units, denominators, base years or time periods
- totals and percentages that do not add up
- a claim or recommendation the evidence does not support
- a caveat the reader needs so they are not misled
Do not suggest new analyses or sections.

Severity: blocker (a number or claim is wrong or unsupported), should (a reader would be misled), nit (everything else).
Reply format:
VERDICT: APPROVE or CHANGES
S1 [blocker|should|nit] <file>:<page, slide, section or line> <issue>. Fix: <suggestion>
```

Style, grammar and wording nits in a document belong to `copyedit-suite`, not
to this loop.

## 3. Handle findings

Verify each finding and its severity yourself. Rare edge cases, other paths,
bare "add a test" asks, and bare "add a caveat" asks are nits no matter how
they are labeled.

- **Agree:** Make the smallest fix (prefer deleting or narrowing over adding
  helpers, caches, options, analyses or caveats) and prove it works. Keep a
  permanent test only if it clears the repo's testing bar. When a number
  changes, update every place it appears.
- **Disagree:** Reply with concrete evidence (`file:line`, test, output, or the
  source table).
- **Nit or out of scope:** Decline in one line and note it as a follow-up.

Re-run checks. For code, re-run `git diff --shortstat <base>`. If the work grew
meaningfully from review changes, stop immediately and check with the user
before doing more.

## 4. Follow-up rounds

Run another round only if a blocker or `should` is still open, or if behavior
code, a number or a claim changed after the last review.

Send a fresh review task (or follow up the saved subagent) with the original
brief, what you fixed or disputed (with evidence), and what changed since the
last round. Ask the reviewer to check only open findings and changed material,
and mark each old ID as `resolved` or `still open: <reason>`.

## 5. Finish

- **Approved:** No open blockers or `should` items on the current version.
- **Stuck or out of rounds:** Summarize both sides in 2-3 lines each and let
  the user decide. Hitting the round limit is not approval.

Do not push, send or upload during the loop. Push after approval only if asked.
When pushing to a PR, add above the model blurb:

`Reviewed with sol-loop: <N> rounds with <model display name>. Verdict: approved.`

Summarize: rounds, model used, size before and after (diff size for code),
what changed, declined findings, and whether you pushed.
