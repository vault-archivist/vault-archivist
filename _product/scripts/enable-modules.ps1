<#
.SYNOPSIS
    Interactive module-enablement CLI for adopters.
.DESCRIPTION
    Lets the adopter pick which optional modules to activate. Required
    modules (core, ingest) are always on. The selection is written to
    _instance/enabled-modules.json. _instance/modules/{module}/ folders
    are seeded for enabled modules.

    Disabled modules stay on disk under _product/modules/ but their
    batches are not invoked by the run-*.bat launchers (the launchers
    consult enabled-modules.json).

.PARAMETER NonInteractive
    Skip prompts and enable the default set
    (all optional modules: wikilink, atomic-to-systemic, rules-mirror,
     output-mgmt, obsidian-comments, periodic-review).
.PARAMETER VaultPath
    Vault root. Defaults to <Vault>/_product/scripts/../..
.EXAMPLE
    .\enable-modules.ps1
.EXAMPLE
    .\enable-modules.ps1 -NonInteractive
.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-05 (BL-9)
#>

[CmdletBinding()]
param(
    [switch]$NonInteractive,
    [string]$VaultPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $VaultPath) {
    $VaultPath = Resolve-Path (Join-Path $PSScriptRoot "..\..")
    $VaultPath = $VaultPath.ProviderPath
}

$REQUIRED = @("core", "ingest", "launchers")

# (key, label, default-on)
# v1.0 default policy: all optional modules enabled by default ("enable all + disable unneeded")
$OPTIONAL = @(
    @("wikilink",               "Auto wikilink construction across atomic notes",         $true),
    @("atomic-to-systemic",     "Promote atomic notes to systemic chapters",              $true),
    @("obsidian-comments",      "%% @claude:... %% comment-driven updates",               $true),
    @("periodic-review",        "Periodic review batch",                                  $true),
    @("quarantine-review",      "Triage raw/.quarantine/ confidential-candidate items",   $true),
    @("output-mgmt",            "Output state-management with meta.md",                   $true),
    @("handoff",                "Multi-device Claude task handoff via shared templates",  $true),
    @("rules-mirror",           ".claude/rules <-> _product/rules SSoT mirror",           $true)
)

Write-Host "=== enable-modules ===" -ForegroundColor Cyan
Write-Host "Vault: $VaultPath"
Write-Host ""
Write-Host "Required modules (always enabled):"
foreach ($r in $REQUIRED) {
    Write-Host "  [*] $r"
}
Write-Host ""

$selected = New-Object System.Collections.Generic.List[string]
foreach ($r in $REQUIRED) { $selected.Add($r) | Out-Null }

if ($NonInteractive) {
    Write-Host "Non-interactive mode: enabling defaults." -ForegroundColor Yellow
    foreach ($entry in $OPTIONAL) {
        if ($entry[2]) { $selected.Add($entry[0]) | Out-Null }
    }
} else {
    Write-Host "Optional modules - answer Y/N (Enter accepts default in [brackets]):"
    Write-Host ""
    foreach ($entry in $OPTIONAL) {
        $key      = $entry[0]
        $label    = $entry[1]
        $defaultY = $entry[2]
        $defaultLabel = if ($defaultY) { "Y/n" } else { "y/N" }
        $prompt = "  $key - $label  [$defaultLabel] "
        $ans = Read-Host -Prompt $prompt
        $ans = $ans.Trim().ToLowerInvariant()
        if ($ans -eq "") {
            $enable = $defaultY
        } elseif ($ans -in @("y","yes")) {
            $enable = $true
        } else {
            $enable = $false
        }
        if ($enable) { $selected.Add($key) | Out-Null }
    }
}

Write-Host ""
Write-Host "Selected modules:" -ForegroundColor Cyan
foreach ($s in $selected) { Write-Host "  + $s" }
Write-Host ""

# ----- Persist to _instance/enabled-modules.json -----
$cfgPath = Join-Path $VaultPath "_instance\enabled-modules.json"
$cfgDir  = Split-Path -Parent $cfgPath
if (-not (Test-Path -LiteralPath $cfgDir)) {
    New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
}

$cfg = [ordered]@{
    "_comment"      = "Module enablement registry. See _product/scripts/enable-modules.ps1."
    schema_version  = "1.0"
    updated         = (Get-Date -Format "yyyy-MM-ddTHH:mm:ss")
    required        = $REQUIRED
    enabled         = @($selected)
}
$json = $cfg | ConvertTo-Json -Depth 10
Set-Content -LiteralPath $cfgPath -Value $json -Encoding UTF8
Write-Host "Wrote: $cfgPath" -ForegroundColor Green

# ----- Seed _instance/modules/{module}/ for enabled modules -----
foreach ($m in $selected) {
    if ($m -eq "core") { continue }
    $modDir = Join-Path $VaultPath ("_instance\modules\" + $m)
    if (-not (Test-Path -LiteralPath $modDir)) {
        New-Item -ItemType Directory -Path $modDir -Force | Out-Null
    }
    $overridesDir = Join-Path $modDir "overrides"
    if (-not (Test-Path -LiteralPath $overridesDir)) {
        New-Item -ItemType Directory -Path $overridesDir -Force | Out-Null
    }
}

# ----- log.md append -----
$logPath = Join-Path $VaultPath "log.md"
if (Test-Path -LiteralPath $logPath) {
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    $line  = "$stamp | enable-modules | enabled=" + ($selected -join ",")
    Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
}

Write-Host ""
Write-Host "Done. Disabled modules remain in _product/modules/ but are not invoked." -ForegroundColor Green
exit 0
