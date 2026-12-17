$ErrorActionPreference = 'Continue'
Get-Date -Format o
"PS " + $PSVersionTable.PSVersion
$prof = "$HOME\Documents\WindowsPowerShell\Profile_test.ps1"
$dir = "$HOME\Documents\WindowsPowerShell"
New-Item -ItemType Directory -Force $dir | Out-Null
Set-Content "$dir\profile.ps1" "Set-Alias -Name 'download' -Value 'where.exe'"
Write-Host "=== A: profile has Set-Alias download (Windows PowerShell 5.1), default invocation"
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
"exit=$LASTEXITCODE"
Remove-Item "$env:USERPROFILE\.local\bin\uv.exe" -ErrorAction SilentlyContinue
Write-Host "=== B: same profile, with -NoProfile"
powershell -NoProfile -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
"exit=$LASTEXITCODE"
Remove-Item "$env:USERPROFILE\.local\bin\uv.exe" -ErrorAction SilentlyContinue
Remove-Item "$dir\profile.ps1"
Write-Host "=== C: no profile, default invocation (control)"
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
"exit=$LASTEXITCODE"
