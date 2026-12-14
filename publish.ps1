#!/usr/bin/env pwsh
# Copyright (C) 2026 Daniel Elliott / Barrer Software. All rights reserved.
# SPDX-License-Identifier: AGPL-3.0-only OR LicenseRef-DiffusionForge-Commercial
<#
.SYNOPSIS
    Publishes self-contained single-file Release bundles (win-x64 WPF + CLI, linux-x64 CLI),
    optionally compiles the Inno Setup Windows installer, and generates SHA256SUMS.txt.
#>
[CmdletBinding()]
param(
    [string]$Version = "0.5.0",
    [string]$OutDir = "$PSScriptRoot\dist",
    [switch]$SkipInstaller
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$winDir = Join-Path $OutDir "win-x64"
$linDir = Join-Path $OutDir "linux-x64"

if (Test-Path $winDir) { Remove-Item -Recurse -Force $winDir }
if (Test-Path $linDir) { Remove-Item -Recurse -Force $linDir }
New-Item -ItemType Directory -Force -Path $winDir, $linDir | Out-Null

Write-Host "[diffusion-forge-publish] Publishing DiffusionForge.Core CLI + Server (win-x64)..." -ForegroundColor Cyan
dotnet publish (Join-Path $repoRoot "DiffusionForge.Core\DiffusionForge.Core.csproj") `
    -c Release -r win-x64 --self-contained true `
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none `
    -o $winDir --nologo
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[diffusion-forge-publish] Publishing DiffusionForge.App WPF Desktop Studio (win-x64)..." -ForegroundColor Cyan
dotnet publish (Join-Path $repoRoot "DiffusionForge.App\DiffusionForge.App.csproj") `
    -c Release -r win-x64 --self-contained true `
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none `
    -o $winDir --nologo
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[diffusion-forge-publish] Publishing DiffusionForge.Core CLI + Server (linux-x64)..." -ForegroundColor Cyan
dotnet publish (Join-Path $repoRoot "DiffusionForge.Core\DiffusionForge.Core.csproj") `
    -c Release -r linux-x64 --self-contained true `
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none `
    -o $linDir --nologo
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

foreach ($d in @($winDir, $linDir)) {
    Get-ChildItem $d -Include "*.pdb","*.deps.json","*.runtimeconfig.json" -Recurse | Remove-Item -Force -ErrorAction SilentlyContinue
    foreach ($doc in @("LICENSE", "NOTICE", "COMMERCIAL_LICENSE.md", "RESELL_COMMERCIAL_LICENSE.md", "SECURITY.md", "README.md")) {
        $src = Join-Path $repoRoot $doc
        if (Test-Path $src) { Copy-Item $src $d -Force }
    }
}

$winZip = Join-Path $OutDir "DiffusionForge-v$Version-win-x64.zip"
$linZip = Join-Path $OutDir "DiffusionForge-v$Version-linux-x64.zip"
if (Test-Path $winZip) { Remove-Item -Force $winZip }
if (Test-Path $linZip) { Remove-Item -Force $linZip }

Compress-Archive -Path "$winDir\*" -DestinationPath $winZip -CompressionLevel Optimal
Compress-Archive -Path "$linDir\*" -DestinationPath $linZip -CompressionLevel Optimal

$releaseAssets = [System.Collections.Generic.List[string]]::new()

$iscc = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if (-not $SkipInstaller -and (Test-Path $iscc)) {
    Write-Host "[diffusion-forge-publish] Building Inno Setup Windows Installer..." -ForegroundColor Cyan
    & (Join-Path $repoRoot "installer\build-installer-license.ps1")
    & $iscc "/DAppVersion=$Version" "/DStageDir=$winDir" "/DOutDir=$OutDir" (Join-Path $repoRoot "installer\DiffusionForge.iss")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $setupExe = Join-Path $OutDir "DiffusionForge-Setup-v$Version-win-x64.exe"
    if (Test-Path $setupExe) { $releaseAssets.Add($setupExe) }
}

$releaseAssets.Add($winZip)
$releaseAssets.Add($linZip)

$sumLines = foreach ($a in $releaseAssets) {
    $h = (Get-FileHash $a -Algorithm SHA256).Hash.ToLowerInvariant()
    "$h  $(Split-Path $a -Leaf)"
}
$sumPath = Join-Path $OutDir "SHA256SUMS.txt"
$sumLines | Set-Content -Path $sumPath -Encoding ASCII

Write-Host "`n[diffusion-forge-publish] Published Diffusion Forge v$Version -> $OutDir" -ForegroundColor Green
Get-ChildItem $winDir | Select-Object Name, Length | Format-Table -AutoSize
Get-Content $sumPath
