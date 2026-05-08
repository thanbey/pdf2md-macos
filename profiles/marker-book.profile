# marker-book — Marker tuned for books and long-form prose.
#
# Adds --paginate_output, which inserts a {PAGE_NUMBER} marker between pages.
# Useful for books with index/glossary references that say "see p. 142".
# Also keeps image extraction on (default) so chapter banners/figures end up
# in an images/ subfolder next to the .md.
#
# Use for: textbooks, technical books, novels, that SAP for Retail PDF.

DESCRIPTION="Marker for books — paginated output, keeps images."
TOOL=marker
MARKER_ARGS=(
  --output_format markdown
  --paginate_output
)
