# ADR-0004: Prefer Ollama over Claude API for frontmatter generation

**Date:** 2026-05-08
**Status:** Superseded by [ADR-0010](0010-omlx-over-ollama.md) (2026-05-09)

## Context

The YAML frontmatter feature needs an LLM. Two are available: Ollama (local, free) and Claude (API, costs tokens). We needed to decide the priority order.

## Decision

Try Ollama first by checking if the server is reachable (`curl -sf /api/tags`). Fall back to Claude API only if Ollama isn't running and `ANTHROPIC_API_KEY` is set. If neither is available, skip frontmatter silently.

## Consequences

- Users who have Ollama running get frontmatter for free with no configuration.
- No accidental API charges — Claude is never called unless Ollama is genuinely unavailable.
- Users without either LLM still get their conversion; frontmatter is gracefully skipped.
- The frontmatter model is configurable via `PDF2MD_FRONTMATTER_MODEL` in config.sh.
