# Copyright (C) 2026 Daniel Elliott / Barrer Software. All rights reserved.
# SPDX-License-Identifier: AGPL-3.0-only OR LicenseRef-DiffusionForge-Commercial
#
# Assembles installer\INSTALLER_LICENSE.txt for Inno Setup (DiffusionForge.iss) from
# the three authoritative root license documents (COMMERCIAL_LICENSE.md,
# RESELL_COMMERCIAL_LICENSE.md, and verbatim GNU AGPLv3 LICENSE).

param(
  [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
  [string]$OutFile = (Join-Path $PSScriptRoot "INSTALLER_LICENSE.txt")
)

$ErrorActionPreference = "Stop"

function Read-NormalizedText([string]$Path) {
  if (-not (Test-Path $Path)) { throw "Required license source file not found: $Path" }
  $raw = [System.IO.File]::ReadAllText($Path, [System.Text.UTF8Encoding]::new($false))
  return ($raw -replace "`r`n", "`n" -replace "`r", "`n").TrimEnd("`n")
}

$commercialText = Read-NormalizedText (Join-Path $RepoRoot "COMMERCIAL_LICENSE.md")
$resellText     = Read-NormalizedText (Join-Path $RepoRoot "RESELL_COMMERCIAL_LICENSE.md")
$agplText       = Read-NormalizedText (Join-Path $RepoRoot "LICENSE")

$preamble = @"
============================================================
Diffusion Forge - MULTI-LICENSING AGREEMENT (3 LICENSES)
Copyright (C) 2026 Daniel Elliott / Barrer Software.
SPDX: AGPL-3.0-only OR LicenseRef-DiffusionForge-Commercial
============================================================

Diffusion Forge is multi-licensed under THREE licenses:
  1. GNU AFFERO GENERAL PUBLIC LICENSE v3.0 (AGPLv3) - Free / Open Source
  2. COMMERCIAL LICENSE - Proprietary / Enterprise / Hosted SaaS
  3. RESELL, MARKETPLACE & OEM COMMERCIAL LICENSE

YOUR IMAGES, DATASETS, TOKENIZERS & MODEL WEIGHTS ARE 100% YOURS:
Curated image shards, captions, .dflat latent caches, HavenBundle .safetensors,
and GGUF v3 weights produced by Diffusion Forge belong 100% to you under whatever
license you choose - even under GNU AGPLv3.

Commercial & Resell Licensing: sales@barrersoftware.com
Official Repository          : https://github.com/ash-forge/diffusion-forge

============================================================
SECTION 1 - COMMERCIAL LICENSE (COMMERCIAL_LICENSE.md)
============================================================

$commercialText

============================================================
SECTION 2 - RESELL, MARKETPLACE & OEM COMMERCIAL LICENSE
            (RESELL_COMMERCIAL_LICENSE.md)
============================================================

$resellText

============================================================
SECTION 3 - GNU AFFERO GENERAL PUBLIC LICENSE v3.0 (VERBATIM)
============================================================

$agplText
"@

$crlf = (($preamble -replace "`r`n", "`n" -replace "`r", "`n") -replace "`n", "`r`n") + "`r`n"
[System.IO.File]::WriteAllText($OutFile, $crlf, [System.Text.UTF8Encoding]::new($true))
Write-Host "[Diffusion Forge] Generated 3-license installer agreement: $OutFile ($($crlf.Length) chars)"
