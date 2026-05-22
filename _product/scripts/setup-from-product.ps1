<#
.SYNOPSIS
    Adopter-side setup after extracting an Obsidian-Top product zip.
.DESCRIPTION
    Initializes _instance/ scaffolding, generates a fresh _instance/master.json
    for this device, and offers to open the new-user onboarding doc.

    Run this once per device after unzipping the product archive into your
    chosen Vault directory. It is idempotent: re-running on an already
    initialized Vault leaves existing _instance/ data untouched.

    BL-9-2.
.PARAMETER VaultPath
    Path to the Vault root. Defaults to the directory two levels above
    this script (i.e. <Vault>/_product/scripts/).
.PARAMETER NoOpenOnboarding
    Skip launching the onboarding markdown at the end.
.PARAMETER Protect
    After setup, run protect-product.ps1 to apply read-only attributes.
.EXAMPLE
    .\setup-from-product.ps1
.EXAMPLE
    .\setup-from-product.ps1 -VaultPath C:\Users\me\Obsidian-Top -Protect
.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-05 (BL-9)
    Run policy: RemoteSigned. Pure ASCII, no -ExecutionPolicy Bypass.
#>

[CmdletBinding()]
param(
    [string]$VaultPath,
    [switch]$NoOpenOnboarding,
    [switch]$Protect
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $VaultPath) {
    $VaultPath = Resolve-Path (Join-Path $PSScriptRoot "..\..")
    $VaultPath = $VaultPath.ProviderPath
}

if (-not (Test-Path -LiteralPath $VaultPath)) {
    Write-Error "Vault path does not exist: $VaultPath"
    exit 1
}

$product = Join-Path $VaultPath "_product"
if (-not (Test-Path -LiteralPath $product)) {
    Write-Error "_product/ not found under $VaultPath. Did you extract the zip here?"
    exit 1
}

Write-Host "=== setup-from-product ===" -ForegroundColor Cyan
Write-Host "Vault: $VaultPath"
Write-Host ""

# ----- 1. Required directory scaffolding -----
$REQUIRED_DIRS = @(
    "_instance",
    "_instance\modules",
    "_instance\modules\periodic-review",
    "_instance\modules\ingest",
    "_instance\modules\wikilink",
    "_instance\modules\atomic-to-systemic",
    "_instance\modules\rules-mirror",
    "_instance\modules\output-mgmt",
    "_instance\modules\obsidian-comments",
    "_instance\policies-override",
    "raw\inbox",
    "raw\dialogue",
    "raw\archive\email", "raw\archive\web", "raw\archive\meetings",
    "raw\archive\files", "raw\archive\voice", "raw\archive\misc",
    "raw\.quarantine",
    "workspace\memos\daily", "workspace\memos\scratch",
    "workspace\files", "workspace\projects",
    "wiki\_unsorted", "wiki\atomic\analysis", "wiki\atomic\decisions", "wiki\atomic\insights",
    "wiki\systemic\ai", "wiki\systemic\project-management",
    "wiki\systemic\career-development", "wiki\systemic\core-skills",
    "wiki\assets",
    "output\archive", "output\distribution",
    "evolution\feedback", "evolution\patterns", "evolution\promoted",
    ".claude\rules",
    "prompts",
    ".processed"
)

$createdDirs = 0
foreach ($d in $REQUIRED_DIRS) {
    $p = Join-Path $VaultPath $d
    if (-not (Test-Path -LiteralPath $p)) {
        New-Item -ItemType Directory -Path $p -Force | Out-Null
        $createdDirs++
        Write-Host "  + $d"
    }
}
Write-Host "Directories: $createdDirs created, $($REQUIRED_DIRS.Count - $createdDirs) already present"
Write-Host ""

# ----- 2. Placeholder README in _instance/ subfolders that need them -----
$placeholders = @{
    "_instance\README.md" = @"
# _instance/

This directory holds **adopter-private** data: device identity,
plugin settings, periodic-review notes, and module-specific overrides.

It is excluded from the product distribution zip. Edit freely.

See _product/README.md and _onboarding/ for guidance.
"@
    "_instance\policies-override\README.md" = @"
# policies-override/

Place adopter-customized copies of files from ``_product/policies/`` here.
Loaders prefer this directory over the product version.
"@
}

foreach ($k in $placeholders.Keys) {
    $p = Join-Path $VaultPath $k
    if (-not (Test-Path -LiteralPath $p)) {
        $dir = Split-Path -Parent $p
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        Set-Content -LiteralPath $p -Value $placeholders[$k] -Encoding UTF8
        Write-Host "  + $k"
    }
}
Write-Host ""

# ----- 3. master.json initialization -----
$masterPath = Join-Path $VaultPath "_instance\master.json"
if (-not (Test-Path -LiteralPath $masterPath)) {
    $hostname = $env:COMPUTERNAME
    if (-not $hostname) { $hostname = "unknown-host" }
    $now = Get-Date -Format "yyyy-MM-ddTHH:mm:ss"
    $os  = "Windows"

    $master = [ordered]@{
        "_comment"        = "Adopter master.json initialized by setup-from-product.ps1 (BL-9-2)."
        schema_version    = "1.0"
        current_master    = [ordered]@{
            hostname     = $hostname
            os           = $os
            claim_time   = $now
            last_active  = $now
        }
        planned_master    = [ordered]@{
            os           = $os
            note         = "First-run device. Adjust if multi-device sync is planned."
            planned_date = (Get-Date -Format "yyyy-MM-dd")
        }
        history           = @(
            [ordered]@{
                event     = "vault_initialized_from_product"
                host      = "$os ($hostname)"
                timestamp = $now
                note      = "Initialized from product distribution via setup-from-product.ps1."
            }
        )
    }

    $json = $master | ConvertTo-Json -Depth 10
    Set-Content -LiteralPath $masterPath -Value $json -Encoding UTF8
    Write-Host "  + _instance/master.json (host=$hostname)"
} else {
    Write-Host "  = _instance/master.json already exists (left untouched)"
}
Write-Host ""

# ----- 3.5. Set attachmentFolderPath in .obsidian/app.json (additive) -----
# Vault Archivist default: workspace/attachments/ (so pasted images don't pollute Vault root)
$appJsonDir = Join-Path $VaultPath ".obsidian"
$appJsonPath = Join-Path $appJsonDir "app.json"
if (-not (Test-Path -LiteralPath $appJsonDir)) {
    New-Item -ItemType Directory -Path $appJsonDir -Force | Out-Null
}
$appData = @{}
if (Test-Path -LiteralPath $appJsonPath) {
    try {
        $rawJson = Get-Content -LiteralPath $appJsonPath -Raw -Encoding UTF8
        if ($rawJson -and $rawJson.Trim().Length -gt 0) {
            $jsonObj = $rawJson | ConvertFrom-Json
            $jsonObj.PSObject.Properties | ForEach-Object { $appData[$_.Name] = $_.Value }
        }
    } catch {
        Write-Warning "Failed to parse existing .obsidian/app.json — will recreate"
        $appData = @{}
    }
}
if (-not $appData.ContainsKey("attachmentFolderPath")) {
    $appData["attachmentFolderPath"] = "workspace/attachments"
    $appData | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $appJsonPath -Encoding UTF8
    Write-Host "  + .obsidian/app.json (attachmentFolderPath set to workspace/attachments)"
} else {
    Write-Host "  = .obsidian/app.json (attachmentFolderPath already set, left untouched)"
}

# Ensure workspace/attachments/ directory exists
$attachmentDir = Join-Path $VaultPath "workspace\attachments"
if (-not (Test-Path -LiteralPath $attachmentDir)) {
    New-Item -ItemType Directory -Path $attachmentDir -Force | Out-Null
    Write-Host "  + workspace/attachments/"
}

# ----- 3.6. Patch CLAUDE.md L11-13 — replace the Windows example path with the
# actual Windows path of this device. The Mac line is left as a placeholder so
# that when the adopter runs setup-from-product.sh on Mac, that script can fill
# in the Mac-side username/vault. This prevents Windows username from leaking
# into the Mac path.
$claudeMdPath = Join-Path $VaultPath "CLAUDE.md"
if (Test-Path -LiteralPath $claudeMdPath) {
    $usernameVal = $env:USERNAME
    if (-not $usernameVal) { $usernameVal = "user" }
    $vaultName = Split-Path -Leaf $VaultPath
    $content = Get-Content -LiteralPath $claudeMdPath -Raw -Encoding UTF8
    if ($content -match '`C:\\Users\\\{username\}\\') {
        $content = [regex]::Replace(
            $content,
            '`C:\\Users\\\{username\}\\[^\\]*\\`',
            "``C:\Users\$usernameVal\$vaultName\``"
        )
        Set-Content -LiteralPath $claudeMdPath -Value $content -Encoding UTF8 -NoNewline
        Write-Host "  ~ CLAUDE.md (Windows example path -> C:\Users\$usernameVal\$vaultName\)"
    }
}

# ----- 4. Top-level log.md if missing -----
$logPath = Join-Path $VaultPath "log.md"
if (-not (Test-Path -LiteralPath $logPath)) {
    Set-Content -LiteralPath $logPath -Value "# Vault log`n" -Encoding UTF8
    Write-Host "  + log.md"
}
$stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
Add-Content -LiteralPath $logPath -Value "$stamp | setup | setup-from-product completed on $env:COMPUTERNAME" -Encoding UTF8

# ----- 5. Optional read-only protect of _product/ -----
if ($Protect) {
    $protectScript = Join-Path $product "scripts\protect-product.ps1"
    if (Test-Path -LiteralPath $protectScript) {
        Write-Host ""
        Write-Host "Applying read-only attribute to _product/ ..." -ForegroundColor Cyan
        & $protectScript
    } else {
        Write-Warning "protect-product.ps1 not found; skipping -Protect step."
    }
}

# ----- 6. Open onboarding doc -----
$onboarding = Join-Path $VaultPath "_onboarding\ai-tools\new-user-setup.ja.md"
Write-Host ""
if (Test-Path -LiteralPath $onboarding) {
    if ($NoOpenOnboarding) {
        Write-Host "Onboarding doc: $onboarding"
        Write-Host "(Open it in Obsidian or your editor to continue.)"
    } else {
        Write-Host "Opening onboarding doc..." -ForegroundColor Cyan
        try {
            Start-Process -FilePath $onboarding -ErrorAction Stop
        } catch {
            Write-Warning "Could not auto-open. Please open manually: $onboarding"
        }
    }
} else {
    Write-Warning "Onboarding doc not found at $onboarding"
}

Write-Host ""
Write-Host "=== Setup complete ===" -ForegroundColor Green
Write-Host "Next: open the Vault folder in Obsidian and read the onboarding doc."
exit 0
