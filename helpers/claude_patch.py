#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "anthropic>=0.40",
#   "pymupdf>=1.24",
# ]
# ///
"""
Re-OCR specific PDF pages with Claude vision and overwrite olmocr's
per-page markdown files with the result. Used by the `hybrid` profile's
fallback pass.

Usage:
    uv run --script claude_patch.py <file.pdf> <olmocr_workspace> <pages>

    <pages> is a comma-separated list of 1-indexed page numbers, e.g. "12,18,33".

Env:
    ANTHROPIC_API_KEY     required
    PDF2MD_CLAUDE_MODEL   default claude-sonnet-4-6

Writes (overwrites):
    <olmocr_workspace>/page_NNN.md   for each fallback page.
Emits a JSON line on stdout:
    {"patched": [12, 18, 33], "model": "...", "errors": []}
"""
from __future__ import annotations

import base64
import io
import json
import os
import sys
from pathlib import Path

import anthropic
import pymupdf

PROMPT = (
    "You are a PDF page transcription assistant. Convert the page in the "
    "image to clean Markdown. Use HTML for tables and LaTeX for equations. "
    "Preserve the page's reading order. Output ONLY the Markdown — no "
    "commentary, no code fences around the whole response."
)


def render_page_png(pdf_path: str, page_num_1based: int, dpi: int = 200) -> bytes:
    doc = pymupdf.open(pdf_path)
    try:
        page = doc.load_page(page_num_1based - 1)
        pix = page.get_pixmap(dpi=dpi)
        buf = io.BytesIO()
        buf.write(pix.tobytes("png"))
        return buf.getvalue()
    finally:
        doc.close()


def transcribe_page(client: anthropic.Anthropic, model: str, png: bytes) -> str:
    b64 = base64.standard_b64encode(png).decode("ascii")
    msg = client.messages.create(
        model=model,
        max_tokens=4096,
        messages=[{
            "role": "user",
            "content": [
                {
                    "type": "image",
                    "source": {"type": "base64", "media_type": "image/png", "data": b64},
                },
                {"type": "text", "text": PROMPT},
            ],
        }],
    )
    return "".join(block.text for block in msg.content if block.type == "text").strip()


def main(pdf_path: str, workspace: str, pages_csv: str) -> None:
    api_key = os.environ.get("ANTHROPIC_API_KEY")
    if not api_key:
        print("error: ANTHROPIC_API_KEY not set", file=sys.stderr)
        sys.exit(1)

    model = os.environ.get("PDF2MD_CLAUDE_MODEL", "claude-sonnet-4-6")
    pages = [int(p) for p in pages_csv.split(",") if p.strip()]
    ws = Path(workspace)
    ws.mkdir(parents=True, exist_ok=True)
    client = anthropic.Anthropic(api_key=api_key)

    patched, errors = [], []
    for pno in pages:
        try:
            png = render_page_png(pdf_path, pno)
            md = transcribe_page(client, model, png)
            (ws / f"page_{pno:03d}.md").write_text(md, encoding="utf-8")
            patched.append(pno)
        except Exception as exc:  # noqa: BLE001
            errors.append({"page": pno, "error": repr(exc)})

    print(json.dumps({"patched": patched, "model": model, "errors": errors}))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        print("usage: claude_patch.py <file.pdf> <workspace> <page,page,...>", file=sys.stderr)
        sys.exit(2)
    main(sys.argv[1], sys.argv[2], sys.argv[3])
