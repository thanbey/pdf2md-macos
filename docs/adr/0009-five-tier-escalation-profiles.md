# ADR-0009: Five-tier escalation profile model (replaces ten-profile menu)

**Date:** 2026-05-09
**Status:** Accepted

## Context

v1 shipped 10 profiles (`marker-fast`, `marker-book`, `marker-scan`, `marker-claude`, `marker-ollama`, `docling-fast`, `docling-accurate`, `docling-vlm`, `compare`, plus an early `olmocr`). Picking between them required understanding the difference between two engines, two LLM backends, and several flag combinations. New users had to read the README to pick anything other than `marker-fast`.

The decision space was actually one-dimensional in practice — every choice was a point on a speed/quality/cost gradient. Modeling it as 10 sibling options hid that structure.

## Decision

Collapse to 5 user-facing profiles ordered along a single axis:

```
fast   →   auto   →   quality   →   hybrid   →   best
no ML       router      olmOCR-2     olmOCR + Claude    Claude every page
```

`auto` is the default. The intended workflow is "run `auto`, escalate to the next tier if the output looks rough." `fast` sits outside the escalation as the explicit "I know it's clean native text" override.

The router (`auto`) dispatches to internal `_*_internal.profile` files (Marker for short native or scanned, Docling for long native, olmOCR-2 for equation-heavy). Internal profiles are filtered out of `pdf2md list` so the public surface stays at 5.

## Consequences

- New users have a smaller decision and an obvious default.
- The escalation model is teachable in two lines: "rough? escalate. critical? escalate."
- Routing logic is now a debuggable function (`route_profile`) rather than a user choice.
- `compare` is gone — the escalation flow is the new comparison mechanism (run two tiers, keep the better output).
- v1 → v2 migration removes the old profile files automatically (see [MIGRATION.md](../../MIGRATION.md)).
