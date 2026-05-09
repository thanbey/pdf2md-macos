# ADR-0010: oMLX over Ollama as the local model server

**Date:** 2026-05-09
**Status:** Accepted
**Supersedes:** [ADR-0004](0004-ollama-first-claude-fallback.md)

## Context

The `quality` and `hybrid` profiles need a local OpenAI-compatible model server to drive olmOCR-2 via the `olmocr --server` flag. The frontmatter feature also needs a local LLM endpoint.

v1 used Ollama (port 11434) for all of the above. Ollama works on Apple Silicon via llama.cpp + Metal, but for olmOCR-2 specifically:

- ~10 tok/s (vs ~13-15 tok/s on oMLX)
- Per-page time on M3 18GB: 10-15s (vs 5-10s on oMLX)
- 8.85 GB Q8 GGUF on disk (vs 8.4 GB MLX 8-bit)
- Generic chat-tuned prompts (vs OCR-specialized templating)

oMLX is a native Apple-MLX-backed model server with a drop-in OpenAI-compatible `/v1/*` API. Same protocol contract as Ollama; different backend.

## Decision

Use oMLX (port 8000) as the local model server for `quality`, `hybrid`, and the frontmatter feature. Ship `brew install jundot/tap/omlx` + `brew services start omlx` + the MLX-8bit model download in `install.sh`.

The frontmatter code path now talks `/v1/chat/completions` instead of Ollama's native `/api/generate`, which means it works against either backend — users who want Ollama for frontmatter (e.g. with a small text model like `llama3.2:3b`) can set `PDF2MD_FRONTMATTER_URL=http://localhost:11434` and `PDF2MD_FRONTMATTER_MODEL=...` to opt back in. Ollama is no longer a project dependency, just an optional escape hatch.

## Consequences

- ~30% faster per page in the `quality` and `hybrid` profiles on Apple Silicon.
- Ollama is no longer required by the project. Users who had `PDF2MD_OLLAMA_URL` set can remove it; pdf2md no longer reads it.
- One protocol (OpenAI `/v1/chat/completions`) covers both backends, simplifying the frontmatter code path.
- Ports 8000 (oMLX) and 11434 (Ollama) don't conflict — users running both for unrelated reasons aren't disrupted.
- ADR-0004's "try Ollama first" priority is no longer accurate — it's been replaced with "try local OpenAI endpoint (oMLX by default), fall back to Claude."
- Preflight checks in `quality.profile` / `hybrid.profile` fail loudly if oMLX isn't reachable, so misconfiguration surfaces before olmocr starts.
