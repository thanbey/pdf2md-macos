# docling-accurate — Docling with accurate tables and content enrichments.
#
# --table-mode accurate   Use the heavier (slower) table structure model.
#                         Worth it if your doc has complex tables.
# --enrich-code           Detect and tag code blocks.
# --enrich-formula        Detect and convert math formulas to LaTeX.
#
# Slower than docling-fast, noticeably better on documents with tables
# or technical/scientific content.

DESCRIPTION="Docling with accurate tables + code/formula enrichment."
TOOL=docling
DOCLING_ARGS=(
  --to md
  --ocr-engine ocrmac
  --table-mode accurate
  --enrich-code
  --enrich-formula
)
