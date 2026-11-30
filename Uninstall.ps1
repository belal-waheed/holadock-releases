<#
.SYNOPSIS
    Cleanly stops and removes HolaDock from the local user installation.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

foreach ($dir in @((Join-Path $env:LOCALAPPDATA "HolaDock"), "V:\tools\holadock")) {
    $exe = Join-Path $dir "HolaDock.exe"
    if (Test-Path $exe) {
        try { & $exe --exit 2>$null } catch {}
    }
}

Start-Sleep -Milliseconds 500
Get-Process HolaDock -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

$localDir = Join-Path $env:LOCALAPPDATA "HolaDock"
if (Test-Path $localDir) {
    Remove-Item $localDir -Recurse -Force
    Write-Output "[OK] Removed $localDir"
}

$glazeDir = Join-Path $env:USERPROFILE ".glzr\glazewm"
$latestBackup = Get-ChildItem $glazeDir -Filter "config.backup-*.yaml" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if ($latestBackup) {
    Write-Output "[INFO] Most recent GlazeWM config backup: $($latestBackup.FullName)"
}
