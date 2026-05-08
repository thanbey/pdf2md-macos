# marker-ollama — Marker + a local Ollama vision model for LLM enhancement.
#
# Free, private, no API tokens. Slower than Claude — especially on the first
# page while Ollama loads the model into memory.
#
# Setup (one-time):
#   1) Install Ollama:  brew install ollama
#   2) Start it:        ollama serve   (or run the Ollama.app)
#   3) Pull a vision model:
#        ollama pull qwen2.5vl:7b      (recommended, ~5GB)
#        ollama pull llama3.2-vision   (alternative, ~7GB)
#
# Change PDF2MD_OLLAMA_MODEL in config.sh to swap models.

DESCRIPTION="Marker + local Ollama vision model (free, private, slower)."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --paginate_output
  --use_llm
  --llm_service marker.services.ollama.OllamaService
  --ollama_base_url "${PDF2MD_OLLAMA_URL:-http://localhost:11434}"
  --ollama_model "${PDF2MD_OLLAMA_MODEL:-qwen2.5vl:7b}"
)
