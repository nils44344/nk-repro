# Reads the Authenticode status of every DLL a Python build ships, plus its Tcl/Tk version.
# Usage: check.ps1 -Kind installer|nuget|uv -Version 3.14.11
param([string]$Kind, [string]$Version)
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:RUNNER_TEMP "py-$Kind-$Version"
if ($Kind -eq 'installer') {
  $exe = Join-Path $env:RUNNER_TEMP "python-$Version-amd64.exe"
  Invoke-WebRequest "https://www.python.org/ftp/python/$Version/python-$Version-amd64.exe" -OutFile $exe
  "installer signature: " + (Get-AuthenticodeSignature $exe).Status
  $p = Start-Process $exe -ArgumentList "/quiet","InstallAllUsers=0","TargetDir=$root","Include_launcher=0","Include_test=0","Shortcuts=0","AssociateFiles=0","PrependPath=0" -Wait -PassThru
  "installer exit: $($p.ExitCode)"
  $py = Join-Path $root 'python.exe'
} elseif ($Kind -eq 'nuget') {
  nuget install python -Version $Version -OutputDirectory $root -NonInteractive | Out-Null
  $py = Get-ChildItem $root -Recurse -Filter python.exe | Select-Object -First 1 -ExpandProperty FullName
} else {
  uv python install $Version --install-dir $root | Out-Null
  $py = Get-ChildItem $root -Recurse -Filter python.exe | Select-Object -First 1 -ExpandProperty FullName
}
"python: $py"
& $py -VV
$base = & $py -c "import sys; print(sys.base_prefix)"
"tk: " + (& $py -c "import tkinter; print(tkinter.TclVersion, tkinter.TkVersion, tkinter.Tcl().eval('info patchlevel'))" 2>&1)
$dlls = Join-Path $base 'DLLs'
Get-ChildItem $dlls -Filter *.dll | ForEach-Object {
  $s = Get-AuthenticodeSignature $_.FullName
  $signer = if ($s.SignerCertificate) { ($s.SignerCertificate.Subject -split ',')[0] } else { '-' }
  $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.Substring(0,16)
  '{0,-10} {1,-24} {2,-28} {3}' -f $s.Status, $_.Name, $signer, $h
}
"unsigned count: " + (Get-ChildItem $dlls -Filter *.dll | Get-AuthenticodeSignature | Where-Object Status -ne 'Valid').Count

exit 0
