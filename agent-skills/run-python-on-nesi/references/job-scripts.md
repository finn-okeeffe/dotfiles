# Job script templates

Copy one of these, replace each `<...>`, and keep the comment block at the top up to date: it is the record of what the job ran and why it was given those resources. The whole file goes into the review request, so keep it short and readable. Earlier working examples are in `~/Projects/ccnz-workforce-planner/scripts/nesi/`: `gfcf_nuts.sl`, `shortage_array.sl`, `thin_run.sl` and `social_laplace.sl`.

## Single job

```bash
#!/bin/bash -e
#SBATCH --account       <nesi04305>
#SBATCH --job-name      <short-name>
#SBATCH --partition     genoa
#SBATCH --time          <HH:MM:SS>
#SBATCH --mem           <N>G
#SBATCH --cpus-per-task <physical cores>
#SBATCH --signal        B:TERM@600
#SBATCH --output        /nesi/nobackup/<account>/<repo>/logs/%x.%j.out
#SBATCH --error         /nesi/nobackup/<account>/<repo>/logs/%x.%j.err

# What: <program and purpose>, code <sha> (<branch>, uncommitted changes yes/no).
# Resources: <basis, e.g. "previous run 10721374 took 3 h 56 m and peaked at 39 GB">.
BASE=/nesi/project/<account>/<repo>
NB=/nesi/nobackup/<account>/<repo>
CODE=$BASE/code-<sha>
RUN_ID=${RUN_ID:-<yyyymmdd-name>}

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1

echo "$RUN_ID job $SLURM_JOB_ID on $(hostname) at $(date -Is), code $(cat "$CODE/REVISION")"
cd "$CODE"
# exec, so the TERM signal sent 10 minutes before the time limit reaches Python, which can
# then save what it has. Leave out --signal if the program can't use it.
exec "$CODE/<project>/.venv/bin/python" <script.py> <args> --out "$NB/artifacts/$RUN_ID"
```

## Array (one command line per task)

Write the arguments for each task on its own line of a commands file:

- Write each line as shell words, quoting any argument that contains a space, because the script runs the line through `eval`.
- Give each task its own output folder, e.g. `--out $NB/artifacts/<run_id>/task-03`.
- Remove `--signal` unless the program saves partial results when it receives SIGTERM.

Then:

```bash
#!/bin/bash -e
#SBATCH --account       <nesi04305>
#SBATCH --job-name      <short-name>
#SBATCH --partition     genoa
#SBATCH --time          <HH:MM:SS>          # per task
#SBATCH --mem           <N>G                # per task
#SBATCH --cpus-per-task <cores>             # per task
#SBATCH --array         1-<n>%<max at once, optional>
#SBATCH --signal        B:TERM@600
#SBATCH --output        /nesi/nobackup/<account>/<repo>/logs/%x.%A_%a.out
#SBATCH --error         /nesi/nobackup/<account>/<repo>/logs/%x.%A_%a.err

BASE=/nesi/project/<account>/<repo>
NB=/nesi/nobackup/<account>/<repo>
CODE=$BASE/code-<sha>
COMMANDS=${COMMANDS:-$BASE/jobs/<commands>.txt}   # override: sbatch --export=ALL,COMMANDS=<file>

ARGS=$(sed -n "${SLURM_ARRAY_TASK_ID}p" "$COMMANDS")
[ -n "$ARGS" ] || { echo "No line $SLURM_ARRAY_TASK_ID in $COMMANDS" >&2; exit 1; }

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1

echo "task $SLURM_ARRAY_TASK_ID of job $SLURM_ARRAY_JOB_ID on $(hostname) at $(date -Is): $ARGS"
cd "$CODE"
eval "exec \"$CODE/<project>/.venv/bin/python\" <script.py> $ARGS"
```

Options on the `sbatch` command line override the script, for example `sbatch --array=3,5 --mem=32G script.sl` to rerun two tasks with more memory.

## Short check or post-processing job (debug QoS)

Use it to test that a script starts, or for quick follow-up work such as thinning or summarising outputs before download. The debug QoS allows at most 15 minutes.

```bash
#!/bin/bash -e
#SBATCH --account       <nesi04305>
#SBATCH --job-name      <short-name>
#SBATCH --partition     genoa
#SBATCH --qos           debug
#SBATCH --time          00:15:00
#SBATCH --mem           <N>G
#SBATCH --cpus-per-task <cores>
#SBATCH --output        /nesi/nobackup/<account>/<repo>/logs/%x.%j.out
#SBATCH --error         /nesi/nobackup/<account>/<repo>/logs/%x.%j.err
```

## Notes

- **Log names:** `%x` is the job name, `%j` the job ID, `%A` the array job ID and `%a` the task index. Give the real paths, with the job ID filled in, in the pre-run statement once the job is submitted.
- **Cores:** `--cpus-per-task 16` gives 16 physical cores (32 hardware threads). RSUs are charged per physical core.
- **Genoa nodes:** 168 physical cores and 366 GB to 1.47 TB of memory, so one node fits most requests. Array tasks sharing a node may slow each other down through memory bandwidth.
- **Program failures:** let the program fail loudly. With `#!/bin/bash -e`, any failing command ends the job with a non-zero exit code, which sacct shows as FAILED.
- **Outputs written after the main work:** have the program write its main result before any optional summary stage, so a memory or time failure late in the job doesn't lose everything. The 2026-11-04 shortage fits ran out of memory in their summary stage after sampling had been saved.
- **Chaining:** `sbatch --dependency=afterok:<id> next.sl` starts the next job only after the first succeeds. `afterany` starts it whatever the first job's outcome. For arrays, `afterok:<array id>` waits for all tasks.
