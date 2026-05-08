# marker-scan — Marker for scanned PDFs (image-only, no embedded text).
#
# --force_ocr           Run OCR even if the PDF claims to have text.
# --strip_existing_ocr  Remove the existing (often bad) OCR layer first.
#
# If you're not sure whether your PDF is scanned, try marker-fast first.
# If the output is gibberish or empty, switch to this profile.

DESCRIPTION="Marker for scanned PDFs (forces OCR via Surya)."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --force_ocr
  --strip_existing_ocr
)
