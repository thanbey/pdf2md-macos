# ADR-0012: Auto-router profile — analyze PDF, dispatch to internal profile

**Date:** 2026-05-09
**Status:** Accepted

## Context

The `auto` profile (default in v2) needs to pick the right engine for a given PDF without user input. The decision space:

- Native-text PDFs (clean OCR layer): Marker handles short docs fast; Docling handles long docs better
- Scanned PDFs (image-only): Marker with `--force_ocr --strip_existing_ocr`
- Equation-heavy PDFs: olmOCR-2 (best LaTeX reproduction)
- Mixed PDFs: Marker (handles both layers)

Doing this by hand requires understanding the engines. We want it automatic.

## Decision

Introduce a new `TOOL=router` profile type. The dispatcher analyzes the PDF (`analyze_pdf` via the pypdf helper), produces a JSON blob with `text_ratio`, `equation_density`, `total_pages`, and `classification` (`native|scanned|mixed`), then `route_profile` picks one of three internal targets:

| Condition | Target |
|---|---|
| `equation_density > PDF2MD_ROUTER_EQUATION_THRESHOLD` (default 5.0) | `quality` (olmOCR-2) |
| `classification == native && total_pages < 50` | `_marker_fast_internal` |
| `classification == native && total_pages >= 50` | `_docling_fast_internal` |
| else (scanned or mixed) | `_marker_scan_internal` |

Internal profiles are normal `.profile` files but their names start with `_`. `list_profiles` and the Finder picker filter them out so the public surface stays at five profiles.

The routing decision is recorded in `<out>/_meta.json`:

```json
{
  "profile_requested": "auto",
  "profile_dispatched": "_marker_scan_internal",
  "analysis": { "total_pages": 47, "text_ratio": 0.04, "classification": "scanned", ... }
}
```

Thresholds are env-tunable (`PDF2MD_ROUTER_NATIVE_THRESHOLD`, `_SCANNED_THRESHOLD`, `_EQUATION_THRESHOLD`) without editing code.

## Consequences

- Default invocation requires no engine knowledge.
- `_meta.json` makes the routing decision auditable — if someone says "auto picked the wrong thing," the analysis JSON shows why.
- Internal profiles are first-class profile files, so changing the auto behavior for a class of PDFs is a one-file edit, not a code change.
- Cost: ~50-200ms of pypdf analysis up front, before the engine starts.
- Equation detection is a crude regex over the first 5 pages — overshoots can be tuned with `PDF2MD_ROUTER_EQUATION_THRESHOLD`.
- Thresholds are deliberately conservative; users escalating to `quality`/`hybrid`/`best` is the spec'd workflow when auto picks wrong.
