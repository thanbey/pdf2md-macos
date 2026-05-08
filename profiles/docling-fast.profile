# docling-fast — Docling with the default (standard) pipeline.
#
# --to md            Output markdown (vs. json/html/text).
# --ocr-engine ocrmac  Use macOS's native Vision framework for OCR.
#                       Faster than easyocr/tesseract and zero install.
#                       Apple Silicon only — works perfectly for you.
#
# Docling's default pipeline = layout model + table-structure model + OCR
# only on pages that need it. Good baseline.

DESCRIPTION="Docling default pipeline with macOS native OCR. Fast."
TOOL=docling
DOCLING_ARGS=(
  --to md
  --ocr-engine ocrmac
)
