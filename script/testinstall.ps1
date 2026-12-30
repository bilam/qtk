[CmdletBinding()]
param(
  [ValidateSet('win')][string]$Os = 'win',
  [ValidateSet('x64', 'arm64')][string]$Arch = 'x64',
  [string]$QtVersion = ''
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$jinstallPs1 = Join-Path $scriptDir 'jinstall.ps1'

if (-not (Test-Path -LiteralPath $jinstallPs1)) {
  throw "Missing $jinstallPs1"
}

$workDir = (Get-Location).Path
$qt1Dir = Join-Path $workDir 'qt1'
$qt2Dir = Join-Path $workDir 'qt2'

foreach ($dir in @($qt1Dir, $qt2Dir)) {
  if (Test-Path -LiteralPath $dir) {
    Remove-Item -LiteralPath $dir -Recurse -Force
  }
}

Write-Host "Installing slim Jqt ($Os/$Arch) into $qt1Dir ..."
& $jinstallPs1 -Path $qt1Dir -Qt slim -NoAddons -NoShortcuts -NoStartMenu
if ($LASTEXITCODE -ne 0) {
  throw "jinstall.ps1 (slim) exited with code $LASTEXITCODE"
}

Write-Host "Installing full Jqt ($Os/$Arch) into $qt2Dir ..."
& $jinstallPs1 -Path $qt2Dir -Qt full -NoAddons -NoShortcuts -NoStartMenu
if ($LASTEXITCODE -ne 0) {
  throw "jinstall.ps1 (full) exited with code $LASTEXITCODE"
}

$jcon1 = Join-Path $qt1Dir 'j9.8\bin\jconsole.exe'
$jcon2 = Join-Path $qt2Dir 'j9.8\bin\jconsole.exe'

foreach ($exe in @($jcon1, $jcon2)) {
  if (-not (Test-Path -LiteralPath $exe)) {
    throw "Missing $exe"
  }
  & $exe -js "exit 0[stderr JVERSION"
  if ($LASTEXITCODE -ne 0) {
    throw "$exe exited with code $LASTEXITCODE"
  }
}

Write-Host "Windows jinstall test passed ($Os/$Arch, Qt=$QtVersion)."

