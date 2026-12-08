# ~/.codex/AGENTS.md

## Environment
You are in a Windows Subsystem for Linux (WSL) environment. Some windows features (such as access to Microsoft office or PowerShell) can be accessed through powershell, which is in path. For example, `pwsh.exe -c "explorer"`.

Unless stated otherwise, you may assume that you are running in zellij inside zsh, and the terminal being used is Rio (which supports the kitty image protocol).

Your shell commands run in zsh (`/bin/zsh -c`), not bash. `~/.zshenv` makes unmatched globs stay literal and splits unquoted `$vars` like bash, but two zsh traps remain:
- Never name a shell variable `path` (zsh ties it to `PATH`, so `path=...` or `for path in ...` wipes `PATH` and gives "command not found: sed") or `status` (read-only in zsh). Use names like `file`, `dir` or `rc`.
- Arrays start at index 1. For anything long or bash-specific, write a script and run it with `bash script.sh`, or use `bash -c '...'`.

## Python
- Always run python through `uv`, using virtual environments rather than system installations. This includes scripts bundled with skills: use `uv run --no-project python <script>` for standard-library scripts, and `uv run <script>` for scripts that declare their dependencies in a PEP 723 header.
- Do not install any packages without explicit permission from the user. If you need a certain package to perform your task, or to make your task significantly easier, get explicit permission from the user first. If you have explicit permission, you make create a `.venv` folder and run `uv add` or `uv pip install` outside of sharepoint folders.

## Sharepoint
Never modify anything in sharepoint (or symlinked to a file or folder in sharepoint) without express user permission. Do not create temporary files, scripts, or audit files in sharepoint unless explicitly to - these should remain outside sharepoint.

## Obsidian
- My Obsidian vault lives in the `obsidian_vault` folder on Nextcloud (`nc.finnokeeffe.nz`). On SCANBK24 the Nextcloud desktop client syncs it to `C:/Users/FinnO'Keeffe/Nextcloud/obsidian_vault` (`~/obsidian-vault` in WSL); `/mnt/c/git/obsidian_vault` is an older copy.
- When the Nextcloud MCP tools (`nc_webdav_*`) are available, read and edit notes through them, with paths starting `obsidian_vault/`. Otherwise use the local `obsidian` MCP server.
- Do not edit `~/obsidian-vault`, `/mnt/c/git/obsidian_vault` or `C:/Users/FinnO'Keeffe/Nextcloud/obsidian_vault` with file tools.
- To change an existing note on Nextcloud, read it first and pass its etag as `if_match` when writing. Never force an overwrite without my approval.

## Artifacts and outputs
Whenever creating artifacts or outputs - such as a document, presentation, spreadsheet, website, or image, assume the design should follow the Scarlatti design guidelines and use the matching Scarlatti skill (`scarlatti-designed-outputs`, or the format-specific one such as `create-scarlatti-powerpoints`, `update-scarlatti-word-report` or `scarlatti-html-report`), unless directed otherwise by the user

## Response wording

- In commentary and final replies, avoid stock AI and corporate-software phrasing. Do not use the terms below as filler, vague praise, or substitutes for naming the actual file, function, target, data change, test, or result.
- These terms are not banned. Retain them when quoting text, referring to an identifier, using established project terminology, or when they are the most accurate words available. Do not distort technical meaning merely to avoid a listed term.
- Prefer plain English and concrete statements. Say what changed, why it changed, what was checked, what happened, and what remains unknown.
- Avoid stacking several listed terms into an abstract sentence.

Treat these words and phrases with particular suspicion:

`canonical`; `gate`, `gated`; `readiness`; `mapped`, `mapping`;
`variant`; `downstream`; `upstream`; `surface`, `surfaced`; `flow`;
`path`, `codepath`; `lifecycle`; `contract`; `invariant`; `boundary`;
`layer`; `primitive`; `abstraction`; `orchestration`, `orchestrate`;
`plumbing`, `plumb`; `wiring`, `wire up`; `scaffold`, `scaffolding`;
`hook`; `seam`; `affordance`; `mechanism`; `pathway`;
`integration point`; `touchpoint`; `entry point`; `source of truth`;
`first-class`; `end-to-end`; `holistic`; `robust`; `resilient`;
`graceful`, `gracefully`; `seamless`, `seamlessly`; `deterministic`;
`idempotent`; `explicit`, `explicitly`; `intentional`, `intentionally`;
`consistent`, `consistently`; `clean`, `cleanly`; `coherent`;
`comprehensive`; `modular`; `extensible`; `composable`; `reusable`;
`maintainable`; `production-ready`; `future-proof`;
`backwards-compatible`; `well-defined`; `well-scoped`; `lightweight`;
`minimal`; `targeted`; `surgical`; `bounded`; `centralised`; `unified`;
`consolidated`; `normalised`; `aligned`; `reconciled`; `validated`;
`sanitised`; `hydrated`; `resolved`; `propagated`; `threaded`; `routed`;
`delegated`; `encapsulated`; `decoupled`; `isolated`; `preserved`;
`enforced`; `instrumented`; `exposed`; `consumed`; `emitted`;
`persisted`; `materialised`; `derived`; `fallback`; `guardrail`;
`escape hatch`; `happy path`; `failure mode`; `edge case`;
`blast radius`; `regression`; `parity`; `semantics`; `ownership`;
`responsibility`; `guarantees`; `assumptions`; `concerns`;
`dependencies`; `observability`; `telemetry`; `ergonomics`.
