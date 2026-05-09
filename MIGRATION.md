# Migration: Ollama → oMLX (for pdf2md-macos)

This is a project-scoped migration. Ollama remains installed on your
machine for everything else; pdf2md just stops using it as the OCR
backend and starts using oMLX (which is faster on Apple Silicon).

## Why

| | Ollama (v1) | oMLX (v2) |
|---|---|---|
| Speed | ~10 tok/s | ~13-15 tok/s |
| Per-page time on M3 18GB | 10-15 sec | 5-10 sec |
| Model file size | 8.85 GB (Q8 GGUF) | 8.4 GB (MLX 8-bit) |
| Backend | llama.cpp + Metal | Native MLX |
| OCR-model optimization | none | auto-detected with optimized prompts |
| API surface | OpenAI-compatible /v1 | OpenAI-compatible /v1 (drop-in) |
| Service management | brew services | brew services + menu bar app |

The protocol contract (OpenAI /v1) is identical, so the olmocr CLI's
`--server` flag works against either backend without code changes.
Only the URL and model identifier change.

## Migration steps

### 1. Install oMLX

```bash
brew tap jundot/omlx https://github.com/jundot/omlx
brew install omlx
brew services start omlx
```

Verify it's running:

```bash
curl http://localhost:8000/v1/models
# Should return a JSON list (possibly empty until you pull a model)
```

### 2. Pull the MLX 8-bit olmOCR-2 model

Either via the oMLX admin UI:

```
open http://localhost:8000/admin
# Use the HuggingFace browser to download:
#   richardyoung/olmOCR-2-7B-1025-MLX-8bit
```

Or via CLI:

```bash
hf download \
  richardyoung/olmOCR-2-7B-1025-MLX-8bit \
  --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit
```

Verify:

```bash
curl http://localhost:8000/v1/models | jq '.data[].id'
# Should include "olmOCR-2-7B-1025-MLX-8bit" (oMLX uses the leaf
# directory name, no <author>/ prefix). If you see something different,
# set PDF2MD_OLMOCR_MODEL to that exact value below.
```

### 3. Update your config.sh

Edit `~/.config/pdf2md-macos/config.sh`:

```bash
# Remove (or comment out) the v1 line:
# export PDF2MD_OLLAMA_URL="http://localhost:11434"

# Add v2 lines:
export PDF2MD_OLMOCR_SERVER="http://localhost:8000"
export PDF2MD_OLMOCR_MODEL="olmOCR-2-7B-1025-MLX-8bit"
```

### 4. Replace the profile files

Drop the new `quality.profile` and `hybrid.profile` into:

```
~/.config/pdf2md-macos/profiles/
```

Both files now check for oMLX at startup instead of Ollama, and default
to the MLX 8-bit model. Env vars override defaults if set in config.sh.

### 5. Test on a single PDF

```bash
pdf2md quality some-known-pdf.pdf
```

If oMLX rejects something on first run, the fix goes in
`OLMOCR_EXTRA_ARGS=()` in the profile — no script edits needed.
Common first-run tweaks:

```bash
# If oMLX uses a shorter model identifier than the full HF path
OLMOCR_EXTRA_ARGS=( --model olmocr2-mlx-8bit )

# If 1280-dim images are rejected
OLMOCR_EXTRA_ARGS+=( --target_longest_image_dim 1024 )
```

### 6. (Optional) Stop Ollama if unused

If pdf2md was the only thing using Ollama and you want to free the RAM:

```bash
brew services stop ollama
```

If anything else on your machine uses Ollama (other tools, the
frontmatter feature with PDF2MD_FRONTMATTER_MODEL pointed at it,
experiments with other models), leave it running. oMLX on port 8000
and Ollama on port 11434 don't conflict.

## What didn't change

- `pdf2md` script's dispatch logic (TOOL=olmocr still calls run_olmocr)
- olmocr CLI itself (still does PDF rendering, anchor text, retries)
- The `fast`, `auto`, `best` profiles (no model server dependency)
- `marker-claude` → `best` rename (already covered in v1→v2)
- Output format / structure (.md files in same locations)

## Rollback

If something is broken, revert:

```bash
# Restore v1 config
export PDF2MD_OLLAMA_URL="http://localhost:11434"
unset PDF2MD_OLMOCR_SERVER PDF2MD_OLMOCR_MODEL

# Restore v1 profiles (from your backup or git)
cp ~/v1-backup/profiles/*.profile ~/.config/pdf2md-macos/profiles/

# Make sure Ollama is running
brew services start ollama
```

The migration is fully reversible — no destructive changes to model files
or output directories.

## Validation checklist

Run these before declaring the migration complete:

- [ ] `curl http://localhost:8000/v1/models` returns the olmOCR MLX model
- [ ] `pdf2md quality test.pdf` produces a valid `.md` file
- [ ] Output looks comparable to v1 output on the same test PDF
- [ ] `pdf2md hybrid test.pdf` runs and produces a meta.json showing pages
- [ ] No Ollama-specific errors in any profile output

## Performance baseline

Time a 50-page document on both backends to confirm the speedup:

```bash
# v1 (Ollama, if you still have it set up)
time PDF2MD_OLMOCR_SERVER=http://localhost:11434 \
     PDF2MD_OLMOCR_MODEL=richardyoung/olmocr2:7b-q8 \
     pdf2md quality benchmark-50page.pdf

# v2 (oMLX)
time pdf2md quality benchmark-50page.pdf
```

Expected: v2 is roughly 30% faster end-to-end.
