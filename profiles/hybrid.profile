# hybrid — olmOCR-2 (via oMLX) first pass, Claude fallback on
# low-confidence pages.
#
# Best ROI of any profile. Two-pass strategy:
#
#   Pass 1: olmOCR-2 (8-bit MLX) processes the entire document locally
#           via oMLX (free, private, fast on Apple Silicon).
#   Pass 2: Pages flagged as low-confidence are re-processed with Claude,
#           and the merged output is written to the final markdown.
#
# Confidence triggers (any one fires the fallback):
#   - "[unclear]" / "[illegible]" markers in olmOCR output
#   - Detected broken table structures
#   - Page text under 100 characters (likely failed extraction)
#   - High non-ASCII ratio (>30%) — suggests garbage characters
#
# Cost control: FALLBACK_MAX_PAGES caps Claude calls per document.
# A typical 100-page mixed-quality scan: ~10-20 pages get fallback,
# costing roughly $0.05-$0.20 with Sonnet. Compare to running `best` on
# the whole doc which would cost $0.50-$2 for the same 100 pages.
#
# Output meta.json lists which pages got the Claude fallback so you can
# audit accuracy on those specifically.
#
# Implementation note: shares all olmocr flag conventions with quality.profile.
# olmocr's workspace is positional, not a flag. vLLM-specific flags are
# ignored when --server points to oMLX.
#
# Requires:
#   - oMLX running with richardyoung/olmOCR-2-7B-1025-MLX-8bit pulled
#   - ANTHROPIC_API_KEY set in ~/.config/pdf2md-macos/config.sh

if ! command -v omlx &> /dev/null; then
  echo "Error: oMLX not installed." >&2
  echo "Install: brew tap jundot/omlx https://github.com/jundot/omlx && brew install omlx" >&2
  exit 1
fi

if ! curl -s "${PDF2MD_OLMOCR_SERVER:-http://localhost:8000}/v1/models" > /dev/null; then
  echo "Error: oMLX server is not running." >&2
  echo "Start it with: brew services start omlx" >&2
  exit 1
fi

if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  echo "Error: ANTHROPIC_API_KEY is not set." >&2
  echo "Edit ~/.config/pdf2md-macos/config.sh and add your key." >&2
  echo "(Or run profile 'quality' for olmOCR-only with no API needed.)" >&2
  exit 1
fi

DESCRIPTION="olmOCR-2 (oMLX) + Claude fallback on low-confidence pages (best ROI)."
TOOL=hybrid

# ─── Pass 1: olmOCR-2 via oMLX ──────────────────────────────────────
PRIMARY=olmocr
OLMOCR_MODEL="${PDF2MD_OLMOCR_MODEL:-olmOCR-2-7B-1025-MLX-8bit}"
OLMOCR_SERVER="${PDF2MD_OLMOCR_SERVER:-http://localhost:8000}/v1"

# Workspace is a positional arg (not a flag). pdf2md creates this per-doc
# and passes it before the flags.
OLMOCR_WORKSPACE_DIR="_olmocr_workspace"

OLMOCR_ARGS=(
  --server "$OLMOCR_SERVER"
  --model "$OLMOCR_MODEL"
  --pages_per_group 100
  --workers 1
  --max_page_retries 3
  --target_longest_image_dim 1280
  --guided_decoding
  --markdown
)

if [[ -n "${PDF2MD_OLMOCR_API_KEY:-}" ]]; then
  OLMOCR_ARGS+=( --api_key "${PDF2MD_OLMOCR_API_KEY}" )
fi

if [[ "${PDF2MD_OLMOCR_FILTER:-false}" == "true" ]]; then
  OLMOCR_ARGS+=( --apply_filter )
fi

# shellcheck disable=SC2206
OLMOCR_EXTRA_ARGS=(${PDF2MD_OLMOCR_EXTRA_ARGS:-})

# ─── Pass 2: Claude fallback ───────────────────────────────────────
FALLBACK=claude
ANTHROPIC_MODEL="${PDF2MD_CLAUDE_MODEL:-claude-sonnet-4-6}"

# Confidence detection: any matching trigger flags the page for fallback.
# These are read by detect_low_confidence_pages in the pdf2md script.
CONFIDENCE_TRIGGERS=(
  "\\[unclear\\]"
  "\\[illegible\\]"
  "broken_table"
)
MIN_PAGE_CHARS=100
MAX_NON_ASCII_RATIO=0.3

# Cost control: cap Claude calls per document.
# PDF2MD_FALLBACK_MAX_PAGES in config.sh acts as a global override.
FALLBACK_MAX_PAGES="${PDF2MD_FALLBACK_MAX_PAGES:-20}"
