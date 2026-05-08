# marker-claude — Marker with Claude as an LLM-enhancement layer.
#
# What --use_llm does: after Marker's vision models extract structure, the
# LLM gets called for ambiguous cases — merged tables, weird headers, complex
# equations, multi-column boundaries. Output quality goes up noticeably.
#
# Costs API tokens per page. For a 350-page book expect maybe $0.50-$2 with
# Sonnet, less with Haiku. Change PDF2MD_CLAUDE_MODEL in config.sh.
#
# Requires: ANTHROPIC_API_KEY in ~/.config/pdf2md/config.sh

if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  echo "Error: ANTHROPIC_API_KEY is not set." >&2
  echo "Edit ~/.config/pdf2md/config.sh and add your key." >&2
  exit 1
fi

DESCRIPTION="Marker + Claude LLM (best quality, costs API tokens)."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --paginate_output
  --use_llm
  --llm_service marker.services.claude.ClaudeService
  --claude_api_key "${ANTHROPIC_API_KEY}"
  --claude_model_name "${PDF2MD_CLAUDE_MODEL:-claude-sonnet-4-6}"
)
