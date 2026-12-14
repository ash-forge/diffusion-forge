# Copyright (C) 2026 Daniel Elliott / Barrer Software. All rights reserved.
# SPDX-License-Identifier: AGPL-3.0-only OR LicenseRef-DiffusionForge-Commercial
#
# Diffusion Forge Windows x64 1-Line Installer (WPF Desktop Studio + CLI + Headless API Server)
# Usage:
#   irm https://raw.githubusercontent.com/ash-forge/diffusion-forge/main/scripts/install.ps1 | iex

param(
  [string]$Version = "latest",
  [string]$InstallDir = (Join-Path $env:LOCALAPPDATA "Programs\Diffusion Forge"),
  [switch]$NoPath,
  [switch]$NoShortcuts,
  [switch]$DesktopShortcut,
  [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$Repo = "ash-forge/diffusion-forge"
$StartMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Diffusion Forge"

function Remove-FromUserPath([string]$Dir) {
  $cur = [Environment]::GetEnvironmentVariable("Path", "User")
  if ([string]::IsNullOrWhiteSpace($cur)) { return }
  $parts = $cur.Split(';', [StringSplitOptions]::RemoveEmptyEntries) | Where-Object { $_.TrimEnd('\') -ine $Dir.TrimEnd('\') }
  [Environment]::SetEnvironmentVariable("Path", ($parts -join ';'), "User")
}

function Add-ToUserPath([string]$Dir) {
  $cur = [Environment]::GetEnvironmentVariable("Path", "User")
  $parts = if ([string]::IsNullOrWhiteSpace($cur)) { @() } else { $cur.Split(';', [StringSplitOptions]::RemoveEmptyEntries) }
  if ($parts | Where-Object { $_.TrimEnd('\') -ieq $Dir.TrimEnd('\') }) { return }
  [Environment]::SetEnvironmentVariable("Path", (($parts + $Dir) -join ';'), "User")
}

if ($Uninstall) {
  Write-Host "[Diffusion Forge] Uninstalling from $InstallDir..."
  Remove-FromUserPath $InstallDir
  if (Test-Path $StartMenuDir) { Remove-Item $StartMenuDir -Recurse -Force }
  if (Test-Path $InstallDir) { Remove-Item $InstallDir -Recurse -Force }
  Write-Host "[Diffusion Forge] Uninstalled cleanly."
  exit 0
}

if ($Version -eq "latest") {
  Write-Host "[Diffusion Forge] Resolving latest GitHub release..."
  $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ "User-Agent" = "Diffusion-Forge-Installer" }
  $Version = $rel.tag_name
  if ([string]::IsNullOrWhiteSpace($Version)) {
    throw "Could not determine latest release tag. Pass -Version v0.5.0 explicitly."
  }
}

$Asset = "DiffusionForge-$Version-win-x64.zip"
$BaseUrl = "https://github.com/$Repo/releases/download/$Version"
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("diffusionforge_install_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
  $ZipPath = Join-Path $TmpDir $Asset
  $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"

  Write-Host "[Diffusion Forge] Downloading $Asset and SHA256SUMS.txt..."
  Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $ZipPath -UseBasicParsing
  Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath -UseBasicParsing

  Write-Host "[Diffusion Forge] Verifying SHA-256 checksum..."
  $expectedLine = (Get-Content $SumsPath) | Where-Object { $_ -match "\s+$([Regex]::Escape($Asset))$" } | Select-Object -First 1
  if (-not $expectedLine) { throw "Checksum entry for $Asset not found in SHA256SUMS.txt." }
  $expectedHash = ($expectedLine.Trim() -split '\s+')[0].ToLowerInvariant()
  $actualHash = (Get-FileHash $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actualHash -ne $expectedHash) {
    throw "SHA-256 mismatch for $Asset! Expected $expectedHash, got $actualHash."
  }

  Write-Host "[Diffusion Forge] Installing into $InstallDir..."
  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  Expand-Archive -Path $ZipPath -DestinationPath $InstallDir -Force

  if (-not $NoPath) { Add-ToUserPath $InstallDir }

  if (-not $NoShortcuts) {
    New-Item -ItemType Directory -Path $StartMenuDir -Force | Out-Null
    $wsh = New-Object -ComObject WScript.Shell

    $sc1 = $wsh.CreateShortcut((Join-Path $StartMenuDir "Diffusion Forge.lnk"))
    $sc1.TargetPath = Join-Path $InstallDir "DiffusionForge.exe"
    $sc1.WorkingDirectory = $InstallDir
    $sc1.Description = "Diffusion Forge From-Scratch Image Model Creation Studio"
    $sc1.Save()

    if ($DesktopShortcut) {
      $desk = [Environment]::GetFolderPath("Desktop")
      $scD = $wsh.CreateShortcut((Join-Path $desk "Diffusion Forge.lnk"))
      $scD.TargetPath = Join-Path $InstallDir "DiffusionForge.exe"
      $scD.WorkingDirectory = $InstallDir
      $scD.Description = "Diffusion Forge From-Scratch Image Model Creation Studio"
      $scD.Save()
    }
  }

  Write-Host ""
  Write-Host "[Diffusion Forge] Installed! Launch 'Diffusion Forge' from the Start Menu, or run:"
  Write-Host "  diffusion-forge init ./my_model --preset micro --vae-channels 16"
}
finally {
  Remove-Item $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
