# ADR-0014: Text-only model + locked schema + validated fallback for YAML frontmatter

**Date:** 2026-05-09
**Status:** Accepted
**Refines:** [ADR-0003](0003-yaml-frontmatter-via-llm.md)

## Context

ADR-0003 introduced LLM-generated YAML frontmatter and let the model
pick fields per document. ADR-0010 swapped Ollama for oMLX as the local
endpoint. After running both for a while, three problems were obvious:

1. **Wrong model class.** v1/v2-pre used `qwen2.5vl:7b` (then olmOCR-2)
   to generate frontmatter — vision models doing a text-only task. Slow
   (5-15s/doc) and wasteful of RAM.
2. **Inconsistent corpus.** Letting the LLM pick fields produced
   document-by-document variation: research papers got `keywords`, book
   chapters got `topics`, manuals got `category`. Hard to query across.
3. **No validation.** Malformed YAML occasionally got prepended,
   breaking downstream parsers (Obsidian, static site generators).

## Decision

Three coupled changes:

- **Model.** Use `Qwen/Qwen3-8B-MLX-4bit` for frontmatter — text-only,
  instruct-tuned, no thinking mode by default. Picked over the smaller
  Qwen3-4B variant because the broader oMLX stack already keeps Qwen3-8B
  warm as the general default LLM, so frontmatter piggybacks on a model
  that's loaded for other tasks anyway. Coexists with olmOCR-2 in oMLX
  without forcing eviction (~13 GB peak when both are loaded).
- **Locked schema.** Required fields are exactly `title`, `summary`,
  `tags`. Optional fields are exactly `authors`, `document_type` (enum:
  paper|book_chapter|report|article|manual|other), `topics`, `date`. The
  prompt declares this list; the validator enforces it. Models don't
  invent new fields.
- **Validated fallback chain.** New `PDF2MD_FRONTMATTER_BACKEND`:
  - `omlx` — local only
  - `claude` — `claude-haiku-4-5` only
  - `omlx_with_claude_fallback` (default) — local first; Claude on
    validation failure (YAML doesn't parse, required field missing,
    wrong type, length out of bounds, fewer than 3 tags)

Implementation moved out of bash into `helpers/generate_frontmatter.py`
(PEP 723: pyyaml + httpx). The bash side is a thin shim that gates on
the master switch and the skip-existing flag, then delegates.

## Consequences

- ~3-5x faster per document on local backend (2.5GB text model vs 8.5GB
  vision model, both running on the same oMLX server).
- Corpus-level consistency: every doc has the same fields, queryable.
- Failed generations no longer corrupt files — validation gate +
  fallback chain means worst case is "no frontmatter prepended, warning
  logged," not "broken YAML at the top of the file."
- Two models loaded during the brief conversion-then-frontmatter window
  (~11 GB peak); 15-min TTL on Qwen3 keeps idle RAM at ~8.5 GB
  (olmOCR-2 only) most of the time.
- Bash bytes deleted: ~90 lines of curl+jq for two backends. Replaced
  by 25 lines of bash shim + a Python helper that's straightforward to
  test, type-check, and extend.
- Cost: typical document with `omlx_with_claude_fallback` is $0
  (Qwen3 succeeds). Outliers cost ~$0.001-0.005 with Haiku.
