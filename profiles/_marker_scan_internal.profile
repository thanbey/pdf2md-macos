# _marker_scan_internal — internal target chosen by `auto` for scanned/mixed PDFs.
# Not user-facing; hidden from `pdf2md list`. Run via `auto` only.

DESCRIPTION="(internal) Marker w/ forced OCR — auto router target for scans."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --force_ocr
  --strip_existing_ocr
)
