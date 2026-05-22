; inbox-hotkey.ahk -- Ctrl+Alt+I: Save clipboard to Obsidian inbox
;
; Setup:
;   1. Install AutoHotkey: winget install AutoHotkey.AutoHotkey
;   2. Place a shortcut to this file in the Startup folder:
;      Press Win+R -> type "shell:startup" -> copy shortcut here
;
; Usage: Copy any text, then press Ctrl+Alt+I to save to raw/inbox/

#NoEnv
#SingleInstance Force
SendMode Input

^!i::
    Run, powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File "%USERPROFILE%\Obsidian-Top\_product\scripts\clipboard-to-inbox.ps1",, Hide
return
