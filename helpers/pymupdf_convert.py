#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pymupdf4llm>=0.0.17"]
# ///
"""
Convert a single PDF to Markdown using PyMuPDF4LLM. No ML, no GPU, fastest path.

Usage:
    uv run --script pymupdf_convert.py <file.pdf> <out_dir>

Writes <out_dir>/<basename>.md.
"""
from __future__ import annotations

import sys
from pathlib import Path

import pymupdf4llm


def main(pdf_path: str, out_dir: str) -> None:
    pdf = Path(pdf_path)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    md = pymupdf4llm.to_markdown(str(pdf))
    target = out / f"{pdf.stem}.md"
    target.write_text(md, encoding="utf-8")
    print(f"wrote {target}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("usage: pymupdf_convert.py <file.pdf> <out_dir>", file=sys.stderr)
        sys.exit(2)
    main(sys.argv[1], sys.argv[2])
