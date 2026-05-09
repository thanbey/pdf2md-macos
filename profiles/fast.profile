# fast — PyMuPDF4LLM, no ML, no GPU.
#
# Use when you know the PDF has clean embedded text (papers exported from
# LaTeX, Word docs saved as PDF, web articles printed to PDF). Sub-second
# per page. Quality drops sharply on scans, multi-column, and tables.
#
# If output looks rough, escalate to `auto` (or `quality` for hard docs).

DESCRIPTION="PyMuPDF4LLM, no ML — sub-second/page. Native-text PDFs only."
TOOL=pymupdf
PYMUPDF_ARGS=()
