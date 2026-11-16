# Code, inputs and the Python environment on NeSI

Run the local half of each step here: archiving, exporting and checksumming. Every command that writes to NeSI goes in the review request (SKILL.md step 5) and runs only after Finn approves it. That covers `mkdir`, `chmod`, uploads, `tar -x` and `uv sync`.

## Folder layout

Set these at the top of every command block and job script:

```bash
BASE=/nesi/project/<account>/<repo>     # backed up; 100 GiB quota for nesi04305
NB=/nesi/nobackup/<account>/<repo>      # not backed up; 10 TiB; files unused for 90 days are deleted
```

| Where | What |
|---|---|
| `$BASE/code-<sha>/` | one code snapshot per revision, with a `REVISION` file |
| `$BASE/python/` | uv-managed CPython installs |
| `$BASE/jobs/` | job scripts and small helper scripts |
| `$NB/inputs/<name>/` | exported input data plus a checksum manifest |
| `$NB/artifacts/<run_id>/` | outputs |
| `$NB/logs/` | Slurm stdout and stderr |
| `$NB/uv-cache/` | uv download cache (keeps the 20 GiB home quota free) |

Create the folders once and make them group-readable:

```bash
mkdir -p "$BASE"/{jobs,python} "$NB"/{inputs,artifacts,logs,uv-cache}
chmod 2770 "$BASE" "$NB"
```

Check space with `nn_storage_quota`. (`nn_my_quota` does not exist.)

## Sending code

NeSI can't pull from GitHub or Watson, so send a snapshot of a commit.

To include uncommitted changes without touching the working tree, archive the commit that `git stash create` makes:

- It prints nothing when the tree is clean, so the commands below fall back to `HEAD`.
- It leaves out untracked files. If the job needs untracked files (`git ls-files --others --exclude-standard`), ask Finn whether to commit them. Don't stage them yourself.

Run this locally from the repository root, with `BASE` set as above:

```bash
REV=$(git stash create); DIRTY=yes; [ -z "$REV" ] && { REV=HEAD; DIRTY=no; }
SHA=$(git rev-parse --short "$REV"); BRANCH=$(git rev-parse --abbrev-ref HEAD)
git archive --format=tar "$REV" <paths needed> \
  | ssh -o BatchMode=yes nesi "mkdir $BASE/code-$SHA && tar -x -C $BASE/code-$SHA && echo '$SHA from $BRANCH, uncommitted changes: $DIRTY' > $BASE/code-$SHA/REVISION"
```

- Say in the pre-run statement which commit and branch the snapshot came from, and whether it includes uncommitted changes.
- Many small files transfer slowly (an 804-file tree took over 10 minutes with `scp -r`). Always send a tarball.

## Sending inputs

- NeSI has no copy of local databases (only old PostgreSQL modules). Export the inputs locally to parquet or similar, with a manifest of SHA-256 sums.
- Do the export on SCANBK24, not on Watson: transfers from Watson are slow.
- Copy the export with `rsync -a --partial` to `$NB/inputs/<name>/`, then run `sha256sum -c` there.
- Client data needs Finn's agreement the first time it goes onto NeSI in a project. Exported CCNZ workforce inputs, and IDI-derived data that agents can already read, are approved.

## Building the environment

Finn's `uv` is at `~/.local/bin/uv`. It isn't on the non-interactive SSH PATH, so call it by full path. `module load uv/0.10.3-GCC-12.3.0` also works.

```bash
cd $BASE/code-<sha> && \
UV_CACHE_DIR=$NB/uv-cache UV_PYTHON_INSTALL_DIR=$BASE/python UV_LINK_MODE=copy \
  ~/.local/bin/uv sync --frozen --project <dir with pyproject.toml>
```

- This runs on the login node and takes about a minute. A venv with PyMC, JAX and nutpie is about 1.8 GB.
- Jobs call `$CODE/<project>/.venv/bin/python` directly, never `uv run`, so nothing is installed or resolved inside a job.
- **Project space:** each new venv adds about 2 GB to the 100 GiB project quota. When less than 20 GiB is free, list the old `code-*` snapshots with their sizes and ask Finn which to delete.
- **Reusing a venv:** a later snapshot can use an earlier snapshot's venv if `uv.lock` is unchanged (`git diff --quiet <old> <new> -- <project>/uv.lock`). Put the new snapshot's packages first on `PYTHONPATH`, because the venv's editable installs point at the old snapshot. Check with a one-line import on the login node before submitting.
- **Missing packages:** only what is in the lock file is installed. For example, the workforce venv has no `dask`. Test imports before submitting.

## Environment variables for jobs

```bash
export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
export PYTHONPATH=$CODE/<package dirs>          # only when reusing another snapshot's venv
# JAX and PyMC programs:
export JAX_PLATFORMS=cpu JAX_ENABLE_X64=1
export PYTENSOR_FLAGS="compiledir=$NB/pytensor-compiledir/${SLURM_JOB_ID}"
```

- Give each job its own PyTensor compile folder, so that jobs running at the same time don't lock each other out.
- Never name that folder `pytensor` or put it next to the script: PyTensor writes an `__init__.py` into it, and it then hides the real package.
