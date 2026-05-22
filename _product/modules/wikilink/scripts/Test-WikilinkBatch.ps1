<#
.SYNOPSIS
    Smoke test for wikilink-batch.ps1 (no writes).
.DESCRIPTION
    1. Validate parse + isolated function tests for Parse-Frontmatter / Get-BowTokens /
       Get-Jaccard / Get-TitleSimilarity / Merge-WikilinkList.
    2. Run -WhatIf -LimitFiles 3 against the real Vault (consumes Max plan quota since
       it calls Claude CLI). Use -SkipCliTest to skip this step.
.PARAMETER SkipCliTest
    Skip the Claude CLI dry-run step.
.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-01
    Updated: 2026-05-03 (Q3 B-method conversion: ASCII script)
#>

[CmdletBinding()]
param(
    [switch]$SkipCliTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$batchScript = Join-Path $here "wikilink-batch.ps1"

Write-Host "=== Test-WikilinkBatch ===" -ForegroundColor Cyan
Write-Host ""

# ---- TEST 1: parse check ----
Write-Host "[TEST 1] Syntax check via Parser" -ForegroundColor Yellow
try {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($batchScript, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) {
        Write-Host "  FAIL: parse errors" -ForegroundColor Red
        foreach ($e in $errors) { Write-Host "    $($e.Message)" -ForegroundColor Red }
    } else {
        Write-Host "  PASS: no parse errors" -ForegroundColor Green
    }
} catch {
    Write-Host "  FAIL: $_" -ForegroundColor Red
}
Write-Host ""

# ---- TEST 2: extract & evaluate inner functions in isolation ----
# wikilink-batch.ps1 has top-level Vault path setup + safety prompt; dot-sourcing
# would trigger those side effects. Extract function definitions and Invoke-Expression them.
Write-Host "[TEST 2] Function extraction & smoke test" -ForegroundColor Yellow

$scriptText = [System.IO.File]::ReadAllText($batchScript, [System.Text.Encoding]::UTF8)

function Extract-Function([string]$Source, [string]$FuncName) {
    $idx = $Source.IndexOf("function $FuncName")
    if ($idx -lt 0) { return $null }
    # Brace balance
    $start = $Source.IndexOf('{', $idx)
    if ($start -lt 0) { return $null }
    $depth = 0
    for ($i = $start; $i -lt $Source.Length; $i++) {
        $ch = $Source[$i]
        if ($ch -eq '{') { $depth++ }
        elseif ($ch -eq '}') {
            $depth--
            if ($depth -eq 0) {
                return $Source.Substring($idx, $i - $idx + 1)
            }
        }
    }
    return $null
}

$funcs = @('Parse-Frontmatter', 'Serialize-Frontmatter', 'Get-BowTokens', 'Get-Jaccard', 'Get-TitleSimilarity', 'Merge-WikilinkList')
foreach ($fn in $funcs) {
    $code = Extract-Function $scriptText $fn
    if ($null -eq $code) {
        Write-Host "  FAIL: function $fn not found" -ForegroundColor Red
        continue
    }
    try {
        Invoke-Expression $code
        Write-Host "  OK: $fn loaded" -ForegroundColor Green
    } catch {
        Write-Host "  FAIL: $fn eval error: $_" -ForegroundColor Red
    }
}

# Parse-Frontmatter test (Japanese sample loaded from external txt to keep this script ASCII)
$sampleFile = Join-Path $here "Test-WikilinkBatch-sample.md"
if (Test-Path -LiteralPath $sampleFile) {
    $sample = [System.IO.File]::ReadAllText($sampleFile, [System.Text.Encoding]::UTF8)
} else {
    # Fallback ASCII sample (no Japanese assertion)
    $sample = @'
---
title: TestNote
tags: [ai, test]
related:
  - "[[note-a]]"
  - "[[note-b]]"
confidence: 0.85
---

Body line 1
Body line 2
'@
}
$parsed = Parse-Frontmatter $sample
if ($parsed.HasFront -and $parsed.Front['related'].Count -eq 2) {
    Write-Host "  PASS: Parse-Frontmatter (related[2])" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Parse-Frontmatter unexpected: $($parsed.Front | Out-String)" -ForegroundColor Red
}

# Serialize round-trip
$serialized = Serialize-Frontmatter $parsed.Front
if ($serialized -match '"\[\[note-a\]\]"' -and $serialized -match 'tags: \[ai, test\]') {
    Write-Host "  PASS: Serialize-Frontmatter round-trip" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Serialize unexpected:" -ForegroundColor Red
    Write-Host $serialized
}

# Jaccard / Title similarity (ASCII-only inputs)
$tokA = Get-BowTokens "Claude Code agent"
$tokB = Get-BowTokens "Claude API client"
$j = Get-Jaccard $tokA $tokB
Write-Host ("  Jaccard(Claude Code agent, Claude API client) = {0:N3}" -f $j)

$ts = Get-TitleSimilarity "LLM-comparison-2026" "LLM-comparison"
Write-Host ("  TitleSim('LLM-comparison-2026', 'LLM-comparison') = {0:N3}" -f $ts)

# Merge union
$existing = @("[[old-1]]", "[[old-2]]")
$new = @(@{ Stem = "old-1" }, @{ Stem = "new-1" })
$merged = Merge-WikilinkList $existing $new
if ($merged.Count -eq 3 -and $merged -contains "[[old-1]]" -and $merged -contains "[[old-2]]" -and $merged -contains "[[new-1]]") {
    Write-Host "  PASS: Merge-WikilinkList union (preserves existing, dedupes)" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Merge-WikilinkList unexpected: $($merged -join ', ')" -ForegroundColor Red
}

Write-Host ""

# ---- TEST 3: real Vault dry-run (Claude CLI required) ----
if ($SkipCliTest) {
    Write-Host "[TEST 3] SKIPPED (-SkipCliTest)" -ForegroundColor DarkYellow
} else {
    Write-Host "[TEST 3] Real Vault dry-run (-WhatIf -LimitFiles 3)" -ForegroundColor Yellow
    Write-Host "  Note: This calls Claude CLI 3 times and consumes Max plan quota."
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $batchScript -WhatIf -LimitFiles 3
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  PASS: dry-run exited 0" -ForegroundColor Green
    } else {
        Write-Host "  FAIL: dry-run exit code $LASTEXITCODE" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== Test-WikilinkBatch done ===" -ForegroundColor Cyan
