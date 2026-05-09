# _docling_fast_internal — internal target chosen by `auto` for long native PDFs.
# Not user-facing; hidden from `pdf2md list`. Run via `auto` only.

DESCRIPTION="(internal) Docling w/ macOS OCR — auto router target for long native PDFs."
TOOL=docling
DOCLING_ARGS=(
  --to md
  --ocr-engine ocrmac
)
