# Plays a YouTube video in Finn's YouTube app (a Brave web app window, signed in),
# or closes the windows this script opened earlier.
# Usage (from WSL):
#   scripts/winps.sh youtube.ps1 -Video <video ID or YouTube URL> [-ReplacePrevious] [-StayInFront]
#   scripts/winps.sh youtube.ps1 -Close
#   scripts/winps.sh youtube.ps1 -List
# -ReplacePrevious closes the windows this script opened before, once the new one is open.
# -Close closes only windows this script opened; it never touches Finn's own windows.
# Chromium will not start a video in a covered or minimised window, so the new window is kept
# in front until the default output device has sound (up to 30 s). It is then minimised and
# focus goes back to the window Finn was using, unless -StayInFront is given. Pause other
# music first, or its sound will be taken as the video starting.
# The window handles are kept in %LOCALAPPDATA%\Temp\play-music-skill\youtube-windows.txt.
[CmdletBinding(DefaultParameterSetName = 'Play')]
param(
  [Parameter(Mandatory, ParameterSetName = 'Play')][string]$Video,
  [Parameter(ParameterSetName = 'Play')][switch]$ReplacePrevious,
  [Parameter(ParameterSetName = 'Play')][switch]$StayInFront,
  [Parameter(Mandatory, ParameterSetName = 'Close')][switch]$Close,
  [Parameter(Mandatory, ParameterSetName = 'List')][switch]$List
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class YtWin {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint from, uint to, bool attach);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  // Chromium does not start playback in a hidden or covered window, so bring it to the front.
  public static IntPtr Foreground() { return GetForegroundWindow(); }
  public static void Minimise(IntPtr h) { ShowWindow(h, 6); }
  public static bool Activate(IntPtr h) {
    if (IsIconic(h)) ShowWindow(h, 9);
    uint unused; uint fgThread = GetWindowThreadProcessId(GetForegroundWindow(), out unused);
    uint me = GetCurrentThreadId();
    bool attached = fgThread != 0 && fgThread != me && AttachThreadInput(me, fgThread, true);
    BringWindowToTop(h); SetForegroundWindow(h);
    if (attached) AttachThreadInput(me, fgThread, false);
    return GetForegroundWindow() == h; }
  public static string Title(IntPtr h) { var s = new StringBuilder(512); GetWindowText(h, s, 512); return s.ToString(); }
  public static uint Pid(IntPtr h) { uint p; GetWindowThreadProcessId(h, out p); return p; }
  public static List<IntPtr> Visible() { var o = new List<IntPtr>();
    EnumWindows((h, l) => { if (IsWindowVisible(h) && Title(h).Length > 0) o.Add(h); return true; }, IntPtr.Zero); return o; } }
[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceEnumeratorYt { int NotUsed(); [PreserveSig] int GetDefaultAudioEndpoint(int flow, int role, out IMMDeviceYt device); }
[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceYt { [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object iface); }
[ComImport, Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IAudioMeterInformationYt { [PreserveSig] int GetPeakValue(out float peak); }
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] public class MMDeviceEnumeratorYt {}
public static class DefaultPeakYt {
  public static float Get() {
    var e = (IMMDeviceEnumeratorYt)new MMDeviceEnumeratorYt(); IMMDeviceYt d;
    if (e.GetDefaultAudioEndpoint(0, 1, out d) != 0) return -1;
    Guid g = typeof(IAudioMeterInformationYt).GUID; object o;
    if (d.Activate(ref g, 23, IntPtr.Zero, out o) != 0) return -1;
    float p; ((IAudioMeterInformationYt)o).GetPeakValue(out p); return p; } }
"@
$stateDir = Join-Path $env:LOCALAPPDATA 'Temp\play-music-skill'
$stateFile = Join-Path $stateDir 'youtube-windows.txt'
New-Item -ItemType Directory -Force -Path $stateDir | Out-Null

function Get-BraveWindows {
  $pids = @(Get-Process brave -ErrorAction SilentlyContinue | ForEach-Object { [uint32]$_.Id })
  [YtWin]::Visible() | Where-Object { $pids -contains [YtWin]::Pid($_) } |
    ForEach-Object { [pscustomobject]@{ Handle = [int64]$_; Title = [YtWin]::Title($_) } }
}
function Get-Recorded {
  if (-not (Test-Path $stateFile)) { return @() }
  @(Get-Content $stateFile | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int64]$_ })
}
function Close-Recorded([int64[]]$keep = @()) {
  $pids = @(Get-Process brave -ErrorAction SilentlyContinue | ForEach-Object { [uint32]$_.Id })
  foreach ($h in Get-Recorded) {
    if ($keep -contains $h) { continue }
    $ptr = [IntPtr]$h
    if ([YtWin]::IsWindow($ptr) -and $pids -contains [YtWin]::Pid($ptr) -and [YtWin]::Title($ptr) -like 'YouTube*') {
      [YtWin]::PostMessage($ptr, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
      "Closed window ${h}: $([YtWin]::Title($ptr))"
    }
  }
}

if ($List) {
  $recorded = Get-Recorded
  Get-BraveWindows | ForEach-Object {
    $_ | Add-Member -PassThru NoteProperty OpenedByScript ($recorded -contains $_.Handle) } |
    Format-Table -AutoSize | Out-String -Width 220
  return
}
if ($Close) {
  $out = @(Close-Recorded)
  if ($out.Count -eq 0) { 'No windows opened by this script are still open.' } else { $out }
  Set-Content -Path $stateFile -Value @()
  return
}

$url = if ($Video -match '^https?://') { $Video } else { "https://www.youtube.com/watch?v=$Video" }
$brave = Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\Application\brave.exe'
if (-not (Test-Path $brave)) { throw "Brave not found at $brave" }
$previousForeground = [YtWin]::Foreground()
$before = @(Get-BraveWindows | ForEach-Object { $_.Handle })
Start-Process $brave -ArgumentList '--profile-directory="Profile 1"', '--app-id=agimnkijcaahngcdmfeangaknmldooml', "--app-launch-url-for-shortcuts-menu-item=$url"

$new = $null
$deadline = (Get-Date).AddSeconds(20)
while (-not $new -and (Get-Date) -lt $deadline) {
  Start-Sleep -Milliseconds 500
  $new = Get-BraveWindows | Where-Object { $before -notcontains $_.Handle -and $_.Title -like 'YouTube*' } | Select-Object -First 1
}
if (-not $new) { throw 'No new YouTube app window appeared within 20 seconds.' }
# Wait for the video title to load into the window title ("YouTube - <video> - YouTube").
$deadline = (Get-Date).AddSeconds(15)
while ([YtWin]::Title([IntPtr]$new.Handle) -eq 'YouTube' -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }

if ($ReplacePrevious) {
  Close-Recorded @($new.Handle)
  Set-Content -Path $stateFile -Value $new.Handle
} else {
  Add-Content -Path $stateFile -Value $new.Handle
}
"Opened window $($new.Handle): $([YtWin]::Title([IntPtr]$new.Handle))"

# Keep the window in front until there is sound, showing it again if it gets minimised or covered.
$handle = [IntPtr]$new.Handle
$sound = $false
$deadline = (Get-Date).AddSeconds(30)
while (-not $sound -and (Get-Date) -lt $deadline) {
  if ([YtWin]::Foreground() -ne $handle) { [YtWin]::Activate($handle) | Out-Null }
  Start-Sleep -Milliseconds 500
  $sound = [DefaultPeakYt]::Get() -gt 0.001
}
if (-not $sound) {
  Write-Warning 'No sound on the default output device after 30 seconds; the window was left in front.'
} elseif ($StayInFront) {
  'Playing; window left in front.'
} else {
  [YtWin]::Minimise($handle)
  if ($previousForeground -ne [IntPtr]::Zero -and $previousForeground -ne $handle) { [YtWin]::Activate($previousForeground) | Out-Null }
  'Playing; window minimised and focus returned to the previous window.'
}
