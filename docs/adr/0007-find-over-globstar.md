# ADR-0007: Use find instead of globstar for nested markdown discovery

**Date:** 2026-05-08
**Status:** Accepted

## Context

The `add_frontmatter_to_output` function needs to find all `.md` files in an output directory, including subdirectories (the `compare` profile writes to `marker/` and `docling/` subdirs).

The original implementation used `"$out_dir"/**/*.md`, which requires `shopt -s globstar` in bash. Without it, `**` is treated as a regular `*` and only matches one level deep — silently missing nested files.

## Decision

Replace the glob with `find "$out_dir" -name '*.md' -print0` piped to a `while read` loop. This handles arbitrary nesting and filenames with spaces or special characters.

## Consequences

- Works without `shopt -s globstar`.
- Handles any directory depth.
- Null-delimited (`-print0` / `read -d ''`) is safe for all filenames.
- Slightly more verbose than a glob, but correct by default.
