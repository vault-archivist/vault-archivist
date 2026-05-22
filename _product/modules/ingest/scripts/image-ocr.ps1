<#
.SYNOPSIS
    Extract text and description from images via Claude CLI Vision (BL-8).
.DESCRIPTION
    Scans wiki/assets/{YYYY-MM}/ for image files (.png, .jpg, .jpeg, .gif, .webp,
    .bmp, .tiff, .tif) and uses Claude CLI Read tool (which supports image input)
    to extract:
      - ocr_text:        text content within the image
      - description:     3-5 lines summarizing the image
      - detected_objects: list of main objects/elements
      - image_type:      diagram / screenshot / photo / chart / etc.

    Output: wiki/atomic/insights/{YYYY-MM-DD}_image_{stem}.md
            (frontmatter + embedded image link + OCR text + description)

    Uses direct claude.exe invocation with --add-dir and --permission-mode acceptEdits
    to grant Read tool access to the image directory.

.PARAMETER WhatIf
    Dry-run: list intended actions without writing files.
.PARAMETER LimitFiles
    Cap on number of images to process (0 = no cap). Default: 0.
.PARAMETER Month
    Limit to wiki/assets/{Month}/ directory. Default: all months.
.PARAMETER ForceReprocess
    Re-process images even if a corresponding .md already exists.

.EXAMPLE
    .\image-ocr.ps1 -WhatIf
.EXAMPLE
    .\image-ocr.ps1 -LimitFiles 5
.EXAMPLE
    .\image-ocr.ps1 -Month 2026-04

.NOTES
    Author: Vault Archivist Project
    Created: 2026-05-11 (BL-8)
    Run policy: RemoteSigned
    Depends on: claude CLI in PATH (validated via Read tool image support)
    Master-only.
#>

[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [int]$LimitFiles = 0,
    [string]$Month = "",
    [switch]$ForceReprocess
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---- Paths ----
$SCRIPTS = $PSScriptRoot
$VAULT   = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $SCRIPTS)))

$WIKI_ASSETS  = Join-Path $VAULT "wiki\assets"
$WIKI_INSIGHTS= Join-Path $VAULT "wiki\atomic\insights"
$LOG_FILE     = Join-Path $VAULT "log.md"
$PROMPTS_FILE = Join-Path $VAULT "_product\modules\ingest\prompts\image-ocr-prompts.txt"

$IMAGE_EXTS = @('.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.tiff', '.tif')

# ---- I/O helpers ----
function Write-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}
function Append-NoBOM([string]$Path, [string]$Content) {
    [System.IO.File]::AppendAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

# ---- Quote-Yaml ----
function Quote-Yaml([string]$s) {
    if ([string]::IsNullOrEmpty($s)) { return '""' }
    if ($s -match '[:"\[\]{}#&*>|!%@`,?]' -or $s.StartsWith('-') -or $s.StartsWith(' ') -or $s.EndsWith(' ')) {
        $escaped = $s -replace '\\', '\\' -replace '"', '\"'
        return "`"$escaped`""
    }
    return $s
}

# ---- External prompts loader ----
function Load-Prompts([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "Prompts file not found: $Path" }
    $lines = [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)
    $result = @{}
    $currentKey = $null
    $sb = New-Object System.Text.StringBuilder
    foreach ($line in $lines) {
        if ($line -match '^@@(\w+)\s*$') {
            if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
            $currentKey = $matches[1]
            $sb = New-Object System.Text.StringBuilder
        } elseif ($currentKey -ne $null) {
            [void]$sb.AppendLine($line)
        }
    }
    if ($currentKey) { $result[$currentKey] = $sb.ToString().TrimEnd("`r","`n") }
    return $result
}

# ---- Invoke claude directly with --add-dir for Read tool image access ----
function Invoke-ClaudeImageOcr([string]$ImagePath, [string]$AllowDir, [string]$SystemPrompt, [string]$UserPrompt, [int]$TimeoutSec = 120) {
    $claude = Get-Command claude -ErrorAction SilentlyContinue
    if (-not $claude) { return $null }

    $fullPrompt = ""
    if ($SystemPrompt) { $fullPrompt += "[システム指示]`n$SystemPrompt`n`n" }
    $fullPrompt += "[タスク指示]`n$UserPrompt`n"

    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $claude.Source
        # claude -p --permission-mode acceptEdits --add-dir <dir>
        $psi.ArgumentList.Add("-p") | Out-Null
        $psi.ArgumentList.Add("--permission-mode") | Out-Null
        $psi.ArgumentList.Add("acceptEdits") | Out-Null
        $psi.ArgumentList.Add("--add-dir") | Out-Null
        $psi.ArgumentList.Add($AllowDir) | Out-Null
        $psi.RedirectStandardInput  = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError  = $true
        $psi.UseShellExecute        = $false
        $psi.CreateNoWindow         = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding  = [System.Text.Encoding]::UTF8

        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()

        $stdin = $proc.StandardInput
        $stdin.Write($fullPrompt)
        $stdin.Close()

        $finished = $proc.WaitForExit($TimeoutSec * 1000)
        if (-not $finished) {
            try { $proc.Kill() } catch {}
            Write-Warning "Claude CLI timeout (${TimeoutSec}s exceeded) for image: $ImagePath"
            return $null
        }

        $stdout   = $proc.StandardOutput.ReadToEnd()
        $stderr   = $proc.StandardError.ReadToEnd()
        $exitCode = $proc.ExitCode
        $proc.Dispose()

        if ($exitCode -ne 0) {
            Write-Warning "Claude CLI exit $exitCode for $ImagePath. stderr: $stderr"
            return $null
        }
        return $stdout.Trim()
    } catch {
        Write-Warning "Claude CLI invocation error for ${ImagePath}: $_"
        return $null
    }
}

# Note: ArgumentList was added in .NET Core / PowerShell 7. PS 5.1 falls back to Arguments string.
# Reimplement with Arguments concatenation if ArgumentList not available.
function Invoke-ClaudeImageOcrCompat([string]$ImagePath, [string]$AllowDir, [string]$SystemPrompt, [string]$UserPrompt, [int]$TimeoutSec = 120) {
    $claude = Get-Command claude -ErrorAction SilentlyContinue
    if (-not $claude) { return $null }

    $fullPrompt = ""
    if ($SystemPrompt) { $fullPrompt += "[システム指示]`n$SystemPrompt`n`n" }
    $fullPrompt += "[タスク指示]`n$UserPrompt`n"

    # Build argument string with proper quoting for paths with spaces
    # AllowDir is an ASCII vault path (no Japanese), so direct quoting is safe
    $args = "-p --permission-mode acceptEdits --add-dir `"$AllowDir`""

    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName               = $claude.Source
        $psi.Arguments              = $args
        $psi.RedirectStandardInput  = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError  = $true
        $psi.UseShellExecute        = $false
        $psi.CreateNoWindow         = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding  = [System.Text.Encoding]::UTF8

        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()

        $stdin = $proc.StandardInput
        $stdin.Write($fullPrompt)
        $stdin.Close()

        $finished = $proc.WaitForExit($TimeoutSec * 1000)
        if (-not $finished) {
            try { $proc.Kill() } catch {}
            Write-Warning "Claude CLI timeout (${TimeoutSec}s exceeded) for image: $ImagePath"
            return $null
        }

        $stdout   = $proc.StandardOutput.ReadToEnd()
        $stderr   = $proc.StandardError.ReadToEnd()
        $exitCode = $proc.ExitCode
        $proc.Dispose()

        if ($exitCode -ne 0) {
            Write-Warning "Claude CLI exit $exitCode for $ImagePath. stderr: $stderr"
            return $null
        }
        return $stdout.Trim()
    } catch {
        Write-Warning "Claude CLI invocation error for ${ImagePath}: $_"
        return $null
    }
}

# ============================================================================
# Main
# ============================================================================
$PROMPTS = Load-Prompts $PROMPTS_FILE
$nowStamp = (Get-Date).ToString('yyyy-MM-dd HH:mm')
$todayDate = (Get-Date).ToString('yyyy-MM-dd')

Write-Host "=== image-ocr.ps1 (BL-8) ==="
Write-Host "VAULT: $VAULT"
if ($Month) { Write-Host "Month filter: $Month" }
if ($WhatIfPreference) { Write-Host "[DRY-RUN] No files will be created." }
if ($ForceReprocess) { Write-Host "ForceReprocess: re-process even if .md exists." }
Write-Host ""

# ============================================================================
# Step 1: scan for image files
# ============================================================================
Write-Host "--- Step 1: scan wiki/assets/ for images ---"

$searchDir = $WIKI_ASSETS
if ($Month) {
    if ($Month -notmatch '^\d{4}-\d{2}$') { throw "Invalid -Month format: '$Month'. Expected YYYY-MM." }
    $searchDir = Join-Path $WIKI_ASSETS $Month
    if (-not (Test-Path -LiteralPath $searchDir)) {
        Write-Host "  Month dir not found: $searchDir"
        exit 0
    }
}

$candidates = New-Object System.Collections.ArrayList
if (Test-Path -LiteralPath $searchDir) {
    $imgs = @(Get-ChildItem -LiteralPath $searchDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
        $IMAGE_EXTS -contains $_.Extension.ToLower()
    })
    foreach ($img in $imgs) {
        # Check if a corresponding ingest .md already exists in wiki/atomic/insights/
        $stem = [IO.Path]::GetFileNameWithoutExtension($img.Name)
        $expectedMd = Join-Path $WIKI_INSIGHTS "$($todayDate)_image_$stem.md"
        # Also check for any *image_$stem.md pattern (re-process detection)
        $alreadyExists = $false
        if (Test-Path -LiteralPath $expectedMd) { $alreadyExists = $true }
        else {
            $similar = @(Get-ChildItem -LiteralPath $WIKI_INSIGHTS -Filter "*image_$stem.md" -File -ErrorAction SilentlyContinue)
            if (@($similar).Count -gt 0) { $alreadyExists = $true }
        }
        if ($alreadyExists -and -not $ForceReprocess) { continue }
        [void]$candidates.Add($img)
    }
}

$totalCount = @($candidates).Count
Write-Host "  candidate images: $totalCount"

if ($LimitFiles -gt 0 -and $totalCount -gt $LimitFiles) {
    $candidates = @($candidates | Select-Object -First $LimitFiles)
    Write-Host "  Limited to first $LimitFiles images."
}

if (@($candidates).Count -eq 0) {
    Write-Host "  $($PROMPTS['msg_no_images'])"
    exit 0
}

# ============================================================================
# Step 2: process each image via Claude CLI
# ============================================================================
Write-Host "--- Step 2: extract via Claude CLI ---"

$processedCount = 0
$failedCount    = 0
$skippedCount   = 0
$results = New-Object System.Collections.ArrayList

# Ensure wiki/atomic/insights/ exists
if (-not (Test-Path -LiteralPath $WIKI_INSIGHTS)) {
    if ($PSCmdlet.ShouldProcess($WIKI_INSIGHTS, "Create directory")) {
        New-Item -ItemType Directory -Path $WIKI_INSIGHTS -Force | Out-Null
    }
}

$idx = 0
foreach ($img in $candidates) {
    $idx++
    Write-Host ("  [$idx/$(@($candidates).Count)] $($img.Name)")

    $imgRel = $img.FullName.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
    $stem = [IO.Path]::GetFileNameWithoutExtension($img.Name)
    $allowDir = $img.DirectoryName

    $sysPrompt = $PROMPTS['image_ocr_system']
    $userPrompt = $PROMPTS['image_ocr_user_template'].Replace('{IMAGE_PATH}', $img.FullName)

    if ($WhatIfPreference) {
        Write-Host "    [DRY-RUN] would call Claude with image: $($img.FullName)"
        $skippedCount++
        [void]$results.Add([pscustomobject]@{
            Image  = $imgRel
            Status = "dry_run"
        })
        continue
    }

    $resp = Invoke-ClaudeImageOcrCompat -ImagePath $img.FullName -AllowDir $allowDir -SystemPrompt $sysPrompt -UserPrompt $userPrompt -TimeoutSec 180

    if (-not $resp) {
        Write-Host "    failed (no response)"
        $failedCount++
        [void]$results.Add([pscustomobject]@{
            Image  = $imgRel
            Status = "failed"
        })
        continue
    }

    # Parse JSON from response (claude may wrap with code fence)
    $jsonText = $resp.Trim()
    $jsonText = $jsonText -replace '```(?:json)?\s*', '' -replace '\s*```', ''
    $jsonMatch = [regex]::Match($jsonText, '\{[\s\S]*\}')
    if (-not $jsonMatch.Success) {
        Write-Warning "    JSON not found in response. head: $($resp.Substring(0, [Math]::Min(160, $resp.Length)))"
        $failedCount++
        [void]$results.Add([pscustomobject]@{ Image = $imgRel; Status = "json_not_found" })
        continue
    }

    $obj = $null
    try {
        $obj = $jsonMatch.Value | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Write-Warning "    JSON parse failed: $_"
        $failedCount++
        [void]$results.Add([pscustomobject]@{ Image = $imgRel; Status = "json_parse_failed" })
        continue
    }

    # Extract fields
    $ocrText    = ""
    $desc       = ""
    $objects    = @()
    $imgType    = "other"
    $hasText    = $false
    $confidence = 0.7
    if ($obj.PSObject.Properties.Name -contains 'ocr_text')         { $ocrText = [string]$obj.ocr_text }
    if ($obj.PSObject.Properties.Name -contains 'description')      { $desc = [string]$obj.description }
    if ($obj.PSObject.Properties.Name -contains 'detected_objects') {
        $objects = @(@($obj.detected_objects) | ForEach-Object { [string]$_ })
    }
    if ($obj.PSObject.Properties.Name -contains 'image_type') { $imgType = [string]$obj.image_type }
    if ($obj.PSObject.Properties.Name -contains 'has_text')   { try { $hasText = [bool]$obj.has_text } catch { $hasText = $false } }
    if ($obj.PSObject.Properties.Name -contains 'confidence') { try { $confidence = [double]$obj.confidence } catch { $confidence = 0.7 } }

    # Build output markdown
    $title = "Image: $stem"
    $tagsBlock = @("image-ocr", "ai-extracted", "image-$imgType")
    if ($hasText) { $tagsBlock += "has-text" }

    $fmSb = New-Object System.Text.StringBuilder
    [void]$fmSb.AppendLine("---")
    [void]$fmSb.AppendLine("title: $(Quote-Yaml $title)")
    [void]$fmSb.AppendLine("source: $(Quote-Yaml $imgRel)")
    [void]$fmSb.AppendLine("source_image: $(Quote-Yaml $imgRel)")
    [void]$fmSb.AppendLine("image_type: $(Quote-Yaml $imgType)")
    [void]$fmSb.AppendLine("created: $todayDate")
    [void]$fmSb.AppendLine("tags:")
    foreach ($t in $tagsBlock) { [void]$fmSb.AppendLine("  - $(Quote-Yaml $t)") }
    if (@($objects).Count -gt 0) {
        [void]$fmSb.AppendLine("detected_objects:")
        foreach ($o in $objects) { [void]$fmSb.AppendLine("  - $(Quote-Yaml $o)") }
    }
    [void]$fmSb.AppendLine("has_text: $($hasText.ToString().ToLower())")
    [void]$fmSb.AppendLine("confidence: $confidence")
    [void]$fmSb.AppendLine("review_status: needs_review")
    [void]$fmSb.AppendLine("image_ocr_at: $(Quote-Yaml $nowStamp)")
    [void]$fmSb.AppendLine("---")

    $bodyOut = $PROMPTS['note_header_template'].Replace('{TITLE}', $title).Replace('{IMAGE_REL}', $imgRel).Replace('{IMAGE_TYPE}', $imgType).Replace('{OBJECTS}', ($objects -join ", "))
    $bodyOut += "`n`n"
    $bodyOut += $PROMPTS['note_section_description'] + "`n`n"
    $bodyOut += $desc + "`n`n"
    if ($hasText -and $ocrText) {
        # Code fence triple-backtick produced via [char] to avoid PS escape ambiguity
        $bt = [char]0x60
        $fence = [string]::new($bt, 3)
        $bodyOut += $PROMPTS['note_section_ocr_text'] + "`n`n"
        $bodyOut += "${fence}text`n$ocrText`n${fence}`n"
    }

    $outName = "$($todayDate)_image_$stem.md"
    $outPath = Join-Path $WIKI_INSIGHTS $outName
    # Avoid collision
    $iter = 1
    while (Test-Path -LiteralPath $outPath) {
        $outPath = Join-Path $WIKI_INSIGHTS "$($todayDate)_image_${stem}_$iter.md"
        $iter++
    }

    if ($PSCmdlet.ShouldProcess($outPath, "Write OCR result")) {
        Write-NoBOM $outPath ($fmSb.ToString() + "`n" + $bodyOut)
        $processedCount++
        [void]$results.Add([pscustomobject]@{
            Image     = $imgRel
            Output    = $outPath.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/')
            Status    = "ok"
            HasText   = $hasText
            ImageType = $imgType
            Confidence= $confidence
        })
        Append-NoBOM $LOG_FILE ("{0} | image-ocr | {1} -> {2} (type: {3}, has_text: {4}, conf: {5})`n" -f $nowStamp, $imgRel, $outPath.Substring($VAULT.Length).TrimStart('\','/').Replace('\','/'), $imgType, $hasText, $confidence)
    }
}

# ============================================================================
# Step 3: report
# ============================================================================
Write-Host ""
Write-Host "--- Step 3: report ---"
Write-Host "  candidates:  $totalCount"
Write-Host "  processed:   $processedCount"
Write-Host "  failed:      $failedCount"
Write-Host "  skipped:     $skippedCount"
Write-Host ""

if (-not $WhatIfPreference -and (Test-Path -LiteralPath $LOG_FILE)) {
    $logLine = "{0} | image-ocr | BL-8 batch summary (total: {1}, processed: {2}, failed: {3}, skipped: {4})`n" -f `
        $nowStamp, $totalCount, $processedCount, $failedCount, $skippedCount
    Append-NoBOM $LOG_FILE $logLine
}

Write-Host "=== image-ocr.ps1 done ==="
exit 0
