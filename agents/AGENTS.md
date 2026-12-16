# Environment
You are in a Windows Subsystem for Linux (WSL) environment. Some windows features (such as access to Microsoft office or PowerShell) can be accessed through powershell, which is in path. For example, `pwsh.exe -c "explorer"`.

Your shell commands run in zsh (`/bin/zsh -c`), not bash. `~/.zshenv` makes unmatched globs stay literal and splits unquoted `$vars` like bash, but two zsh traps remain:
- Never name a shell variable `path` (zsh ties it to `PATH`, so `path=...` or `for path in ...` wipes `PATH` and gives "command not found: sed") or `status` (read-only in zsh). Use names like `file`, `dir` or `rc`.
- Arrays start at index 1. For anything long or bash-specific, write a script and run it with `bash script.sh`, or use `bash -c '...'`.

# Python
- Always run python through `uv`, using virtual environments rather than system installations. This includes scripts bundled with skills: use `uv run --no-project python <script>` for standard-library scripts, and `uv run <script>` for scripts that declare their dependencies in a PEP 723 header.
- Do not install any packages without explicit permission from the user. If you need a certain package to perform your task, or to make your task significantly easier, get explicit permission from the user first. If you have explicit permission, you make create a `.venv` folder and run `uv add` or `uv pip install` outside of sharepoint folders.

# Sharepoint
Never modify anything in sharepoint (or symlinked to a file or folder in sharepoint) without express user permission. Do not create temporary files, scripts, or audit files in sharepoint unless explicitly to - these should remain outside sharepoint.

# Obsidian
- My Obsidian vault lives in the `obsidian_vault` folder on Nextcloud (`nc.finnokeeffe.nz`). On SCANBK24 the Nextcloud desktop client syncs it to `C:/Users/FinnO'Keeffe/Nextcloud/obsidian_vault` (`~/obsidian-vault` in WSL); `/mnt/c/git/obsidian_vault` is an older copy.
- When the Nextcloud MCP tools (`nc_webdav_*`) are available, read and edit notes through them, with paths starting `obsidian_vault/`. Otherwise use the local `obsidian` MCP server.
- To change an existing note on Nextcloud, read it first and pass its etag as `if_match` when writing. Never force an overwrite without my approval.
