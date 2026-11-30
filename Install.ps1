<#
.SYNOPSIS
    Installs HolaDock and optional Floating-First GlazeWM + AutoHotkey suite.
.PARAMETER Profile
    'portable' (default, works on any fresh Windows PC) or 'belal-pc'.
.PARAMETER DockOnly
    Installs HolaDock.exe only without touching GlazeWM config.yaml.
.PARAMETER WithAutoHotkey
    Also installs hola-dev.exe (and hola-dev.ahk) alongside HolaDock.
.PARAMETER ReleaseRepo
    Public release repository slug (default: belal-waheed/holadock-releases).
.PARAMETER LocalDistDir
    Optional local folder containing binaries/configs for offline verification.
#>
[CmdletBinding()]
param(
    [ValidateSet("portable", "belal-pc")]
    [string]$Profile = "portable",
    [switch]$DockOnly,
    [switch]$WithAutoHotkey,
    [string]$ReleaseRepo = "belal-waheed/holadock-releases",
    [string]$LocalDistDir = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$installDir = if ($Profile -eq "belal-pc" -and (Test-Path "V:\tools")) {
    "V:\tools\holadock"
} else {
    Join-Path $env:LOCALAPPDATA "HolaDock"
}
$glazeDir = Join-Path $env:USERPROFILE ".glzr\glazewm"
$staging = Join-Path $env:TEMP ("holadock-install-" + [Guid]::NewGuid().ToString("N"))

function Stop-RunningDock {
    foreach ($name in @("HolaDock", "glaze-dock")) {
        $procs = Get-Process $name -ErrorAction SilentlyContinue
        if ($procs) {
            foreach ($p in $procs) {
                try {
                    if ($p.Path -and (Test-Path $p.Path)) {
                        & $p.Path --exit 2>$null
                    }
                } catch {}
            }
            Start-Sleep -Milliseconds 600
            Get-Process $name -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }
    }
}

function Verify-Sha256 {
    param([string]$FilePath, [string]$ExpectedHash)
    $actual = (Get-FileHash -Path $FilePath -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($actual -ne $ExpectedHash.ToUpperInvariant()) {
        throw "SHA-256 mismatch for $(Split-Path $FilePath -Leaf): expected $ExpectedHash, got $actual"
    }
}

try {
    New-Item -ItemType Directory -Path $staging -Force | Out-Null
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null

    $dockStage = Join-Path $staging "HolaDock.exe"
    $ahkStage = Join-Path $staging "hola-dev.exe"
    $sumsStage = Join-Path $staging "SHA256SUMS.txt"

    if ($LocalDistDir -ne "") {
        Copy-Item (Join-Path $LocalDistDir "HolaDock.exe") $dockStage -Force
        if (Test-Path (Join-Path $LocalDistDir "SHA256SUMS.txt")) {
            Copy-Item (Join-Path $LocalDistDir "SHA256SUMS.txt") $sumsStage -Force
        }
        if ($WithAutoHotkey -and (Test-Path (Join-Path $LocalDistDir "hola-dev.exe"))) {
            Copy-Item (Join-Path $LocalDistDir "hola-dev.exe") $ahkStage -Force
        }
    } else {
        $baseUrl = "https://github.com/$ReleaseRepo/releases/latest/download"
        Invoke-WebRequest -Uri "$baseUrl/HolaDock.exe" -OutFile $dockStage -UseBasicParsing
        try {
            Invoke-WebRequest -Uri "$baseUrl/SHA256SUMS.txt" -OutFile $sumsStage -UseBasicParsing
        } catch {}
        if ($WithAutoHotkey) {
            Invoke-WebRequest -Uri "$baseUrl/hola-dev.exe" -OutFile $ahkStage -UseBasicParsing
        }
    }

    if (Test-Path $sumsStage) {
        $lines = Get-Content $sumsStage
        foreach ($line in $lines) {
            if ($line -match "^([A-Fa-f0-9]{64})\s+\*?(.+)$") {
                $hash = $Matches[1]
                $fname = $Matches[2].Trim()
                $candidate = Join-Path $staging $fname
                if (Test-Path $candidate) {
                    Verify-Sha256 -FilePath $candidate -ExpectedHash $hash
                }
            }
        }
        Write-Output "[OK] SHA-256 checksums verified."
    }

    Stop-RunningDock
    Copy-Item $dockStage (Join-Path $installDir "HolaDock.exe") -Force
    Write-Output "[OK] Installed HolaDock.exe -> $installDir"

    if ($WithAutoHotkey -and (Test-Path $ahkStage)) {
        Copy-Item $ahkStage (Join-Path $installDir "hola-dev.exe") -Force
        Write-Output "[OK] Installed hola-dev.exe -> $installDir"
    }

    if (-not $DockOnly) {
        New-Item -ItemType Directory -Path $glazeDir -Force | Out-Null
        $targetCfg = Join-Path $glazeDir "config.yaml"
        if (Test-Path $targetCfg) {
            $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
            $backup = Join-Path $glazeDir "config.backup-$stamp.yaml"
            Copy-Item $targetCfg $backup -Force
            Write-Output "[OK] Backed up existing GlazeWM config -> $backup"
        }

        if ($LocalDistDir -ne "" -and (Test-Path (Join-Path $LocalDistDir "configs\portable\glazewm\config.yaml"))) {
            $srcCfg = if ($Profile -eq "belal-pc" -and (Test-Path (Join-Path $LocalDistDir "configs\profiles\belal-pc\glazewm\config.yaml"))) {
                Join-Path $LocalDistDir "configs\profiles\belal-pc\glazewm\config.yaml"
            } else {
                Join-Path $LocalDistDir "configs\portable\glazewm\config.yaml"
            }
            Copy-Item $srcCfg $targetCfg -Force
        } elseif ($Profile -eq "portable") {
            $rawCfgUrl = "https://raw.githubusercontent.com/$ReleaseRepo/main/configs/portable/glazewm/config.yaml"
            Invoke-WebRequest -Uri $rawCfgUrl -OutFile $targetCfg -UseBasicParsing
        }
        Write-Output "[OK] Installed GlazeWM Floating-First config ($Profile) -> $targetCfg"
    }

    $glazeCli = Join-Path $env:ProgramFiles "glzr.io\GlazeWM\cli\glazewm.exe"
    if (Test-Path $glazeCli) {
        try { & $glazeCli command wm-reload-config 2>&1 | Out-Null } catch {}
    }

    Start-Process -FilePath (Join-Path $installDir "HolaDock.exe")
    Write-Output "[DONE] HolaDock is running. Drag it onto any screen edge to snap and auto-hide."
} finally {
    Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
}
