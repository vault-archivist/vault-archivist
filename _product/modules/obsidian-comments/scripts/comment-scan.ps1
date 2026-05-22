<#
.SYNOPSIS
    wiki/ の %% @claude:{cmd} %% コメントをスキャンして raw/inbox/ にキューする
.DESCRIPTION
    wiki/ 配下の .md ファイルを走査し、Obsidian コメント駆動（§4.4.4）の
    @claude:update/review/question/link コマンドを検出して inbox にコピーする。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: wiki コメントを処理したいときに手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$VAULT   = Join-Path $env:USERPROFILE "Obsidian-Top"
$WIKI    = Join-Path $VAULT "wiki"
$INBOX   = Join-Path $VAULT "raw\inbox"
$LOGFILE = Join-Path $VAULT "log.md"

$now     = Get-Date -Format "yyyy-MM-dd HH:mm"
$pattern = '%%\s*@claude:(update|review|question|link)\s+(.*?)\s*%%'
$found   = 0

$mdFiles = Get-ChildItem -LiteralPath $WIKI -Recurse -Filter "*.md" -ErrorAction SilentlyContinue

foreach ($f in $mdFiles) {
    $content = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    $matches2 = [regex]::Matches($content, $pattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)

    if ($matches2.Count -eq 0) { continue }

    $relPath  = $f.FullName.Replace($VAULT, "").TrimStart("\")
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
    $ts       = (Get-Date).ToString("yyyy-MM-dd_HH-mm")

    foreach ($m in $matches2) {
        $cmd      = $m.Groups[1].Value
        $body     = $m.Groups[2].Value.Trim()
        $destName = "${ts}_comment_${cmd}_${baseName}.md"
        $destPath = Join-Path $INBOX $destName

        $payload  = "<!-- source: $relPath -->`n"
        $payload += "<!-- command: @claude:$cmd -->`n`n"
        $payload += "## @claude:$cmd`n`n"
        $payload += "$body`n`n"
        $payload += "## Context (from $($f.Name))`n`n"
        $payload += $content

        [System.IO.File]::WriteAllText($destPath, $payload, [System.Text.UTF8Encoding]::new($false))
        Add-Content -LiteralPath $LOGFILE -Value "$now | comment-scan | @claude:$cmd in $relPath -> raw\inbox\$destName" -Encoding UTF8
        $found++
    }
}

if ($found -eq 0) {
    Add-Content -LiteralPath $LOGFILE -Value "$now | comment-scan | no @claude: comments found" -Encoding UTF8
}
Write-Host "comment-scan: $found comment(s) queued to inbox."
exit 0
