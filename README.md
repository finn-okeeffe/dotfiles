# Codex configuration

`codex/config.toml` holds the Codex configuration. On Linux or WSL,
`~/.codex/config.toml` links to this file, so edits through either location change
the repository copy. Review its machine-specific local paths before using it on
another computer.

Before linking, back up any existing `~/.codex/config.toml` outside this repository
and remove it from that location. Then run these commands from the repository root:

```sh
mkdir -p "$HOME/.codex"
ln -s "$PWD/codex/config.toml" "$HOME/.codex/config.toml"
```

Skip the link command if `~/.codex/config.toml` already points to this repository.

Codex reads user skills from `~/.agents/skills`, which links to `agent-skills`. It
also picks up the claude.ai skills that Claude Code syncs into `agent-skills/synced/`.
To link the skills folder:

```sh
mkdir -p "$HOME/.agents"
ln -s "$PWD/agent-skills" "$HOME/.agents/skills"
```

Codex still reads the older `~/.codex/skills` location, but don't link
`agent-skills` there as well. One link is enough.

# Workflow skills from tstack

Nine skills in `agent-skills` are adapted from
[t3dotgg/tstack](https://github.com/t3dotgg/tstack) (MIT, copied at commit
`b4260d8`; licence in `agent-skills/LICENSE-tstack.txt`). `council` was left out.

| Skill | Say | What it does | Changed from tstack |
| --- | --- | --- | --- |
| `full-stop` | "full stop" | Finishes the work and stops before the last step. | Adds a deliverable mode: a report, deck or analysis is proved and packaged, and never sent, uploaded or published. |
| `full-send` | "full send" | Takes a change to a merged PR unattended. | Asks before a merge that releases to production, deletes data or changes a suppression or privacy rule. |
| `sol-loop` | "sol loop" | Reviews the work with a model from another provider until both agree. | Reviewer is GPT-6.3 Astra (high) for Claude's work and Claude Opus 5.6 (high) for OpenAI models' work. Astra falls back to Claude Fable 5.2 (medium) when OpenAI limits run out. Adds briefs for analysis code the reviewer cannot run and for documents, and rules on what the reviewer may see. |
| `catch-up` | "catch up" | Gets back into an old thread: drops it, or updates it and summarises. | Also checks Asana, shared files, messages, data releases and NeSI jobs, all read-only. |
| `babysit-pr` | "babysit" | Watches a PR through CI and review. | Review bot is Codex. `scripts/pr-wait` reads Codex's review state. |
| `file-pr` | "file a PR" | Files a short PR that leads with the problem. | Base is the default branch, not always `main`. Privacy check covers client data and unsuppressed counts. |
| `modernize` | "modernize" | Rebases an old PR and decides if it should still exist. | Also checks whether the data or its rules moved. |
| `takeover` | "take over" | Finishes someone else's PR, branch or thread and keeps their credit. | Covers a colleague's file in a shared folder. |
| `leaving-pr-comments` | (automatic) | Formats comments an agent posts on GitHub. | Bot commands such as `@codex review` are posted without the attribution note. |

`pr-wait` needs the GitHub CLI signed in. Run it with
`uv run --no-project python agent-skills/babysit-pr/scripts/pr-wait <pr>`.

# Codex pets

The Rikka pet is stored in `codex/pets/rikka`. Its `pet.json` uses a relative
spritesheet path, so the two files can be copied together onto another computer.
After cloning or pulling this repo, run the appropriate commands from its root.
Run them again to copy future pet updates.

Linux or macOS:

```sh
pet_home="${CODEX_HOME:-$HOME/.codex}"
mkdir -p "$pet_home/pets/rikka"
cp codex/pets/rikka/pet.json codex/pets/rikka/spritesheet.webp "$pet_home/pets/rikka/"
```

Windows (PowerShell):

```powershell
$petHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$petDestination = Join-Path $petHome 'pets/rikka'
New-Item -ItemType Directory -Force -Path $petDestination | Out-Null
Copy-Item -Path 'codex/pets/rikka/pet.json', 'codex/pets/rikka/spritesheet.webp' -Destination $petDestination -Force
```

# Shell configuration (WSL)

On the WSL machine the shell start-up files link into this repository. Run these
from the repository root after backing up any existing files:

```sh
ln -s "$PWD/zsh/.zshenv" "$HOME/.zshenv"
ln -s "$PWD/zsh/.zprofile" "$HOME/.zprofile"
ln -s "$PWD/zsh/.zshrc" "$HOME/.zshrc"
ln -s "$PWD/zsh/p10k-gruvbox.zsh" "$HOME/.p10k.zsh"
ln -s "$PWD/bash/wsl.bashrc" "$HOME/.bashrc"
```

`bash/.bashrc` is the bashrc for the other Linux machine (`/home/finn`); `bash/wsl.bashrc` is the WSL one.

`zsh/.zshenv` is read by every zsh, including the `zsh -c` shells that Codex and
Claude Code run commands in. It makes agent commands treat unmatched globs and
unquoted variables the way bash does, and reads `wsl/windows-path.sh`, which
`bash/wsl.bashrc` also reads, to put Windows programs on `PATH`:

- `wsl/bin`, where each command is a link to `wsl/bin/windows-exe`. That script
  finds the Windows program for the link's name (on `PATH`, or in the usual
  Windows folders if `PATH` lacks them) and runs it, so these work in zsh, bash,
  `bash -c` and scripts:

  | Command | Runs | Notes |
  | --- | --- | --- |
  | `winget`, `pwsh`, `wsl` | the `.exe` of the same name | |
  | `cmd` | `cmd.exe` | Starts in `C:\Windows` when the current folder is in WSL, which `cmd.exe` can't use, without the UNC warning. |
  | `explorer` | `explorer.exe` | Linux paths become Windows paths, so `explorer .` works. Always exits 0, as `explorer.exe` returns 1 even when it works. |
  | `excel`, `word`, `powerpoint` | Office | Linux paths become Windows paths, and the program starts in the background so the terminal is free. |
  | `obsidian` | `Obsidian.com` | Obsidian's command line, which needs Obsidian running. |

  For another program, add a link, such as `ln -s windows-exe wsl/bin/wt`, and give it
  a line in the script's `case` if its file isn't `<name>.exe` or it needs path
  conversion or background start. `WINDOWS_EXE_DRY_RUN=1 excel file.xlsx` prints
  what would run.
- The PowerShell 7 and Windows system folders, for `pwsh.exe`, `cmd.exe` and so on.
- The per-user `WindowsApps` folder, for `winget.exe`, `wt.exe` and `wsl.exe`. It is
  found once and cached in `~/.cache/wsl-windowsapps-dir`; delete that file if the
  Windows user folder changes.

## T3 Code service

T3 Code runs as the systemd user service `t3code.service`, which doesn't get the
Windows folders that WSL adds to `PATH`. `systemd/t3code.service.d/windows-path.conf`
adds them, and `wsl/bin` for `winget` and `pwsh`. To install it:

```sh
mkdir -p "$HOME/.config/systemd/user/t3code.service.d"
ln -s "$PWD/systemd/t3code.service.d/windows-path.conf" "$HOME/.config/systemd/user/t3code.service.d/"
systemctl --user daemon-reload
```

It takes effect the next time the service restarts.

# Claude Code configuration

Claude Code uses the same instructions and skills as Codex, plus its own files in
`claude/`. On Linux or WSL, these paths in `~/.claude` link into this repository:

| Link | Target |
| --- | --- |
| `~/.claude/CLAUDE.md` | `agents/AGENTS.md` |
| `~/.claude/skills` | `agent-skills` |
| `~/.claude/settings.json` | `claude/settings.json` |
| `~/.claude/statusline.sh` | `claude/statusline.sh` |

`claude/settings.json` sets the model (Opus at max effort), starts sessions in auto
permission mode, and runs `claude/statusline.sh`. It pre-approves the Watson-Nextcloud
connector's `nc_webdav_list_directory`, `nc_webdav_read_file`, `nc_webdav_find_by_name`
and `nc_webdav_search_files` tools, `git push`, `py-spy dump` and `py-spy record`.
The status line shows the model and effort, current directory, weekly usage limit, and
tokens in the context window. It needs `jq`.

Before linking, back up any existing files at those paths and remove them. Then run
these commands from the repository root:

```sh
mkdir -p "$HOME/.claude"
ln -s "$PWD/agents/AGENTS.md" "$HOME/.claude/CLAUDE.md"
ln -s "$PWD/agent-skills" "$HOME/.claude/skills"
ln -s "$PWD/claude/settings.json" "$HOME/.claude/settings.json"
ln -s "$PWD/claude/statusline.sh" "$HOME/.claude/statusline.sh"
```

Claude Code keeps user-wide MCP servers in `~/.claude.json`, which also holds login
and session state, so it cannot be linked. `claude/mcp.json` lists the servers
instead. Register them after cloning, and again after editing that file:

```sh
for name in $(jq -r '.mcpServers | keys[]' claude/mcp.json); do claude mcp remove --scope user "$name" 2>/dev/null; claude mcp add-json --scope user "$name" "$(jq -c ".mcpServers[\"$name\"]" claude/mcp.json)"; done
```

That loop doesn't remove servers that were deleted from `claude/mcp.json`. Remove those
by name, for example the old local Obsidian server:

```sh
claude mcp remove --scope user obsidian
```

## Obsidian vault

The vault lives in the `obsidian_vault` folder on Nextcloud. On the Windows laptop,
Obsidian opens the Nextcloud desktop client's copy (`~/obsidian-vault` links to it). Claude reaches it through the
claude.ai Watson-Nextcloud connector, so it works in cloud sessions while the laptop is
off; sign in with `/mcp`. Codex still uses the local `obsidian` server in
`codex/config.toml`. The `obsidian-save-response` skill uploads images with
`scripts/upload-image-to-nextcloud.sh`, which needs the `NEXTCLOUD_*` variables from
`.env.example` exported in `~/.env`.

# Yazi clipboard copying in WSL

In Yazi, press `<C-y>` to copy the hovered file to the Windows clipboard. The
`copy-file-contents` command is made available by `zsh/.zshrc` and handles the
following file types:

- recognised plain-text extensions are copied as text;
- JPEG, PNG, GIF, BMP, TIFF, and ICO files are copied as images;
- WebP, AVIF, HEIC, HEIF, and SVG files are converted to PNG before copying, which
  requires ImageMagick's `magick` command; and
- PDFs are copied as Windows file items, ready to paste into File Explorer or an
  application that accepts files.

Other file extensions print an error instead of copying data. This setup requires
WSL access to `powershell.exe` and `clip.exe`, which are available in a standard WSL
installation.

# Contour terminal

`contour/contour.yml` mirrors the Rio setup: Gruvbox Dark Hard, Mononoki, 20px
margins, a maximized frameless window, and zsh launching zellij. Contour is installed
from Flathub, so it reads its configuration from the Flatpak's own directory and needs
read access to this repository to follow the link and load background images.

Before linking, back up any existing Contour configuration outside this repository.
Then run these commands from the repository root:

```sh
mkdir -p "$HOME/.var/app/org.contourterminal.Contour/config/contour"
ln -s "$PWD/contour/contour.yml" "$HOME/.var/app/org.contourterminal.Contour/config/contour/contour.yml"
flatpak override --user --filesystem="$PWD:ro" org.contourterminal.Contour
mkdir -p "$HOME/.terminfo/c"
flatpak run --command=cat org.contourterminal.Contour /app/share/terminfo/c/contour > "$HOME/.terminfo/c/contour"
```

The last two commands install Contour's terminfo entry on the host. Contour sets
`TERM=contour`, and zsh, zellij, and Neovim run outside the sandbox, where that entry
is otherwise missing.

## Rotating background images

The background changes to a random image from `contour/backgrounds/` every 30 minutes
and shortly after login. The colours live in `contour/gruvbox-dark-hard.yml`, not in
`contour.yml`: `contour/rotate-background.sh` copies them to
`colorschemes/gruvbox-dark-hard.yml` in the Flatpak's configuration directory, adds the
chosen image, and touches `contour.yml` so Contour reloads it. Contour shows default
colours until that file exists, so run the script once when setting up. Then enable
the timer:

```sh
contour/rotate-background.sh
systemctl --user link "$PWD/contour/systemd/contour-background.service" "$PWD/contour/systemd/contour-background.timer"
systemctl --user enable --now contour-background.timer
```

Run `contour/rotate-background.sh` to switch image straight away. To change the
interval, edit `OnUnitActiveSec` in `contour/systemd/contour-background.timer` and run
`systemctl --user daemon-reload`.

Add or remove images in `contour/backgrounds/` to change the rotation. Each image is
pre-blended onto `#1d2021` at 2560x1440 so it stays faint behind text; make new ones
from any picture with `rio/backgrounds/gruvbox-bg.py convert`. Use `--tint shadow
--strength 5` to darken instead of lighten (text keeps full contrast), or `--color` to
keep the picture's own muted colours.

## Contour on Windows

`setup.ps1` runs `contour/setup-windows.ps1`, which can also be run on its own. It
installs Contour from the latest GitHub release if it is missing, then links
`%LOCALAPPDATA%\contour\contour.yml` to `contour/contour.yml` and
`%LOCALAPPDATA%\contour\profiles\main.yml` to `contour/windows-profile.yml`. Contour
layers that profile file over `contour.yml`, swapping the shell for
`wsl.exe -d FedoraLinux-42 --exec zsh -ilc zellij`; change the distribution name
there if it differs. Creating the links needs Developer Mode or an elevated
PowerShell. Any existing real files are kept with a `.backup` suffix.

The script also writes the colour scheme with `contour/rotate-background.ps1` and
registers a `Contour background` scheduled task that reruns it at logon and every 30
minutes. Install Mononoki Nerd Font separately. The Windows setup has not been tested
yet; if a new image does not appear when the task runs, press Ctrl+Shift+P and run
ReloadConfig, or restart Contour.

# PowerShell prompt

`powershell/profile.ps1` is a shared profile for Windows PowerShell 5.1 and PowerShell 7.
It starts oh-my-posh with `oh-my-posh/p10k-gruvbox.omp.json`, which lays the prompt out
like the zsh Powerlevel10k setup in `zsh/p10k-gruvbox.zsh`: OS icon, directory and Git
status on the left, then exit status, command time (3 seconds or more), running jobs,
Python environment, user@host (only when elevated or over SSH) and time on the right,
with `╰─❯` on the second line. It also holds the yazi `y`, `ycli` and `yint` functions
and the Chocolatey tab completion. The prompt needs a Nerd Font in the terminal.

`setup.ps1` runs `powershell/setup-windows.ps1`, which can also be run on its own. It
installs oh-my-posh with winget if it is missing, then appends a loader to the
current-user profiles for both shells. The loader sets `$DotfilesDir` to the
repository root that the script ran from and runs `powershell/profile.ps1` as a script
block, because execution policy refuses to dot-source an unsigned script from a
`\\wsl.localhost` path. The same policy blocks running the setup script from there, so
start it with `-ExecutionPolicy Bypass`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File \\wsl.localhost\FedoraLinux-42\home\finnokeeffe\git\dotfiles\powershell\setup-windows.ps1
```

Opening PowerShell starts WSL if it is not already running, since the profile is read
from the WSL file system. When Documents is in OneDrive, the script also pins
`Documents\PowerShell\Modules` so OneDrive keeps the files downloaded; cloud-only module
files fail to load, which shows up as PowerToys' CommandNotFound module reporting that
`Microsoft.WinGet.Client` is not loaded.

# Neovim notebook and plotting support

The Neovim configuration uses `molten.nvim` to run Jupyter code and `image.nvim` to display plot output. `lazy.nvim` installs these plugins, but it does not install their system or Python dependencies.

Before using this setup, provide:

- Neovim 0.9.4 or later and Python 3.10 or later;
- a current `pynvim` tool with `jupyter_client` in the same environment (for example,
  `uv tool install --upgrade --with jupyter-client pynvim`);
- a registered Jupyter kernel, such as one provided by `ipykernel`; and
- ImageMagick, with either `magick` or the older `convert` and `identify` executables.

Neovim automatically discovers the `pynvim-python` executable installed by a current `pynvim` uv tool. The Jupyter kernel may use a separate project environment; it does not need to share Molten's Python-provider environment.

## Keymap help

Press `<Space>?` in Normal mode to open the which-key help pane. It lists the
available keymaps and their descriptions; type part of a key sequence to narrow the
list or press `<Esc>` to close it.

## Environment variables

Neovim inherits exported variables from the shell that starts it. `vim-dotenv`
loads at startup, independently of Dadbod. To import a file into the current
Neovim session, run `:Dotenv .env` from its directory or supply the full filename.
Bare `:Dotenv` displays values rather than importing them.

Read a variable with `:echo $VAR` or `:lua print(vim.env.VAR)`. Newly started child
processes inherit these variables; restart existing terminals or kernels when
they need the updated values.

## PostgreSQL queries

The Neovim configuration uses Dadbod and Dadbod UI to browse PostgreSQL databases,
edit queries, and show query results. Install the PostgreSQL command-line client so
that `psql` is available in WSL; the plugins do not install it themselves.

Put connection URLs in an ignored `.env` file at the root of each project. Dadbod UI
uses variables beginning with `DB_UI_`; the rest of each variable name, lowercased,
becomes the connection name:

```dotenv
DB_UI_DEV=postgresql://user:password@localhost:5432/database
DB_UI_TEST=postgresql://user:password@localhost:5432/database_test
```

Do not commit this file. Prefer a development database or a database user whose
permissions limit unwanted writes.

Open Neovim from the project, then use `<Space>sd` to open the database drawer. From
there, expand a connection to browse its schemas and tables or create a new query.
For an existing `.sql` file, use `<Space>sf` and choose the connection to assign to
that buffer before running it. Query results open in Dadbod's results window.

| Mode | Shortcut | Action |
| --- | --- | --- |
| Normal | `<Space>sd` | Show or hide the database drawer. |
| Normal | `<Space>sf` | Choose a connection for the current SQL file or find it in the drawer. |
| Normal | `<Space>sr` | Run the entire SQL file. |
| Visual | `<Space>sr` | Run the selected SQL. |
| Normal | `<Space>ss` | Save a DBUI query for later use. |
| Normal | `<Space>sp` | Edit bind parameters used by the current query. |

Writing (`:write` or `:w`) a query created by DBUI runs it. After `<Space>sf` assigns
an ordinary SQL file to DBUI, writing that file also runs it. Dadbod sends the SQL as
written, so a query containing `INSERT`, `UPDATE`, `DELETE`, or DDL can change the
selected database.

`postgres_lsp` supplies PostgreSQL syntax checks, formatting, and code actions. It
starts only in projects containing `postgres-language-server.jsonc`. Copy
[`nvim/templates/postgres-language-server.jsonc`](nvim/templates/postgres-language-server.jsonc)
to the project root for checks that do not connect the language server to a database.
Dadbod completion still supplies schema, table, and column suggestions from the
connection assigned to the SQL buffer. Database-aware LSP type checks require adding
a local development connection to that project file; consult the Postgres Language
Server documentation before doing so, and keep credentials out of version control.

## Python language server and debugger

Start Neovim normally with `nvim` from a project directory or one of its children; it
does not need to be run through `uv`. For a uv project, run `uv sync` to create its
`.venv`. Pyright uses that environment's Python interpreter for the project.

To debug Python from Neovim, add `debugpy` to the project:

```sh
uv add --dev debugpy
```

Open the Python file to run, set breakpoints, then start debugging with `<Space>dc`.
Choose either the current file or a Python module when prompted. The debugger runs it
through the project environment and opens the debugger panes when execution begins.

Project-specific launch entries belong in `.nvim/dap.json` at the project root. Copy
[`nvim/templates/dap.json`](nvim/templates/dap.json) as a starting point. Neovim finds
the closest `pyproject.toml` or `.git` directory above the active file, then reads its
`.nvim/dap.json` when debugging starts. Use `${workspaceRoot}` for the launch `cwd`;
the provider replaces it with that project root. The template runs the project's
`.venv/bin/python` directly. debugpy adds its own launcher arguments to this command,
so it must be a Python executable rather than a multi-part `uv run` command.
Python debug sessions open in a new Zellij pane and close when the debugged program
exits. Start Neovim from inside Zellij before launching one.
When execution stops for an exception, Neovim shows its details in a wrapped floating
window instead of virtual text. It closes when you continue, stop, or disconnect.

| Mode | Shortcut | Action |
| --- | --- | --- |
| Normal | `<Space>db` | Toggle a breakpoint on the current line. |
| Normal | `<Space>dc` | Start or continue debugging. |
| Normal | `<Space>dn` | Step over. |
| Normal | `<Space>di` | Step into. |
| Normal | `<Space>do` | Step out. |
| Normal | `<Space>dr` | Open and jump to the debug REPL. |
| Normal | `<Space>de` | Return to the editor window used to start debugging. |
| Visual | `<Space>de` | Execute the characterwise or linewise Python selection in the debug REPL. |
| Normal | `<Space>du` | Show or hide the debugger panes and close the REPL window. |
| Normal | `<Space>dx` | Show or hide the most recent exception window while paused. |
| Normal | `<Space>dt` | Stop debugging. |

> [!NOTE]
> This setup uses a development build of Zellij that supports the Kitty graphics protocol for images, so plot rendering works inside Zellij. Do not assume the same support is available in other Zellij builds.

Initialise Molten with `:MoltenInit` (optionally followed by a kernel name), then use these mappings:

- `\mi`: initialise Molten;
- `\os`: show or enter the current cell's output;
- `\oh`: hide the current cell's output;
- `\rc`: run the current cell;
- `\ra`: run the current cell and all cells above it;
- `\rA`: run all cells;
- `\rl`: run the current line; and
- visual `\r`: run the selected range.

Text output appears as virtual text. Plot images are float-only: use `\os` to show or enter the current cell's output and `\oh` to hide it. Molten keeps the float below its cell when there is room; near the bottom of the window or the end of the document, it moves the float upwards to reserve up to the configured 20-row preview height. If the window is too short for that preview, the float starts at its minimum row and Molten limits it to the available height. Keeping image decorations out of the Quarto buffer and disabling overlap-driven redraws prevents them from interfering with entry into Neovim's Visual modes.
