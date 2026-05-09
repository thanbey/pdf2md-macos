# quality — olmOCR-2 via oMLX (Apple MLX). Best free local quality.
#
# olmOCR-2 is Allen AI's PDF→Markdown specialist, fine-tuned from
# Qwen2.5-VL-7B-Instruct on:
#   - 270k PDF pages (papers, scans, legal, brochures)
#   - 20k handwritten/typewritten pages
#   - RL pass with unit-test scoring (model souping across 6 seeds)
#
# Output structure: YAML header + Markdown body + HTML tables + LaTeX
# equations. Most consistent structured output of any local option.
#
# Score: 82.4 on olmOCR-Bench (state-of-the-art among 7B-class open models).
#
# Why oMLX (vs Ollama):
#   - ~30% faster on Apple Silicon (native MLX vs llama.cpp+Metal)
#   - ~5% smaller on disk (MLX 8-bit vs GGUF Q8_0)
#   - Lower memory overhead, leaving more room for context
#   - oMLX auto-detects OCR models with optimized prompts
#   - Same OpenAI-compatible /v1 API, drop-in for olmocr CLI's --server flag
#
# Speed: ~5-10 sec/page on M3 18GB with the 8-bit MLX build.
#
# Setup (one-time):
#   1) Install oMLX:        brew tap jundot/omlx https://github.com/jundot/omlx
#                           brew install omlx
#                           (or download .dmg from https://omlx.ai)
#   2) Start as service:    brew services start omlx
#                           Auto-starts on login, restarts on crash.
#   3) Pull the model:      Open http://localhost:8000/admin and use the
#                           HuggingFace browser to download:
#                             richardyoung/olmOCR-2-7B-1025-MLX-8bit
#                           Or via CLI (oMLX uses the on-disk path as the
#                           model name on /v1/models, so match the dir):
#                             hf download \
#                               richardyoung/olmOCR-2-7B-1025-MLX-8bit \
#                               --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit
#   4) Install olmocr CLI:  uv tool install olmocr
#
# Implementation notes:
#   - olmocr's workspace is a POSITIONAL argument, not a flag. The pdf2md
#     script dispatches it as: `olmocr <workspace> <flags...>`
#   - oMLX exposes /v1/* OpenAI-compatible endpoints. olmocr's --server
#     flag points at any such endpoint, so the integration is identical
#     to the previous Ollama setup — only URL and model name change.
#   - vLLM-specific flags (--gpu-memory-utilization, --max_model_len,
#     --tensor-parallel-size, --port) are ignored when --server is set.
#   - If oMLX rejects the model name format or has a response shape quirk
#     on first run, the fix goes in OLMOCR_EXTRA_ARGS — no script changes.

if ! command -v omlx &> /dev/null; then
  echo "Error: oMLX not installed." >&2
  echo "Install: brew tap jundot/omlx https://github.com/jundot/omlx && brew install omlx" >&2
  echo "Or download from: https://omlx.ai" >&2
  exit 1
fi

if ! curl -s "${PDF2MD_OLMOCR_SERVER:-http://localhost:8000}/v1/models" > /dev/null; then
  echo "Error: oMLX server is not running." >&2
  echo "Start it with: brew services start omlx" >&2
  echo "Or launch the oMLX menu bar app." >&2
  exit 1
fi

DESCRIPTION="olmOCR-2 via oMLX (MLX) — best free local quality, structured output."
TOOL=olmocr

OLMOCR_MODEL="${PDF2MD_OLMOCR_MODEL:-olmOCR-2-7B-1025-MLX-8bit}"
OLMOCR_SERVER="${PDF2MD_OLMOCR_SERVER:-http://localhost:8000}/v1"

# Workspace is a positional arg (not a flag). The pdf2md script creates
# this directory per-document and passes it before the flags.
OLMOCR_WORKSPACE_DIR="_olmocr_workspace"

# Flags passed AFTER the positional workspace
OLMOCR_ARGS=(
  --server "$OLMOCR_SERVER"
  --model "$OLMOCR_MODEL"
  --pages_per_group 100
  --workers 1                          # oMLX continuous batching helps,
                                       # but olmocr's anchor-text prep is
                                       # serial — 1 worker is correct
  --max_page_retries 3                 # Local server can hiccup on dense
                                       # pages; retries handle it
  --target_longest_image_dim 1280      # 1024=fast/loses small text,
                                       # 2048=overkill, 1280=sweet spot
  --guided_decoding                    # Force structured YAML output —
                                       # prevents malformed YAML breaking
                                       # downstream parsing
  --markdown                           # Write per-page .md files
)

# If oMLX has auth enabled, pass the api_key as Bearer to its /v1 endpoint.
# pdf2md auto-loads PDF2MD_OLMOCR_API_KEY from ~/.omlx/settings.json.
if [[ -n "${PDF2MD_OLMOCR_API_KEY:-}" ]]; then
  OLMOCR_ARGS+=( --api_key "${PDF2MD_OLMOCR_API_KEY}" )
fi

# Optional: filter out non-English / form / SEO-spam PDFs.
# OFF by default — most users want every PDF to convert. Turn on only
# if you're processing bulk web-scraped content where filtering is desired.
if [[ "${PDF2MD_OLMOCR_FILTER:-false}" == "true" ]]; then
  OLMOCR_ARGS+=( --apply_filter )
fi

# Escape hatch for olmocr/oMLX compatibility tweaks.
# Examples that have come up in the wild:
#   --target_longest_image_dim 1024    # if oMLX rejects 1280-dim images
#   --max_page_error_rate 0.1          # tolerate more failures per doc
# Set PDF2MD_OLMOCR_EXTRA_ARGS in config.sh to inject without editing here.
# shellcheck disable=SC2206
OLMOCR_EXTRA_ARGS=(${PDF2MD_OLMOCR_EXTRA_ARGS:-})
