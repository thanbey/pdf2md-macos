# docling-vlm — Docling with the VLM (vision-language model) pipeline.
#
# Instead of stitching together separate layout/table/OCR models, this runs
# a single end-to-end vision model over each page. Better at unusual layouts
# (newspapers, magazines, ads, brochures, decorative chapter pages with
# overlaid text — like the ones in the SAP for Retail PDF you uploaded).
#
# First run downloads the VLM weights (~3-5GB). Slower than the standard
# pipeline. Use when docling-accurate isn't getting the layout right.

DESCRIPTION="Docling VLM pipeline — for visually complex layouts."
TOOL=docling
DOCLING_ARGS=(
  --to md
  --pipeline vlm
)
