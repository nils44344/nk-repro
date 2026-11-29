# Case E, one step at a time. Runs as the standard user (install, run, reinstall) or as the runner admin (recreate junctions).
# -Enforce turns on RedirectionGuard for this process, as in case.ps1.
param([string]$Step, [switch]$Enforce, [string]$Out, [string]$Installer)
$ErrorActionPreference = 'Continue'
function Log([string]$m) { Add-Content -LiteralPath $Out -Value $m -Encoding utf8; Write-Host $m }
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Log "== STEP $Step | user=$($id.Name) | admin-elevated=$admin | enforce=$([bool]$Enforce)"
$userSid = (New-Object Security.Principal.NTAccount("$env:COMPUTERNAME\reprouser")).Translate([Security.Principal.SecurityIdentifier]).Value
$prof = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$userSid").ProfileImagePath
if (-not $admin) {
  $env:USERPROFILE = $prof; $env:HOMEPATH = $prof.Substring(2); $env:HOMEDRIVE = $prof.Substring(0, 2)
  $env:LOCALAPPDATA = "$prof\AppData\Local"; $env:APPDATA = "$prof\AppData\Roaming"
  $env:TEMP = "$prof\AppData\Local\Temp"; $env:TMP = $env:TEMP; $env:USERNAME = 'reprouser'
  New-Item -ItemType Directory -Force $env:TEMP | Out-Null
}
if ($Enforce) {
  Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class RG {
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetProcessMitigationPolicy(int policy, ref uint buf, UIntPtr size);
  public static bool Enforce() { uint f = 1; return SetProcessMitigationPolicy(16, ref f, (UIntPtr)4); }
}
"@
  Log ("RedirectionGuard enforce set: " + [RG]::Enforce())
}
$bin = "$prof\AppData\Local\Programs\OpenAI\Codex\bin"
$current = "$prof\.codex\packages\standalone\current"
function Show-Links {
  foreach ($p in @($bin, $current)) {
    if (Test-Path -LiteralPath $p) { $i = Get-Item -LiteralPath $p -Force; Log "   $p : LinkType=$($i.LinkType) Target=$($i.Target)" } else { Log "   $p : (absent)" }
  }
}
function Try-Run([string]$label, [string]$exe) {
  try { $v = & $exe --version 2>&1; Log "   $label -> $v (exit $LASTEXITCODE)" } catch { Log "   $label -> EXCEPTION: $($_.Exception.Message)" }
}
function Run-Install([string]$n) {
  $env:CODEX_RELEASE = '0.172.0'; $env:CODEX_NON_INTERACTIVE = '1'
  Log "-- install $n"
  try { & $Installer *>&1 | ForEach-Object { Log "   | $_" }; Log "-- install $n finished" }
  catch {
    Log "-- install $n EXCEPTION: $($_.Exception.Message)"
    Log ("   stack: " + ($_.ScriptStackTrace -replace "`r?`n", ' <- '))
  }
}
switch ($Step) {
  'user-install' { Run-Install 'as user, RedirectionGuard off'; Show-Links }
  'user-run' {
    Show-Links
    Try-Run 'codex.exe through the bin junction' "$bin\codex.exe"
    $rel = (Get-Item -LiteralPath $current -Force).Target
    Log "   current points to: $rel"
    Try-Run 'codex.exe at the real release path' "$rel\bin\codex.exe"
  }
  'user-reinstall' { Run-Install 'as user, again'; Show-Links }
  'admin-relink' {
    $ct = (Get-Item -LiteralPath $current -Force).Target
    $bt = (Get-Item -LiteralPath $bin -Force).Target
    Log "   recreating as admin: current -> $ct ; bin -> $bt"
    cmd /c rmdir "$bin" 2>&1 | ForEach-Object { Log "   | $_" }
    cmd /c rmdir "$current" 2>&1 | ForEach-Object { Log "   | $_" }
    cmd /c mklink /J "$current" "$ct" 2>&1 | ForEach-Object { Log "   | $_" }
    cmd /c mklink /J "$bin" "$bt" 2>&1 | ForEach-Object { Log "   | $_" }
    Show-Links
  }
}
Log "== END STEP $Step"
