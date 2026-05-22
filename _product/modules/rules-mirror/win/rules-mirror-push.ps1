<#
.SYNOPSIS
    .claude/rules/*.md を _product/modules/rules-mirror/source/ にハッシュ差分プッシュする（§4.5.8）
.DESCRIPTION
    Win マスター PC の .claude/rules/*.md を _product/modules/rules-mirror/source/ に SHA256 差分コピーする。
    変更があったファイルのみコピーし、log.md に記録する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: .claude/rules/ を更新したときに手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-26
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$VAULT   = Join-Path $env:USERPROFILE "Obsidian-Top"
$SRC     = Join-Path $VAULT ".claude\rules"
$DST     = Join-Path $VAULT "_product\modules\rules-mirror\source"
$LOG     = Join-Path $VAULT "log.md"

function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Get-Sha256([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

# Ensure destination exists
if (-not (Test-Path -LiteralPath $DST)) {
    New-Item -ItemType Directory -Path $DST -Force | Out-Null
}

# Validate source
if (-not (Test-Path -LiteralPath $SRC)) {
    Write-Warning "Source rules dir not found: $SRC"
    exit 1
}

$copied  = 0
$skipped = 0
$now     = Get-Date -Format "yyyy-MM-dd HH:mm"

Get-ChildItem -LiteralPath $SRC -Filter "*.md" -File | ForEach-Object {
    $srcFile = $_.FullName
    $dstFile = Join-Path $DST $_.Name

    $srcHash = Get-Sha256 -Path $srcFile
    $dstHash = Get-Sha256 -Path $dstFile

    if ($srcHash -ne $dstHash) {
        Copy-Item -LiteralPath $srcFile -Destination $dstFile -Force
        Write-Host "  [PUSH] $($_.Name)  (sha256: $($srcHash.Substring(0,12))...)"
        Append-NoBOM -Path $LOG -Content "$now | rules-mirror | push: .claude/rules/$($_.Name) -> _product/modules/rules-mirror/source/$($_.Name)`n"
        $copied++
    } else {
        $skipped++
    }
}

Write-Host ""
Write-Host "rules-mirror-push: copied=$copied skipped=$skipped (src=$SRC, dst=$DST)"
exit 0
