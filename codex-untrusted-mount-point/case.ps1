# One case: install Codex 0.172.0 with install.ps1 twice, then remove the bin junction and install again, then once more.
# -Enforce turns on RedirectionGuard (ProcessRedirectionTrustPolicy, EnforceRedirectionTrust) for this process first.
param([switch]$Enforce, [string]$Label, [string]$Out, [string]$Installer)
$ErrorActionPreference = 'Continue'
function Log([string]$m) { Add-Content -LiteralPath $Out -Value $m -Encoding utf8; Write-Host $m }
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Log "== CASE $Label | user=$($id.Name) | admin-elevated=$admin | enforce=$([bool]$Enforce) | $([Environment]::OSVersion.VersionString)"
if (-not $admin) {
  # Start-Process -Credential hands the child the parent's environment (the runner admin's TEMP and profile).
  # Point every profile variable at this user's own profile, read from the registry by SID.
  $prof = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$($id.User.Value)").ProfileImagePath
  $env:USERPROFILE = $prof; $env:HOMEPATH = $prof.Substring(2); $env:HOMEDRIVE = $prof.Substring(0, 2)
  $env:LOCALAPPDATA = "$prof\AppData\Local"; $env:APPDATA = "$prof\AppData\Roaming"
  $env:TEMP = "$prof\AppData\Local\Temp"; $env:TMP = $env:TEMP; $env:USERNAME = $id.Name.Split('\')[1]
  New-Item -ItemType Directory -Force $env:TEMP | Out-Null
  Log "profile env set: USERPROFILE=$env:USERPROFILE TEMP=$env:TEMP"
}
if ($Enforce) {
  Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class RG {
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetProcessMitigationPolicy(int policy, ref uint buf, UIntPtr size);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool GetProcessMitigationPolicy(IntPtr h, int policy, ref uint buf, UIntPtr size);
  [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
  public static string Enforce() { uint f = 1; bool ok = SetProcessMitigationPolicy(16, ref f, (UIntPtr)4); int e = Marshal.GetLastWin32Error();
    uint g = 0; GetProcessMitigationPolicy(GetCurrentProcess(), 16, ref g, (UIntPtr)4); return "set=" + ok + " err=" + e + " flags-now=" + g; }
}
"@
  Log ("RedirectionGuard: " + [RG]::Enforce())
}
$env:CODEX_RELEASE = '0.172.0'; $env:CODEX_NON_INTERACTIVE = '1'
$bin = Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin'
function Show-Bin { if (Test-Path -LiteralPath $bin) { $i = Get-Item -LiteralPath $bin -Force; Log "   bin: LinkType=$($i.LinkType) Target=$($i.Target)" } else { Log "   bin: (absent)" } }
function Run-Install([string]$n) {
  Log "-- install $n"
  try {
    & $Installer *>&1 | ForEach-Object { Log "   | $_" }
    Log "-- install $n finished (LASTEXITCODE=$LASTEXITCODE)"
  } catch {
    Log "-- install $n EXCEPTION: $($_.Exception.Message)"
    Log ("   at: " + ($_.InvocationInfo.PositionMessage -replace "`r?`n", ' / '))
    Log ("   stack: " + ($_.ScriptStackTrace -replace "`r?`n", ' <- '))
  }
  Show-Bin
  $exe = Join-Path $bin 'codex.exe'
  if (Test-Path -LiteralPath $exe) { $v = & $exe --version 2>&1; Log "   codex --version: $v" } else { Log "   codex.exe not found in bin" }
}
Run-Install '1 (fresh)'
Run-Install '2 (again, over the first)'
Log "-- fix: rmdir the bin junction only"
cmd /c rmdir "$bin" 2>&1 | ForEach-Object { Log "   | $_" }
Show-Bin
Run-Install '3 (after rmdir)'
Run-Install '4 (again)'
Log "== END $Label"
