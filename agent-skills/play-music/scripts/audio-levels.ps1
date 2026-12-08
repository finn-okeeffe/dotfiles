# Shows which Windows output devices are producing sound right now.
# Samples the peak meter of every active output device for a few seconds.
# Usage (from WSL): scripts/winps.sh audio-levels.ps1 [-Seconds 2]
param([double]$Seconds = 2)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -TypeDefinition @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceEnumeratorPM {
  [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IMMDeviceCollectionPM devices);
  [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevicePM device);
  [PreserveSig] int GetDevice([MarshalAs(UnmanagedType.LPWStr)] string id, out IMMDevicePM device); }
[ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceCollectionPM {
  [PreserveSig] int GetCount(out uint count);
  [PreserveSig] int Item(uint index, out IMMDevicePM device); }
[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDevicePM {
  [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
  [PreserveSig] int OpenPropertyStore(int access, out IntPtr store);
  [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id); }
[ComImport, Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IAudioMeterInformationPM { [PreserveSig] int GetPeakValue(out float peak); }
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] public class MMDeviceEnumeratorPM {}
public static class AudioMeterPM {
  static IMMDeviceEnumeratorPM E = (IMMDeviceEnumeratorPM)new MMDeviceEnumeratorPM();
  public static string DefaultId() { IMMDevicePM d; Marshal.ThrowExceptionForHR(E.GetDefaultAudioEndpoint(0, 1, out d)); string id; d.GetId(out id); return id; }
  public static string[] ActiveIds() {
    IMMDeviceCollectionPM c; Marshal.ThrowExceptionForHR(E.EnumAudioEndpoints(0, 1, out c));
    uint n; c.GetCount(out n); var ids = new List<string>();
    for (uint i = 0; i < n; i++) { IMMDevicePM d; c.Item(i, out d); string id; d.GetId(out id); ids.Add(id); }
    return ids.ToArray(); }
  public static float Peak(string id) {
    IMMDevicePM d; if (E.GetDevice(id, out d) != 0) return -1;
    Guid g = typeof(IAudioMeterInformationPM).GUID; object o;
    if (d.Activate(ref g, 23, IntPtr.Zero, out o) != 0) return -1;
    float p; ((IAudioMeterInformationPM)o).GetPeakValue(out p); return p; } }
"@
$names = @{}
Get-PnpDevice -Class AudioEndpoint -PresentOnly -ErrorAction SilentlyContinue | ForEach-Object {
  $names[($_.InstanceId -replace '^SWD\\MMDEVAPI\\', '').ToLower()] = $_.FriendlyName }
$default = [AudioMeterPM]::DefaultId()
$ids = [AudioMeterPM]::ActiveIds()
$max = @{}; foreach ($id in $ids) { $max[$id] = 0.0 }
$end = (Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $end) {
  foreach ($id in $ids) { $p = [AudioMeterPM]::Peak($id); if ($p -gt $max[$id]) { $max[$id] = $p } }
  Start-Sleep -Milliseconds 100 }
$ids | ForEach-Object { [pscustomobject]@{
    Default = $(if ($_ -eq $default) { 'DEFAULT' } else { '' })
    Sound   = $(if ($max[$_] -gt 0.001) { 'YES' } else { 'no' })
    Peak    = [math]::Round($max[$_], 4)
    Device  = $names[$_.ToLower()]
    Id      = $_ } } | Format-Table -AutoSize | Out-String -Width 220
