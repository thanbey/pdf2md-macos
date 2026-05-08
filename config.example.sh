# ~/.config/pdf2md-macos/config.sh
# Edit this file. It is sourced by pdf2md before every conversion.

# ---------------------------------------------------------------------------
# Anthropic — used by the marker-claude profile
# ---------------------------------------------------------------------------
# Get a key from https://console.anthropic.com
# Tip: if you already export ANTHROPIC_API_KEY in your shell rc, leave this blank.
export ANTHROPIC_API_KEY="${ANTHROPIC_API_KEY:-}"

# Which Claude model Marker should call when --use_llm runs.
# claude-haiku-4-5      — cheapest, very fast, fine for most pages
# claude-sonnet-4-6     — balanced (recommended default)
# claude-opus-4-7       — best quality, most expensive
export PDF2MD_CLAUDE_MODEL="claude-sonnet-4-6"

# ---------------------------------------------------------------------------
# Ollama — used by the marker-ollama profile
# ---------------------------------------------------------------------------
# Run `ollama serve` in another terminal, and pull a vision model first:
#   ollama pull qwen2.5vl:7b
export PDF2MD_OLLAMA_URL="http://localhost:11434"
export PDF2MD_OLLAMA_MODEL="qwen2.5vl:7b"

# ---------------------------------------------------------------------------
# YAML Frontmatter — auto-generated after each conversion
# ---------------------------------------------------------------------------
# Set to "true" to have an LLM read the converted markdown and prepend
# YAML frontmatter (title, summary, tags, etc.). The LLM decides which
# fields suit the document.
#
# Uses Ollama by default. Falls back to Claude API if Ollama isn't running
# and ANTHROPIC_API_KEY is set.
export PDF2MD_FRONTMATTER="true"

# Override which Ollama model generates frontmatter (defaults to a small
# text model if available, otherwise uses PDF2MD_OLLAMA_MODEL).
# A lightweight model like llama3.2:3b works well here — no vision needed.
export PDF2MD_FRONTMATTER_MODEL="${PDF2MD_OLLAMA_MODEL:-qwen2.5vl:7b}"

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
# Each conversion writes to: $PDF2MD_OUTPUT_DIR/<profile>/<pdf-basename>/
export PDF2MD_OUTPUT_DIR="${HOME}/Documents/Pipelines/pdf2md-output"
