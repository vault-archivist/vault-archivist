<#
.SYNOPSIS
    Apply or remove OS read-only attribute on _product/ subtree.
.DESCRIPTION
    The _product/ folder is a manufacturer-controlled distribution area.
    Customizations should go to _instance/. To enforce this at OS level,
    run this script to mark all _product/ files as read-only.
.PARAMETER Unlock
    Remove read-only attribute (re-enable editing for manufacturer-side updates).
.EXAMPLE
    .\protect-product.ps1
    # Apply read-only to _product/ tree
.EXAMPLE
    .\protect-product.ps1 -Unlock
    # Remove read-only (manufacturer-side update mode)
.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-04
#>

[CmdletBinding()]
param(
    [switch]$Unlock
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT   = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$PRODUCT = Join-Path $VAULT "_product"

if (-not (Test-Path -LiteralPath $PRODUCT)) {
    Write-Error "_product/ not found at $PRODUCT"
    exit 1
}

$mode = if ($Unlock) { "UNLOCK (remove read-only)" } else { "LOCK (apply read-only)" }
Write-Host "=== protect-product: $mode ===" -ForegroundColor Cyan
Write-Host "Target: $PRODUCT"
Write-Host ""

$files = Get-ChildItem -LiteralPath $PRODUCT -Recurse -File -ErrorAction SilentlyContinue
$count = 0
foreach ($f in $files) {
    try {
        if ($Unlock) {
            $f.Attributes = $f.Attributes -band -bnot [System.IO.FileAttributes]::ReadOnly
        } else {
            $f.Attributes = $f.Attributes -bor [System.IO.FileAttributes]::ReadOnly
        }
        $count++
    } catch {
        Write-Warning "Failed: $($f.FullName) - $_"
    }
}

Write-Host "Processed $count file(s)." -ForegroundColor Green
Write-Host ""
if ($Unlock) {
    Write-Host "Read-only attribute removed. _product/ is now editable." -ForegroundColor Yellow
    Write-Host "Re-apply with: .\protect-product.ps1" -ForegroundColor DarkGray
} else {
    Write-Host "Read-only attribute applied. _product/ is now write-protected at OS level." -ForegroundColor Yellow
    Write-Host "To allow manufacturer updates: .\protect-product.ps1 -Unlock" -ForegroundColor DarkGray
}
