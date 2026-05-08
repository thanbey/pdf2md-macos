# compare — Run BOTH Marker (book settings) and Docling (accurate settings)
# on the same PDF. Output goes to two parallel subdirs so you can diff them
# or eyeball them side-by-side:
#
#   ~/Documents/pdf2md-output/compare/<basename>/marker/
#   ~/Documents/pdf2md-output/compare/<basename>/docling/
#
# Useful when you're not sure which tool wins for a given document type.
# Tip: open both .md files in VS Code and use the diff view.

DESCRIPTION="Run Marker AND Docling on the same file (side-by-side)."
TOOL=both
MARKER_ARGS=(
  --output_format markdown
  --paginate_output
)
DOCLING_ARGS=(
  --to md
  --ocr-engine ocrmac
  --table-mode accurate
)
