# Lists the apps that are playing media through Windows media controls
# (Supersonic, Brave's YouTube app, other browsers) and can pause, play or skip one.
# Needs Windows PowerShell 5.1 for WinRT. Usage (from WSL):
#   scripts/winps.sh --ps5 media-sessions.ps1
#   scripts/winps.sh --ps5 media-sessions.ps1 -Action Pause -App brave
# -App matches part of the app ID (e.g. "brave", "supersonic", "librewolf").
# Actions apply to every session whose app ID matches; omit -App to act on all.
param(
  [ValidateSet('List', 'Play', 'Pause', 'TogglePlayPause', 'Stop', 'Next', 'Previous')]
  [string]$Action = 'List',
  [string]$App = ''
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
  $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
function Await($operation, [Type]$resultType) {
  $task = $asTask.MakeGenericMethod($resultType).Invoke($null, @($operation))
  $task.Wait(-1) | Out-Null
  $task.Result
}
$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$manager = Await ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]::RequestAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager])
$sessions = @($manager.GetSessions() | Where-Object { $App -eq '' -or $_.SourceAppUserModelId -like "*$App*" })
if ($Action -ne 'List') {
  if ($sessions.Count -eq 0) { Write-Error "No media session matches '$App'." }
  foreach ($s in $sessions) {
    $op = switch ($Action) {
      'Play' { $s.TryPlayAsync() } 'Pause' { $s.TryPauseAsync() }
      'TogglePlayPause' { $s.TryTogglePlayPauseAsync() } 'Stop' { $s.TryStopAsync() }
      'Next' { $s.TrySkipNextAsync() } 'Previous' { $s.TrySkipPreviousAsync() } }
    $ok = Await $op ([bool])
    "$Action $($s.SourceAppUserModelId): $(if ($ok) { 'accepted' } else { 'refused' })"
  }
  Start-Sleep -Milliseconds 700
}
$manager.GetSessions() | ForEach-Object {
  $props = Await ($_.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
  [pscustomobject]@{
    App    = $_.SourceAppUserModelId
    Status = $_.GetPlaybackInfo().PlaybackStatus
    Title  = $props.Title
    Artist = $props.Artist } } | Format-Table -AutoSize | Out-String -Width 220
