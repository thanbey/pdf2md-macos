#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pypdf>=4"]
# ///
"""
Analyze a PDF and emit JSON describing it. Used by the `auto` router.

Usage:
    uv run --script analyze_pdf.py /path/to/file.pdf
"""
from __future__ import annotations

import json
import os
import sys

from pypdf import PdfReader


EQUATION_TOKENS = (r"\frac", r"\sum", r"\int", r"\alpha", r"\beta", "$$")


def analyze(pdf_path: str) -> dict:
    reader = PdfReader(pdf_path)
    total_pages = len(reader.pages)
    pages_with_text = sum(
        1 for p in reader.pages if (p.extract_text() or "").strip()
    )
    text_ratio = pages_with_text / total_pages if total_pages else 0.0

    sample = "\n".join((p.extract_text() or "") for p in reader.pages[:5])
    eq_hits = sum(sample.count(tok) for tok in EQUATION_TOKENS)
    equation_density = (eq_hits / max(len(sample), 1)) * 1000

    native_thr = float(os.environ.get("PDF2MD_ROUTER_NATIVE_THRESHOLD", "0.8"))
    scanned_thr = float(os.environ.get("PDF2MD_ROUTER_SCANNED_THRESHOLD", "0.2"))

    if text_ratio > native_thr:
        classification = "native"
    elif text_ratio < scanned_thr:
        classification = "scanned"
    else:
        classification = "mixed"

    return {
        "total_pages": total_pages,
        "pages_with_text": pages_with_text,
        "text_ratio": round(text_ratio, 3),
        "equation_density": round(equation_density, 3),
        "classification": classification,
    }


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("usage: analyze_pdf.py <file.pdf>", file=sys.stderr)
        sys.exit(2)
    print(json.dumps(analyze(sys.argv[1])))
