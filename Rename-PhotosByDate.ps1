<#
.SYNOPSIS
    Renames image files based on their EXIF date or creation date.

.DESCRIPTION
    Scans a folder for image files (JPG, JPEG, PNG, GIF) and renames them
    using the format yyyyMMdd_HHmmss derived from their EXIF metadata.
    Falls back to the file's creation date if EXIF data is unavailable.
    Handles filename conflicts by appending an incrementing counter.
    Retries renaming if a file is temporarily locked by another process.

.PARAMETER FolderPath
    Path to the folder containing images to rename.
    Defaults to the current directory.

.PARAMETER Include
    File extensions to process. Defaults to *.jpg,*.jpeg,*.png,*.gif

.PARAMETER MaxRetries
    Number of times to retry renaming a locked file. Default: 10

.PARAMETER RetryDelayMs
    Milliseconds to wait between retries. Default: 1000

.PARAMETER WhatIf
    Simulates the renaming without making any changes (dry run).

.EXAMPLE
    .\Rename-PhotosByDate.ps1
    Renames all images in the current folder.

.EXAMPLE
    .\Rename-PhotosByDate.ps1 -FolderPath "C:\Photos\Vacation2024"
    Renames all images in the specified folder.

.EXAMPLE
    .\Rename-PhotosByDate.ps1 -FolderPath "D:\Camera" -WhatIf
    Preview what would be renamed without making changes.

.EXAMPLE
    .\Rename-PhotosByDate.ps1 -FolderPath "C:\Photos" -MaxRetries 5 -RetryDelayMs 500
    Rename with custom retry settings.

.NOTES
    Author: photo-rename-exif
    Requires: .NET System.Drawing (included with Windows)
#>

[CmdletBinding(SupportsShouldProcess)]
param (
    [Parameter(Position = 0)]
    [string]$FolderPath = (Get-Location).Path,

    [Parameter()]
    [string[]]$Include = @("*.jpg", "*.jpeg", "*.png", "*.gif"),

    [Parameter()]
    [int]$MaxRetries = 10,

    [Parameter()]
    [int]$RetryDelayMs = 1000
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

# ── Validate folder ──────────────────────────────────────────────────────────
if (-not (Test-Path -LiteralPath $FolderPath -PathType Container)) {
    Write-Error "Folder not found: $FolderPath"
    exit 1
}

Add-Type -AssemblyName System.Drawing

# ── Counters ─────────────────────────────────────────────────────────────────
$stats = @{ Renamed = 0; Skipped = 0; Failed = 0; ExifUsed = 0; CreationUsed = 0 }

Write-Host ""
Write-Host "  📁  Folder : $FolderPath" -ForegroundColor Cyan
Write-Host "  🔍  Filter : $($Include -join ', ')" -ForegroundColor Cyan
Write-Host "  🔁  Retries: $MaxRetries  (delay: ${RetryDelayMs}ms)" -ForegroundColor Cyan
if ($WhatIfPreference) {
    Write-Host "  ⚡  DRY RUN — no files will be changed" -ForegroundColor Yellow
}
Write-Host ""

# ── Main loop ─────────────────────────────────────────────────────────────────
Get-ChildItem -Path "$FolderPath\*" -File -Include $Include | ForEach-Object {
    $file = $_
    $img  = $null
    $date = $null

    # 1. Try EXIF date (tag 36867 = DateTimeOriginal)
    try {
        $img  = [System.Drawing.Image]::FromFile($file.FullName)
        $prop = $img.GetPropertyItem(36867)
        if ($null -ne $prop) {
            $dateStr = [System.Text.Encoding]::ASCII.GetString($prop.Value).Trim([char]0)
            $date    = [datetime]::ParseExact($dateStr, "yyyy:MM:dd HH:mm:ss", $null)
            Write-Host "  📷  EXIF date  : $($file.Name)" -ForegroundColor DarkGray
            $stats.ExifUsed++
        }
    } catch {
        # EXIF unavailable — will fall back below
    } finally {
        if ($null -ne $img) { $img.Dispose(); $img = $null }
    }

    # 2. Fallback: file creation time
    if ($null -eq $date) {
        $date = $file.CreationTime
        Write-Host "  🗓  Creation date: $($file.Name)" -ForegroundColor DarkGray
        $stats.CreationUsed++
    }

    # 3. Safety guard
    if ($null -eq $date) {
        Write-Host "  ⚠  Skipped (no date): $($file.Name)" -ForegroundColor Yellow
        $stats.Skipped++
        return
    }

    # 4. Build unique target name
    $dateName = $date.ToString("yyyyMMdd_HHmmss")
    $ext      = $file.Extension.ToLower()
    $newName  = "$dateName$ext"
    $newPath  = Join-Path $file.DirectoryName $newName
    $counter  = 1

    while (Test-Path $newPath) {
        $newName = "${dateName}_$counter$ext"
        $newPath = Join-Path $file.DirectoryName $newName
        $counter++
    }

    # 5. Rename (with retry on lock)
    if ($PSCmdlet.ShouldProcess($file.Name, "Rename to $newName")) {
        $success = $false
        for ($i = 1; $i -le $MaxRetries; $i++) {
            try {
                Rename-Item -Path $file.FullName -NewName $newName -ErrorAction Stop
                Write-Host "  ✔  $($file.Name)  →  $newName" -ForegroundColor Green
                $stats.Renamed++
                $success = $true
                break
            } catch {
                if ($i -lt $MaxRetries) {
                    Write-Host "  ⏳  Locked, retrying ($i/$MaxRetries): $($file.Name)" -ForegroundColor DarkYellow
                    Start-Sleep -Milliseconds $RetryDelayMs
                }
            }
        }
        if (-not $success) {
            Write-Host "  ❌  Failed after $MaxRetries retries: $($file.Name)" -ForegroundColor Red
            $stats.Failed++
        }
    } else {
        # -WhatIf path: just show what would happen
        Write-Host "  🔎  Would rename: $($file.Name)  →  $newName" -ForegroundColor Magenta
    }
}

# ── Summary ───────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "─────────────────────────────────────────" -ForegroundColor DarkGray
Write-Host "  ✅  Renamed  : $($stats.Renamed)   (EXIF: $($stats.ExifUsed)  /  Creation: $($stats.CreationUsed))" -ForegroundColor Green
if ($stats.Skipped -gt 0) { Write-Host "  ⚠   Skipped  : $($stats.Skipped)" -ForegroundColor Yellow }
if ($stats.Failed  -gt 0) { Write-Host "  ❌  Failed   : $($stats.Failed)"  -ForegroundColor Red   }
Write-Host "─────────────────────────────────────────" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  Done!" -ForegroundColor Cyan
Write-Host ""
