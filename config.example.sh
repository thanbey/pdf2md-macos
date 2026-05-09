# ~/.config/pdf2md-macos/config.sh
# Edit this file. It is sourced by pdf2md before every conversion.

# ---------------------------------------------------------------------------
# Anthropic — used by `best` and `hybrid` (and frontmatter fallback)
# ---------------------------------------------------------------------------
# Get a key from https://console.anthropic.com
# Tip: if you already export ANTHROPIC_API_KEY in your shell rc, leave this blank.
export ANTHROPIC_API_KEY="${ANTHROPIC_API_KEY:-}"

# Which Claude model to use:
# claude-haiku-4-5      — cheapest, very fast, fine for most pages
# claude-sonnet-4-6     — balanced (recommended default)
# claude-opus-4-7       — best quality, most expensive
export PDF2MD_CLAUDE_MODEL="claude-sonnet-4-6"

# ---------------------------------------------------------------------------
# oMLX / olmOCR-2 — used by `quality` and `hybrid`
# ---------------------------------------------------------------------------
# oMLX is an Apple-native MLX-backed model server with an OpenAI-compatible
# API. Faster than Ollama on Apple Silicon for this model.
#
#   brew tap jundot/omlx https://github.com/jundot/omlx
#   brew install omlx
#   brew services start omlx
#   hf download richardyoung/olmOCR-2-7B-1025-MLX-8bit \
#       --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit
#
# Switch to MLX-6bit for tighter memory (~2GB less RAM) or MLX-4bit for
# maximum context room. The on-disk path under ~/.omlx/models/ is what
# oMLX advertises as the model name on /v1/models — keep it in sync with
# PDF2MD_OLMOCR_MODEL below.
export PDF2MD_OLMOCR_SERVER="http://localhost:8000"
# oMLX advertises the model under its leaf directory name on /v1/models —
# downloading to ~/.omlx/models/<author>/<repo> means the served name is
# just <repo>, with no <author>/ prefix. Confirm with:
#   curl -s http://localhost:8000/v1/models | jq '.data[].id'
export PDF2MD_OLMOCR_MODEL="olmOCR-2-7B-1025-MLX-8bit"

# Append host-specific extras to the olmocr CLI:
# export PDF2MD_OLMOCR_EXTRA_ARGS="--max_page_error_rate 0.01"

# Filter out non-English/non-form/non-spam PDFs at olmocr's input stage.
# Off by default — enable only if your batch contains those and you want
# olmocr to drop them.
export PDF2MD_OLMOCR_FILTER="false"

# Idle TTL applied to the model in oMLX so it auto-unloads from RAM after
# this many seconds of inactivity (default 30 min). install.sh applies
# this via oMLX's admin API — requires you to have set an API key in the
# oMLX menubar app first (Settings → Security → API Key). To skip TTL
# (keep model resident), set this to 0.
export PDF2MD_OMLX_TTL_SECONDS="1800"

# ---------------------------------------------------------------------------
# Hybrid profile — cost control
# ---------------------------------------------------------------------------
# Cap the number of pages that hybrid will re-OCR with Claude. Typical PDFs
# trigger 0-3 fallback pages; this is a safety net.
export PDF2MD_FALLBACK_MAX_PAGES="20"

# ---------------------------------------------------------------------------
# Auto router — thresholds (advanced)
# ---------------------------------------------------------------------------
# text_ratio above this → "native" (pick fast lane)
export PDF2MD_ROUTER_NATIVE_THRESHOLD="0.8"
# text_ratio below this → "scanned" (pick OCR lane)
export PDF2MD_ROUTER_SCANNED_THRESHOLD="0.2"
# equation_density above this → escalate to `quality` (olmOCR-2 is best at LaTeX)
export PDF2MD_ROUTER_EQUATION_THRESHOLD="5.0"

# ---------------------------------------------------------------------------
# YAML Frontmatter — auto-generated after each conversion
# ---------------------------------------------------------------------------
# Schema is locked: title, summary, and tags are always required;
# authors, document_type, topics, date are optional. The helper validates
# the YAML before prepending; on validation failure it falls back per
# PDF2MD_FRONTMATTER_BACKEND below.

# Master switch
export PDF2MD_FRONTMATTER="true"

# Backend mode: omlx | claude | omlx_with_claude_fallback
#   omlx                         local only; ~5% may produce malformed YAML
#   claude                       Claude only; best quality, ~$0.001-0.005/doc
#   omlx_with_claude_fallback    local first, Claude on validation failure (recommended)
export PDF2MD_FRONTMATTER_BACKEND="omlx_with_claude_fallback"

# Local model (used when backend is omlx or omlx_with_claude_fallback).
# Default is a small text-only model — frontmatter is a text task; using
# the vision olmOCR-2 model for it is wasteful.
export PDF2MD_FRONTMATTER_SERVER="${PDF2MD_OLMOCR_SERVER:-http://localhost:8000}"
export PDF2MD_FRONTMATTER_MODEL="Qwen3-8B-MLX-4bit"

# Fallback model for the Claude path. Haiku 4.5 is small and cheap and
# more than capable enough for this task.
export PDF2MD_FRONTMATTER_FALLBACK_MODEL="claude-haiku-4-5"

# Skip frontmatter on docs that already have it (start with `---`).
export PDF2MD_FRONTMATTER_SKIP_EXISTING="true"

# Idle TTL for the frontmatter model (in minutes), applied by install.sh
# via oMLX's admin API. Aggressive default since the model is small (~2.5GB)
# and reload cost is low.
export PDF2MD_FRONTMATTER_TTL_MINUTES="15"

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
# Each conversion writes to: $PDF2MD_OUTPUT_DIR/<profile>/<pdf-basename>/
export PDF2MD_OUTPUT_DIR="${HOME}/Documents/Pipelines/pdf2md-output"

# ---------------------------------------------------------------------------
# Migrating from v1
# ---------------------------------------------------------------------------
# v1 used Ollama and exported PDF2MD_OLLAMA_URL. v2 uses oMLX. If you have
# the old variable set, you can either remove it or keep it for unrelated
# uses — pdf2md no longer reads it.
