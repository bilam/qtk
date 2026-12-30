[CmdletBinding()]
param(
  [ValidateSet('win')][string]$Os = 'win',
  [ValidateSet('x64', 'x86', 'arm64')][string]$Arch = 'x64',
  [string]$QtVersion = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$jinstallPs1 = Join-Path $scriptDir 'jinstall.ps1'

$uninstallKeys = @(
  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\J9.8-jinstall',
  'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\J9.8-jinstall'
)

function Clear-JUninstallKeys {
  foreach ($key in $uninstallKeys) {
    if (Test-Path -LiteralPath $key) {
      Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
}

function Expand-Win32Artifact([string]$destRoot, [string[]]$candidates) {
  $workDir = (Get-Location).Path
  $target = Join-Path $destRoot 'j9.8'

  if (Test-Path -LiteralPath $destRoot) {
    Remove-Item -LiteralPath $destRoot -Recurse -Force
  }
  New-Item -ItemType Directory -Path $target -Force | Out-Null

  $zipPath = $null
  foreach ($name in $candidates) {
    $local = Join-Path $workDir $name
    if (Test-Path -LiteralPath $local) {
      $zipPath = $local
      break
    }
  }

  $tempDir = Join-Path ([IO.Path]::GetTempPath()) ("jqt32." + [guid]::NewGuid().ToString('N').Substring(0, 6))
  New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

  try {
    if (-not $zipPath) {
      $baseUrl = 'https://github.com/jsoftware/jsource/releases/download/build'
      foreach ($name in $candidates) {
        $dl = Join-Path $tempDir $name
        try {
          Write-Host "Downloading $baseUrl/$name ..."
          Invoke-WebRequest -Uri "$baseUrl/$name" -OutFile $dl -UseBasicParsing
          $zipPath = $dl
          break
        } catch {
          Write-Warning "Could not download $name`: $($_.Exception.Message)"
        }
      }
    }

    if (-not $zipPath) {
      throw "No Windows x86 JQt archive found locally or in build release ($($candidates -join ', '))."
    }

    Write-Host "Extracting $zipPath to $target ..."
    Expand-Archive -Path $zipPath -DestinationPath $tempDir -Force

    $nested = Join-Path $tempDir 'j9.8'
    if (Test-Path -LiteralPath $nested) {
      Copy-Item -Path (Join-Path $nested '*') -Destination $target -Recurse -Force
    } else {
      Copy-Item -Path (Join-Path $tempDir '*') -Destination $target -Recurse -Force
    }
  } finally {
    Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}

$workDir = (Get-Location).Path
$qt1Dir = Join-Path $workDir 'qt1'
$qt2Dir = Join-Path $workDir 'qt2'

if ($Arch -eq 'x86') {
  Expand-Win32Artifact -destRoot $qt1Dir -candidates @('jqt-win32-slim.zip', 'jqt-win32.zip')
  Expand-Win32Artifact -destRoot $qt2Dir -candidates @('jqt-win32.zip', 'jqt-win32-slim.zip')
} else {
  if (-not (Test-Path -LiteralPath $jinstallPs1)) {
    throw "Missing $jinstallPs1"
  }

  foreach ($dir in @($qt1Dir, $qt2Dir)) {
    if (Test-Path -LiteralPath $dir) {
      Remove-Item -LiteralPath $dir -Recurse -Force
    }
  }

  Clear-JUninstallKeys
  try {
    Write-Host "Installing slim Jqt ($Os/$Arch) into $qt1Dir ..."
    & $jinstallPs1 -Path $qt1Dir -Qt slim -NoAddons -NoShortcuts -NoStartMenu
    if ($LASTEXITCODE -ne 0) {
      throw "jinstall.ps1 (slim) exited with code $LASTEXITCODE"
    }

    Clear-JUninstallKeys

    Write-Host "Installing full Jqt ($Os/$Arch) into $qt2Dir ..."
    & $jinstallPs1 -Path $qt2Dir -Qt full -NoAddons -NoShortcuts -NoStartMenu
    if ($LASTEXITCODE -ne 0) {
      throw "jinstall.ps1 (full) exited with code $LASTEXITCODE"
    }
  } finally {
    Clear-JUninstallKeys
  }
}

foreach ($root in @($qt1Dir, $qt2Dir)) {
  $jcon = Get-ChildItem -Path $root -Filter 'jconsole.exe' -Recurse | Select-Object -First 1
  if (-not $jcon) {
    throw "Missing jconsole.exe under $root"
  }
  & $jcon.FullName -js "exit 0[stderr JVERSION"
  if ($LASTEXITCODE -ne 0) {
    throw "$($jcon.FullName) exited with code $LASTEXITCODE"
  }
}

Write-Host "Windows jinstall test passed ($Os/$Arch, Qt=$QtVersion)."

