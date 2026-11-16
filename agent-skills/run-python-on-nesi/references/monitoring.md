# Watching jobs and copying results back

## Status commands

Every remote command here runs as `ssh -o BatchMode=yes -o ConnectTimeout=15 nesi '<command>'`.

| Need | Command |
|---|---|
| My queued and running jobs | `squeue --me` |
| One job's state | `squeue -h -j <id> -o '%T %M %L %R'` (state, elapsed, time left, reason or node) |
| Finished job summary | `sacct -j <id> -X -P --format=JobID,JobName,State,ExitCode,Elapsed,Timelimit,AllocCPUS,ReqMem` |
| Peak memory (needs the step lines, so no `-X`) | `sacct -j <id> -P --format=JobID,State,Elapsed,MaxRSS` |
| Efficiency report | `seff <id>` (array task: `seff <id>_<task>`) |
| Why it is still pending | `squeue -h -j <id> -o %R`, then `nn_job_priorities` or `sshare -A <account> -u $USER` |
| Log so far | `tail -n 40 $NB/logs/<name>.<id>.out; tail -n 40 $NB/logs/<name>.<id>.err` |
| Shorten the time limit (needs review) | `scontrol update jobid=<id> TimeLimit=<HH:MM:SS>` (it can't be lengthened) |
| Cancel (needs review) | `scancel <id>` or `scancel <id>_<task>`. Never `scancel --me` unless Finn asks for it. |

- sacct and squeue show AllocCPUS as twice the requested cores.
- `seff` reports CPU efficiency against that doubled count.

## Waiting

Wait only while Finn is supervising the session, as set out in SKILL.md step 7:

- Run the wait as a background command with a deadline.
- Poll every 60 seconds for jobs under 30 minutes and every 300 seconds for longer ones, never faster than once a minute.
- Never use cron, scrontab or scheduled wakeups.

```bash
# until the job leaves the queue
END=$(( $(date +%s) + <limit seconds> + 900 ))
until ! ssh -o BatchMode=yes -o ConnectTimeout=15 nesi 'squeue -h -j <id>' | grep -q . || [ "$(date +%s)" -ge "$END" ]; do sleep 300; done

# until it starts, or the log shows an error
until ssh -o BatchMode=yes -o ConnectTimeout=15 nesi \
  "grep -qE 'Traceback|Error|Killed|CANCELLED' $NB/logs/<name>.<id>.err 2>/dev/null || ! squeue -h -j <id> -o %T | grep -q PENDING" \
  || [ "$(date +%s)" -ge "$END" ]; do sleep 60; done
```

An ssh failure also ends these loops, as does reaching the deadline. Check which one happened before reporting.

## Failure states

| State | Usual cause | What to do |
|---|---|---|
| `OUT_OF_MEMORY` | MaxRSS reached `--mem`, often in a late summary stage | Rerun with about 1.5 × the peak. Rerun only the failed tasks (`--array=<ids>`). |
| `TIMEOUT` | The time limit was too short | Check whether partial output was saved after `TERM`. Rerun with a longer limit, or split the work. |
| `FAILED` | Python raised an exception, or `bash -e` stopped on an error | Read the `.err` log. Fix the code locally, send a new snapshot, and retest with a debug job. |
| `CANCELLED` | Cancelled by Finn, an agent, or the system | Ask before resubmitting. |
| `NODE_FAIL` | Hardware failure | Resubmit unchanged. Tell Finn. |

- Every rerun is a new job, so it needs a new review request, even when it is unchanged.
- Show what failed: the last log lines and the sacct state.
- Show what changes, as a diff of the job script or the new `sbatch` options.
- Give the cost of the rerun and the run's total so far.

## Copying results back

The link between NeSI and SCANBK24 manages about 2 MB/s:

| Size | Download time |
|---|---|
| 1 GB | about 8–10 minutes |
| 4.4 GB | 30–50 minutes |
| 10 GB | over an hour, so reduce it on NeSI first |

- **Small files:** `scp -q nesi:<path> <local dir>/`.
- **Large files or folders:** `rsync -a --partial nesi:<src>/ <dest>/`. Run one rsync per output folder in parallel, in the background, with the retry watcher from [connection.md](connection.md).
- **Checking the copy:** run `rsync -anc --itemize-changes nesi:<src>/ <dest>/`. No output means the copy is identical. For zarr stores, also check that the chunk counts match `.zmetadata`.
- **Avoid `ssh ... tar -c | tar -x` for multi-GB data.** A dropped connection loses the whole stream; rsync can resume.
- **Where to save:** use a gitignored folder in the checkout, such as `temp/` or `models/artifacts/`. Never use local `/tmp` or the scratchpad, which are a 7.9 GB RAM-backed tmpfs.
- **Reducing output before download:** a NeSI job that thins or compresses output needs its own review request.
- **What to keep:** keep what Finn needs in the project folder or locally. Nobackup files unused for 90 days are deleted (warning at 76 days; `nn_doomed_list` shows candidates). Moving or deleting files on NeSI needs review.
