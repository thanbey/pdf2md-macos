# ADR-0003: Auto-generate YAML frontmatter using an LLM

**Date:** 2026-05-08
**Status:** Accepted

## Context

Converted markdown files lack metadata. Adding YAML frontmatter (title, summary, tags, etc.) makes them more useful for static site generators, Obsidian, search indexing, and downstream LLM pipelines.

Options considered:

- **Fixed fields extracted mechanically** — pull title from first heading, filename for source, timestamp for date. Simple but shallow.
- **LLM reads the document and generates appropriate fields** — the LLM decides which fields suit the document type. A research paper gets authors, abstract, keywords; a book chapter gets chapter number, book title, topics.

## Decision

Use an LLM to read the first ~4000 characters of the converted markdown and generate YAML frontmatter with document-appropriate fields. Always include at least title, summary, and tags. Let the LLM add other fields as it sees fit.

## Consequences

- Frontmatter is richer and adapts to document type without maintaining a schema per type.
- Requires either Ollama running locally or a Claude API key.
- Adds processing time per conversion (~5-15 seconds depending on model).
- LLM output may occasionally be inconsistent — mitigated by validation before prepending.
