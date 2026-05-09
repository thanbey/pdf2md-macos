# auto — analyze the PDF and dispatch to the best engine.
#
# Default profile. Inspects text density and equation density, then picks:
#   - olmOCR-2 (`quality`) if the doc is equation-heavy
#   - Marker (default) if scanned/mixed
#   - Marker for short native PDFs, Docling for long native PDFs
#
# The chosen route is recorded in <out>/_meta.json so you can see what ran.
# If you want to override the heuristic, call the underlying profile directly
# (`fast`, `quality`, `hybrid`, `best`).

DESCRIPTION="Router — analyze the PDF and dispatch to the best engine."
TOOL=router
