# ADR-0013: Hybrid profile — olmOCR-2 first, Claude rescues flagged pages

**Date:** 2026-05-09
**Status:** Accepted

## Context

`quality` (olmOCR-2 only) is good but not perfect — it occasionally produces `[unclear]`/`[illegible]` markers, broken table structures, suspiciously short pages, or unicode garbage on hard pages. `best` (Marker + Claude on every page) fixes everything but costs $0.50-$2/document.

For mixed-quality scans the per-page cost distribution is heavily skewed: a handful of pages need expensive intervention, the rest are fine. Spending Claude tokens on pages olmOCR-2 already nailed is wasted.

## Decision

Add a `TOOL=hybrid` two-pass profile:

- **Pass 1**: run olmOCR-2 (via oMLX) over the whole document — same path as `quality`. Per-page Markdown lands in `<workspace>/page_NNN.md`.
- **Detect**: `detect_low_confidence_pages` scans the per-page output for any of:
  - regex match against `CONFIDENCE_TRIGGERS` (default `[unclear]`, `[illegible]`, `broken_table`)
  - page length below `MIN_PAGE_CHARS` (default 100)
  - non-ASCII ratio above `MAX_NON_ASCII_RATIO` (default 0.3)
- **Pass 2**: render each flagged page to PNG (pymupdf), send to Claude vision (`helpers/claude_patch.py`), overwrite the corresponding `page_NNN.md`.
- **Concat**: stitch all per-page MDs into the final `<basename>.md`.
- Record what happened in `<out>/_meta.json`:

  ```json
  { "profile": "hybrid", "olmocr_pages": 47, "claude_fallback_pages": [12, 18, 33, 41], "fallback_cost_estimate_usd": 0.04 }
  ```

Cost is bounded by `FALLBACK_MAX_PAGES` (profile-set, defaults to `PDF2MD_FALLBACK_MAX_PAGES` from config.sh, defaults to 20). All four detection thresholds are also profile/env-tunable so users can tighten/loosen without editing code.

## Consequences

- Typical 100-page mixed scan: 0-3 pages get Claude, costing ~$0.01-0.03 vs ~$1 for `best` — but the Claude'd pages are the ones that matter.
- Quality lands between `quality` and `best`: ~9/10 vs `best`'s 9.5/10.
- The detection heuristics are intentionally simple — easy to inspect (`detect_low_confidence_pages` is one bash function) and tune via env vars.
- `claude_patch.py` is a separate PEP 723 helper (anthropic + pymupdf), so the hybrid logic stays in bash but Claude vision + image rendering live in Python where they belong.
- `_meta.json` makes audit trivial: future "the LLM hallucinated this paragraph" investigations start by checking which pages got Claude vs olmOCR.
- Failure mode: if the heuristics under-detect, hybrid degrades to `quality` quality. If they over-detect, cost climbs but stays bounded by `FALLBACK_MAX_PAGES`.
