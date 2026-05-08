# marker-fast — Marker with default settings, no LLM.
#
# Use this first on any new PDF. It's the fastest path and tells you whether
# you need anything heavier. On Apple Silicon it auto-uses MPS acceleration.
#
# Speed: ~1-2 sec/page on M-series.
# Quality: Good for clean, native-text PDFs.

DESCRIPTION="Marker, no LLM. Fast baseline (~1-2 sec/page on M-series)."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
)
