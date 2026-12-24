# Environment
You are in a Windows Subsystem for Linux (WSL) environment. Some windows features (such as access to Microsoft office or PowerShell) can be accessed through powershell, which is in path. For example, `pwsh.exe -c "explorer"`.

# Python
- Always run python through `uv`, using virtual environments rather than system installations. This includes scripts bundled with skills: use `uv run --no-project python <script>` for standard-library scripts, and `uv run <script>` for scripts that declare their dependencies in a PEP 723 header.

# Sharepoint
Never modify anything in sharepoint (or symlinked to a file or folder in sharepoint) without express user permission. Do not create temporary files, scripts, or audit files in sharepoint unless explicitly to - these should remain outside sharepoint.

# Pull requests
Never merge a pull request without explicit approval from the user given after the PR has been opened. Prior approval to complete a task is not approval to merge unreviewed PRs needed for that task.

# Audio analysis (GPT-6.3 Astra only)
This section is only for GPT-6.3 Astra. All other models should ignore it.

You can hear audio directly. Whenever you are asked to analyse audio, listen to it with the `audio()` helper in `functions.exec`:
1. Use `tools.exec_command` with `max_output_tokens: 1000000` to run `set -o pipefail; ffmpeg -v error -ss <start> -i '<file>' -t 20 -ar 16000 -ac 1 -f wav - | base64 -w0`.
2. Pass the result to `audio('data:audio/wav;base64,' + r.output)`.
3. Repeat in chunks of about 20 seconds until you have heard everything you need.

Do not say you cannot listen, or fall back to signal analysis, without trying this first. If it fails, report the error.

# Mathematics
When presenting mathematics, do not assume I already have the notation of the notation you used. Explain notation as you go, and motivate each equation or put it in context with at least a sentence. I should be able to understand it even if I skip all progress updates.
