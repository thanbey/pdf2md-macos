# ADR-0008: Use mktemp for frontmatter temp files

**Date:** 2026-05-08
**Status:** Accepted

## Context

When prepending YAML frontmatter, the script writes to a temp file then replaces the original. The initial implementation used a predictable name (`${md_file}.tmp`), which could collide if multiple conversions run concurrently in a batch.

## Decision

Use `mktemp "${md_file}.XXXXXX"` to generate a unique temp filename with a random suffix.

## Consequences

- Safe for concurrent/parallel batch processing.
- Temp file is created in the same directory as the target, so `mv` is always an atomic rename (same filesystem).
- Negligible overhead.
