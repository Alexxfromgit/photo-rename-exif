# 📷 photo-rename-exif

> **Rename photos by date — the right date.**  
> A PowerShell script that renames image files using their **EXIF `DateTimeOriginal`** metadata, with a clean fallback to the file's creation date.

---

## Why this exists

Photos exported from phones, cameras, or cloud services often end up with names like `IMG_20240503_141200.jpg`, `DSC_0042.JPG`, or worse — `photo (1).jpg`. Sorting by filename is unreliable; sorting by OS date is fragile (copies reset it).

**EXIF data is the ground truth.** This script reads it directly from each image, renames the file to a sortable `yyyyMMdd_HHmmss` timestamp, and gracefully degrades to the file's creation time when EXIF isn't available.

---

## Features

| Feature | Details |
|---|---|
| 📷 **EXIF-first** | Reads `DateTimeOriginal` (tag 36867) from JPG/PNG/GIF |
| 🗓 **Creation-date fallback** | Uses `CreationTime` when EXIF is absent or unreadable |
| 🔢 **Conflict resolution** | Appends `_1`, `_2`, … when a target name already exists |
| 🔁 **Retry on locked files** | Configurable retries for files held open by other processes |
| 🔍 **Dry-run mode** | `-WhatIf` shows exactly what *would* happen without touching files |
| 📊 **Summary report** | Renamed / skipped / failed counts at the end |
| ⚙️ **Fully parameterized** | Folder, extensions, retry count, delay — all configurable |

---

## Requirements

- **Windows** with PowerShell 5.1+ or PowerShell 7+
- `.NET System.Drawing` — included in all modern Windows installations
- No third-party modules required

---

## Quick Start

```powershell
# Rename all images in the current folder
.\Rename-PhotosByDate.ps1

# Target a specific folder
.\Rename-PhotosByDate.ps1 -FolderPath "C:\Photos\Vacation2024"

# Preview changes without touching any files
.\Rename-PhotosByDate.ps1 -FolderPath "D:\Camera" -WhatIf
```

---

## Parameters

| Parameter | Type | Default | Description |
|---|---|---|---|
| `-FolderPath` | `string` | Current directory | Path to the folder containing images |
| `-Include` | `string[]` | `*.jpg,*.jpeg,*.png,*.gif` | File extensions to process |
| `-MaxRetries` | `int` | `10` | Retries when a file is locked by another process |
| `-RetryDelayMs` | `int` | `1000` | Milliseconds to wait between retries |
| `-WhatIf` | switch | — | Dry-run: show what would be renamed without doing it |

---

## Output Format

Files are renamed to:

```
yyyyMMdd_HHmmss.ext
```

Examples:

```
IMG_4821.JPG         →  20240503_141200.jpg
DSC_0042.jpg         →  20231228_090512.jpg
photo (1).png        →  20240101_000000.png
photo (1).png (dup)  →  20240101_000000_1.png
```

---

## Example Output

```
  📁  Folder : C:\Photos\Vacation2024
  🔍  Filter : *.jpg, *.jpeg, *.png, *.gif
  🔁  Retries: 10  (delay: 1000ms)

  📷  EXIF date  : IMG_4821.JPG
  ✔  IMG_4821.JPG  →  20240503_141200.jpg
  📷  EXIF date  : DSC_0042.jpg
  ✔  DSC_0042.jpg  →  20231228_090512.jpg
  🗓  Creation date: screenshot.png
  ✔  screenshot.png  →  20240101_083045.png

─────────────────────────────────────────
  ✅  Renamed  : 3   (EXIF: 2  /  Creation: 1)
─────────────────────────────────────────

  Done!
```

---

## Advanced Usage

```powershell
# Process only JPEGs
.\Rename-PhotosByDate.ps1 -FolderPath "D:\Camera" -Include "*.jpg","*.jpeg"

# Faster retries for an SSD-backed folder
.\Rename-PhotosByDate.ps1 -FolderPath "C:\Photos" -MaxRetries 3 -RetryDelayMs 200

# Pipe into a log file
.\Rename-PhotosByDate.ps1 -FolderPath "C:\Photos" | Tee-Object -FilePath rename_log.txt
```

---

## How It Works

```
For each image file:
│
├─ Try to open image with System.Drawing
│   └─ Read EXIF property 36867 (DateTimeOriginal)
│       ├─ Success → use EXIF date ✅
│       └─ Fail / missing → fall through
│
├─ Fallback: use file.CreationTime
│
├─ Build target name: yyyyMMdd_HHmmss.ext
│   └─ If name exists → append _1, _2, …
│
└─ Rename with retry loop
    ├─ Success → ✔ log
    └─ Locked after MaxRetries → ❌ log
```

---

## Execution Policy

If you receive a script execution error, allow local scripts:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

## License

[MIT](LICENSE)
