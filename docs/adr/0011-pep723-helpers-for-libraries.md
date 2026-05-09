# ADR-0011: PEP 723 inline-deps helper scripts for non-CLI Python libraries

**Date:** 2026-05-09
**Status:** Accepted
**Refines:** [ADR-0001](0001-use-uv-not-brew-for-python-tools.md)

## Context

ADR-0001 chose `uv tool install` for Python dependencies. That works for tools that expose a CLI (`marker_single`, `docling`, `olmocr`) — uv creates an isolated venv and exposes the CLI on PATH.

v2 introduced needs for Python libraries that *don't* expose CLIs:

- `pypdf` — to extract text density and page counts for the auto router
- `pymupdf4llm` — the engine of the `fast` profile
- `pymupdf` — to render PDF pages to PNG for the hybrid profile's Claude fallback
- `anthropic` — the SDK to call Claude vision in the hybrid fallback

`uv tool install pypdf` (etc.) succeeds but exposes nothing useful — there's no CLI to run.

## Decision

For non-CLI library deps, write self-contained Python scripts under `helpers/` with PEP 723 inline metadata declaring deps:

```python
#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pypdf>=4"]
# ///
```

Invoke them from the bash side via `uv run --script <path>`. uv resolves and caches the deps on first use; subsequent runs are instant.

Three helpers ship under `helpers/`:

- `analyze_pdf.py` (pypdf) — used by the router
- `pymupdf_convert.py` (pymupdf4llm) — `fast` engine
- `claude_patch.py` (anthropic + pymupdf) — hybrid Claude fallback

`install.sh` copies them to `~/.local/share/pdf2md-macos/helpers/`.

## Consequences

- Each helper is self-documenting about its dependencies (right at the top of the file).
- No spurious "tool" install for libraries that have nothing to expose.
- uv handles isolation per-script — different helpers can pin different versions of the same lib without conflict.
- First invocation of a helper has a one-time resolve cost (typically 1-3s); subsequent runs are immediate.
- Helpers are runnable directly (`./analyze_pdf.py file.pdf`) thanks to the shebang, useful for debugging.
- ADR-0001 still applies for actual CLIs (`marker-pdf`, `docling-slim`, `olmocr`, `huggingface_hub[cli]`).
