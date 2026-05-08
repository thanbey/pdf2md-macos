# ADR-0001: Use uv tool install instead of Homebrew for Marker and Docling

**Date:** 2026-05-08
**Status:** Accepted

## Context

Marker and Docling are Python-based tools with large, overlapping dependency trees (PyTorch, transformers, etc.). We needed a way to install them without conflicts.

Options considered:

- **Homebrew** — neither tool is packaged in brew. Even if they were, brew doesn't isolate Python dependencies between packages.
- **pip install** — installs into the global Python environment. Marker and Docling's dependencies would conflict with each other and anything else on the system.
- **uv tool install** — installs each tool into its own isolated virtual environment, with its own copy of dependencies. No conflicts.

## Decision

Use `uv tool install` for both `marker-pdf` and `docling-slim`. Install `uv` itself via brew or its official curl installer.

## Consequences

- Zero dependency conflicts between Marker and Docling.
- Users need `uv` installed first (covered in PREREQS.md).
- Upgrades are simple: `uv tool upgrade marker-pdf` / `uv tool upgrade docling-slim`.
