<#
.SYNOPSIS
    Windows トースト通知を表示するユーティリティ
.DESCRIPTION
    System.Windows.Forms のバルーンチップ通知を使い、タイトル・メッセージ・種別を
    指定してトースト通知を表示する。他スクリプトからサブコールまたは手動で実行する。
    手動起動バッチ前提（RemoteSigned 前提、-ExecutionPolicy Bypass 不使用）。
    想定起動頻度: 他スクリプトからサブコール、または手動で実行
.NOTES
    Author: Vault Archivist Project
    Created: 2026-04-20
    Run policy: RemoteSigned 前提（Bypass を使わない）
    Usage: .\notify-toast.ps1 -Title "タイトル" -Message "メッセージ" [-Type "info"|"warning"|"error"]
#>
param(
    [string]$Title   = "Obsidian Second Brain",
    [string]$Message = "",
    [string]$Type    = "info"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Windows.Forms

$icon = switch ($Type) {
    "warning" { [System.Windows.Forms.ToolTipIcon]::Warning }
    "error"   { [System.Windows.Forms.ToolTipIcon]::Error }
    default   { [System.Windows.Forms.ToolTipIcon]::Info }
}

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = [System.Drawing.SystemIcons]::Information
$notify.BalloonTipIcon  = $icon
$notify.BalloonTipTitle = $Title
$notify.BalloonTipText  = $Message
$notify.Visible = $true
$notify.ShowBalloonTip(4000)
Start-Sleep -Milliseconds 4500
$notify.Dispose()
exit 0
