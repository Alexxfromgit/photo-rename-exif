# Contributing

Thank you for your interest in contributing!

## Reporting Issues

- Search existing issues before opening a new one
- Include your PowerShell version (`$PSVersionTable`) and Windows version
- Paste the exact error message and a sample of the affected filenames (redacted if needed)

## Submitting Changes

1. Fork the repository
2. Create a branch: `git checkout -b feature/your-idea`
3. Make your changes
4. Test with `-WhatIf` first, then on a copy of real photos
5. Open a pull request with a clear description

## Code Style

- Follow existing naming and formatting conventions
- Keep parameters backward-compatible
- Add new parameters as optional with sensible defaults
- Update the README and CHANGELOG for any user-facing change

## Ideas Welcome

- Support for additional EXIF tags (GPS, camera model subfolder, etc.)
- Recursive folder processing
- Undo / restore-original-names log
- Cross-platform (Linux/macOS) support via `ImageSharp`
