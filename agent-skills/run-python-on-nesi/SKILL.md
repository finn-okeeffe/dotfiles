---
name: run-python-on-nesi
description: Runs Python programs as Slurm batch jobs on NeSI's Mahuika HPC (`ssh nesi` from Finn's WSL machine), following NeSI's rules for AI agents. Before every job, it posts a review request with the full job script, the exact NeSI commands, the expected duration, RSU and dollar cost, output and log paths, and storage use, then waits for Finn's go-ahead. Watches the job while Finn is supervising, copies results back, and summarises actual time, cost and resource use afterwards. Use when asked to run, fit, benchmark or speed up Python work on NeSI, Mahuika or "the HPC", or to check on, cost or summarise a NeSI job.
---

# Run Python on NeSI

NeSI's Mahuika cluster runs Slurm. Agents reach it through `ssh nesi`, which only works while Finn has an SSH connection open (NeSI logins need browser 2FA, which an agent can't do). Every remote command in this skill means:

```bash
ssh -o BatchMode=yes -o ConnectTimeout=15 nesi '<command>'
```

- Set `BASE=/nesi/project/<account>/<repo>` and `NB=/nesi/nobackup/<account>/<repo>` in your local shell. Wrap remote commands that use them in double quotes, so they expand locally. Inside single quotes they are unset on NeSI.
- `scripts/` paths are relative to this skill's folder. The cost script uses only the Python standard library.
- Terms used throughout:
  - a **job** is one `sbatch` submission, including follow-up jobs (summaries, thinning) and reruns;
  - a **task** is one element of a job array;
  - a **run** is everything submitted for one request from Finn.

## NeSI's rules for AI agents

These have been in force since 1 November 2026. NeSI contacts users whose agents break them.

1. **Supervision.** Finn supervises every session. Use NeSI only while he is working with you in this session, even though the SSH connection stays open for hours after he closes his terminal. Never set up anything that checks NeSI after the session ends:
   - `cron` or `scrontab`;
   - scheduled tasks or wakeups;
   - loops left running.
2. **No independent access.** Never log in on your own, and never handle passwords, keys or tokens. Never open tunnels: reverse SSH, ngrok, VS Code tunnels or remote-control features.
3. **Review before change.** Finn reviews every command that changes anything on NeSI before it runs. See "What needs Finn's review" below.
4. **Scope and load:**
   - Use `squeue --me` and `sacct -j <your job IDs>`. Never use `sacct --allusers`, `watch`, or `find`/`du`/`grep` over shared parent folders.
   - Poll at most once a minute, and prefer `--dependency` to polling.
   - Submit one job or one array at a time, never a `for` loop of `sbatch`.
   - Keep heavy work off the login node. Building a uv environment (about a minute) is fine. Anything heavier goes in a job.
5. **Project.** Ask which project to charge unless it is clear. Use `nesi04305` for CCNZ workforce and skills-forecasting work.
6. **One session.** Run one agent session on NeSI at a time. If another thread is using NeSI, check with Finn first.
7. **Secrets.** Never print or copy secrets, such as `~/.ssh` files, `.env` files or tokens.
8. **REANNZ rules file.** Once per session, run `ls /opt/nesi/share/mahuika-agents/` on NeSI, then read and follow the `AGENTS.md` rules file there. Where it is stricter than this skill, follow it and tell Finn.

### What needs Finn's review

| Needs review (put it in a review request) | Runs without review |
|---|---|
| `sbatch`, `scancel`, `scontrol update` | `hostname`, `squeue --me`, `sacct -j <ids>`, `seff <id>` |
| Uploads (`scp`/`rsync`/`tar` to NeSI), `mkdir`, `mv`, `cp`, `rm`, `chmod`, writing files | `nn_storage_quota`, `ls`, `cat`, `tail`, `du`, `sha256sum -c` on your run's own paths |
| `uv sync`, `pip install`, any software install | Downloads from NeSI to SCANBK24 |
| Running Python or anything else heavier than a check on the login node | Reading `/opt/nesi/share/mahuika-agents/` |

An approval covers exactly the commands shown in the review request. Anything else needs a new review request, for example:

- a fix after a failure;
- more memory;
- a rerun;
- a follow-up job;
- deleting files.

## Workflow

Copy this checklist into your notes and tick it off:

```
- [ ] 1. Connection, quota, queue and REANNZ AGENTS.md checked (read-only)
- [ ] 2. Program read; resources chosen, with a basis for the run time
- [ ] 3. Job script, commands file and code snapshot prepared locally
- [ ] 4. Cost estimated
- [ ] 5. Review request posted; turn ended to wait for Finn
- [ ] 6. Approved commands run exactly as shown; job ID and log paths reported
- [ ] 7. Watched while Finn is supervising
- [ ] 8. Results checked and copied back
- [ ] 9. Post-run summary given
```

### 1. Check the connection, quota and queue

```bash
ssh -o BatchMode=yes -o ConnectTimeout=15 nesi 'hostname; nn_storage_quota; squeue --me; ls /opt/nesi/share/mahuika-agents/'
```

- If this fails, stop and ask Finn to run `ssh nesi` in a terminal and leave it open. Signs of failure: "Permission denied (gssapi-keyex,...keyboard-interactive)", "Connection closed", or a timeout.
- Don't retry in a loop.
- [references/connection.md](references/connection.md) covers the SSH setup, the 2FA prompts and how to resume after a dropped connection.

Local zsh prints a zoxide warning on every command. Ignore it, or filter it out with `grep -v -E "zoxide|zshrc|doctor|issue persists|filing an|^$"`.

### 2. Read the program, then choose resources

Read the Python program and find:

- its command-line options, and how to pick one scenario or chunk of work for each array task;
- its inputs, and whether they include a local database or client data. NeSI has no database. Ask before putting client data on NeSI for the first time in a project.
- where it writes outputs, and whether parallel tasks would overwrite each other's files;
- which folder holds its `pyproject.toml` and `uv.lock`;
- whether it saves partial results when it receives SIGTERM.

Name the run `<yyyymmdd>-<short-name>`, and use that as `RUN_ID` and as the output folder name.

- **Partition:** use `genoa` for CPU work. The `debug` QoS allows 15 minutes at most; NeSI cut it because agents misused it.
- **Cores:** `--cpus-per-task` counts physical cores. sacct and squeue show twice as many. Give each process only as many threads as help it. NUTS chains stopped getting faster beyond 4 threads per chain, and the GFCF fit used 33% of 16 cores.
- **Memory:** request about 1.3 × the expected peak. It is charged on the request. Peaks often come in post-processing rather than in the main computation.
- **Time limit:** about 1.5–2 × the expected run time. If the program saves partial results on SIGTERM, add `--signal B:TERM@600` and start Python with `exec`.
- **Expected run time:** base it on, in this order:
  1. sacct for an earlier similar run (`sacct -j <id> -X -P --format=JobID,Elapsed,MaxRSS,TotalCPU`);
  2. a local timing on the same number of cores. Genoa cores are about as fast as a recent laptop's, so expect 1–1.5 × the local time.
  3. a short benchmark job, with its own review.

  With none of these, say so and give a range.
- **Queue wait:** nesi04305 jobs have usually started within a few minutes. Check `squeue --me` and the partition's queue before promising more.

### 3. Prepare everything locally

Nothing on NeSI changes in this step.

- Write the job script from the templates in [references/job-scripts.md](references/job-scripts.md). Save it in the repository's `scripts/nesi/` folder, alongside any commands file for an array.
- Make the code snapshot tarball and, if needed, the input export, as described in [references/environment.md](references/environment.md).
- Write out the exact NeSI commands that will set up and submit the job: folder creation, uploads, `uv sync`, `sbatch`. These go in the review request word for word.

### 4. Estimate the cost

```bash
uv run --no-project python scripts/nesi_cost.py estimate --cores 16 --mem-gb 64 --hours 4 --limit-hours 8 [--tasks 7]
```

The script prints core-hours, RSUs, and dollars for the expected run time and for every task hitting its time limit. It uses the method worked out in the 10 November 2026 GFCF thread:

- RSUs at NeSI's allocation rates, for cores and memory;
- dollars as physical core-hours × $0.09, NeSI's commercial price, CPU only, excluding GST. Always use the commercial price.

Use the upper end of the expected time when it is a range. [references/costs.md](references/costs.md) explains the rates.

### 5. Post the review request, then wait

Post this message, filled in, and end your turn. Don't run any command from it until Finn replies with a go-ahead.

- Show short files in full in the chat: the job script always, and a commands file or helper script under about 60 lines.
- Link larger files on SCANBK24 by absolute path instead, with one line on what they contain or what changed. Examples: the Python program, an input manifest, a long diff.
- Don't leave out a row. Write "unknown" with a reason instead.

~~~markdown
**NeSI job for review: <short name>** (job <n> of this run)

<One or two sentences: what the job does and why.>

| | |
|---|---|
| Program | `<command>`: [<script.py>](</absolute/local/path>) at <commit> on <branch>, uncommitted changes <yes/no> |
| Inputs | <NeSI path> (<size>, exported <date>; manifest [<file>](</absolute/local/path>)) |
| Account / partition / QoS | nesi04305 / genoa / normal |
| Per task | <N> physical cores, <M> GB, time limit <HH:MM:SS> |
| Array / dependency | <1-7 or none> / <afterok:<id> or none> |
| Expected duration | queue <wait>; run <T> per task (<basis>); finished about <local time> |
| Cost | expected <C> core-hours, <R> RSU, $<D>; at the time limit <R_max> RSU, $<D_max> |
| Outputs | <NeSI results path>, then copied to <local path> |
| stdout / stderr | `<$NB/logs/name.<jobid>.out>` / `<.err>` (arrays: `name.<jobid>_<task>.out`) |
| Storage | <size> to nobackup (<free> free of <quota>), <size> to project (<free> free); download about <size>, ~<minutes> at 2 MB/s |
| Monitoring | <plan from step 7> |

**Job script** ([<name>.sl](</absolute/local/path>), to be copied to `<NeSI path>`):

```bash
<the whole .sl file>
```

**Commands I will run on NeSI**, in order:

```bash
<exact commands: mkdir, uploads, uv sync, sbatch>
```

Reply "go" to run these as shown, or tell me what to change.
~~~

### 6. Run the approved commands

- Run the commands exactly as shown. If one fails, or anything needs to change, stop. Report what happened, and post a new review request for the changed commands.
- Use `sbatch --parsable` so the job ID is easy to capture.
- Then reply with the job ID and the real stdout and stderr paths.
- Check the first log lines once the job is running, so an early traceback or wrong path shows up straight away.

### 7. Watch the job while Finn is supervising

- **Jobs expected to finish within about 2 hours:** wait in a background command, then wait for its notification. Don't use a foreground `sleep`. In T3 Code, call `t3_background_wait` with its task ID. Poll every 60 seconds for jobs under 30 minutes and every 300 seconds otherwise, and stop by the time limit plus 15 minutes:

  ```bash
  END=$(( $(date +%s) + <limit seconds> + 900 ))
  until ! ssh -o BatchMode=yes -o ConnectTimeout=15 nesi 'squeue -h -j <id>' | grep -q . || [ "$(date +%s)" -ge "$END" ]; do sleep 300; done
  ```

  An ssh failure also ends the loop. Check whether the connection or the job ended before reporting.
- **Longer jobs:** confirm the job is running and its log looks healthy, give the expected finish time, and end your turn. Ask Finn to say "check the NeSI job" when he is back.
- If Finn asks for progress, tail the logs and give the elapsed time, progress, estimated finish time, and the cost so far (put the elapsed hours through `estimate`).
- If the connection drops, tell Finn, and continue once he has reconnected.

[references/monitoring.md](references/monitoring.md) has the status commands, failure states and transfer tips.

### 8. Check and copy back the results

1. **Check the outputs.** Read the end of both logs, and check that the expected outputs exist with plausible sizes (`du -sh <outputs>`).
2. **Copy them back** with `rsync -a --partial`, into a gitignored folder in the checkout. Never use local `/tmp` or the scratchpad: they are a 7.9 GB RAM-backed tmpfs.
3. **Check the copy** with `rsync -anc --itemize-changes`. No output means it is identical.
4. **Large downloads:** the connection runs at about 2 MB/s, so 4 GB takes about half an hour. For more than that, offer either a short NeSI job to reduce the output first (with its own review), or a download of only the files Finn needs.

### 9. Summarise the actual run

```bash
ssh -o BatchMode=yes nesi "sacct -j <ids> -P --format=$(uv run --no-project python scripts/nesi_cost.py sacct-format)" | uv run --no-project python scripts/nesi_cost.py actual
```

The script prints:

- one table row per job and per array task;
- totals in core-hours, RSUs and dollars;
- notes on over-requested cores or memory.

If a note says the rates disagree with Slurm's `billing` figure, NeSI's prices may have changed. Check the pages in [references/costs.md](references/costs.md) and tell Finn.

Then post:

```markdown
**NeSI run finished: <short name>**
- **Result:** <COMPLETED / FAILED / TIMEOUT / OUT_OF_MEMORY>, exit <code>; <what it produced, or the error>
- **Duration:** queue <wait>; run <wall time> of <limit> (estimate <T>)
- **Cost:** <C> core-hours, <R> RSU, $<D> excl. GST (estimate $<D_est>; run total so far $<total>)
- **Resources:** <cores> cores at <CPU use>%; peak memory <peak> of <requested> GB
- **Outputs:** <NeSI paths and sizes>; copied to <local paths> (<size>, <download time>); stdout <path>, stderr <path>
- **Storage now used:** <nobackup and project use from nn_storage_quota>
- **Next time:** <right-sizing advice, e.g. "8 cores and 48 GB would cost about 40% fewer RSUs">
```

Put the table from `nesi_cost.py actual` under the summary when the run has more than one job.
