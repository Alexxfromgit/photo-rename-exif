# Changelog

All notable changes to this project will be documented here.

## [1.0.0] — 2026-05-10

### Added
- Initial release
- EXIF `DateTimeOriginal` reading via `System.Drawing`
- Fallback to file creation date when EXIF is absent
- Conflict resolution with incrementing `_N` suffix
- Retry loop for locked files (`-MaxRetries`, `-RetryDelayMs`)
- Dry-run support via PowerShell's native `-WhatIf`
- Summary statistics at end of run
- Full parameter support: `-FolderPath`, `-Include`, `-MaxRetries`, `-RetryDelayMs`
- Color-coded console output
