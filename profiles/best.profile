# best — Marker with Claude as the LLM enhancer on every page.
#
# Marker handles layout/OCR; Claude resolves the ambiguous cases (merged
# tables, weird headers, complex equations, multi-column boundaries).
# Highest quality lane, costs API tokens on every page.
#
# Use for critical documents where quality matters more than $0.50-2 of
# Sonnet usage. Drop PDF2MD_CLAUDE_MODEL to claude-haiku-4-5 to cut cost.
#
# Requires: ANTHROPIC_API_KEY in ~/.config/pdf2md-macos/config.sh

if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  echo "Error: ANTHROPIC_API_KEY is not set." >&2
  echo "Edit ~/.config/pdf2md-macos/config.sh and add your key." >&2
  exit 1
fi

DESCRIPTION="Marker + Claude on every page. Highest quality, costs tokens."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --paginate_output
  --use_llm
  --llm_service marker.services.claude.ClaudeService
  --claude_api_key "${ANTHROPIC_API_KEY}"
  --claude_model_name "${PDF2MD_CLAUDE_MODEL:-claude-sonnet-4-6}"
)
