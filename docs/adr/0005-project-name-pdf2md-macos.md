# ADR-0005: Name the project pdf2md-macos

**Date:** 2026-05-08
**Status:** Accepted

## Context

The name "pdf2md" is heavily used on GitHub — at least 7 existing repositories use that exact name, most notably opengovsg/pdf2md. Publishing under the same name would make the project hard to find and reference.

This tool is specifically built for macOS on Apple Silicon: it uses MPS acceleration, macOS native OCR (ocrmac), Automator Quick Actions, osascript dialogs, and the `open` command. It is not cross-platform.

Options considered: `pdfmark`, `markpdf`, `docmark`, `markerflow`, `pdf2md-profiles`, `pdf2md-macos`.

## Decision

Name the project `pdf2md-macos`. Keep the CLI command as `pdf2md` for ergonomics — short and easy to type in the terminal.

## Consequences

- Unique and discoverable on GitHub.
- The `-macos` suffix immediately signals platform scope.
- The CLI command (`pdf2md`) stays short; only the project/repo/config use the full name.
- Config lives at `~/.config/pdf2md-macos/` to avoid collisions with other pdf2md tools.
