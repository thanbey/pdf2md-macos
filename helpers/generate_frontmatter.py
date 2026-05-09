#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "httpx>=0.27",
#   "pyyaml>=6",
# ]
# ///
"""
Generate YAML frontmatter for a converted markdown file and prepend it
in place. Implements the v2 frontmatter spec: locked schema, three
backend modes, validation with fallback.

Usage:
    uv run --script generate_frontmatter.py <md_file>

Env (set by pdf2md before invocation):
    PDF2MD_FRONTMATTER_BACKEND          omlx | claude | omlx_with_claude_fallback
                                        (default: omlx_with_claude_fallback)
    PDF2MD_FRONTMATTER_SERVER           OpenAI-compatible base URL for local model
                                        (default: http://localhost:8000)
    PDF2MD_FRONTMATTER_MODEL            local model name as oMLX advertises it
                                        (default: Qwen3-8B-MLX-4bit)
    PDF2MD_FRONTMATTER_FALLBACK_MODEL   Claude model for fallback path
                                        (default: claude-haiku-4-5)
    ANTHROPIC_API_KEY                   required iff backend uses Claude
    PDF2MD_OLMOCR_API_KEY               optional bearer for the local server

Exit codes:
    0  frontmatter generated and prepended
    1  generation failed in all configured backends; file left untouched
    2  invalid usage or missing required env
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path
from typing import Any

import httpx
import yaml


PROMPT = """You are a metadata generator. Read the markdown below and emit ONLY a YAML \
frontmatter block — no prose, no code fences, just the YAML.

Required fields (always include):
  title: <string, max 80 chars>
  summary: <string, exactly 1-2 sentences, max 200 chars>
  tags: [tag-one, tag-two, tag-three]    # YAML flow-list, 3-7 short lowercase strings

Optional fields (include only if explicitly supported by the content):
  authors: [Name One, Name Two]          # YAML flow-list of strings
  document_type: <one of: paper | book_chapter | report | article | manual | other>
  topics: [topic-one, topic-two]         # YAML flow-list, 2-5 broader subject areas
  date: <YYYY-MM-DD, only if a date string actually appears in the document; otherwise omit>

Format rules:
- Multi-value fields (tags, authors, topics) MUST be YAML lists, not space-separated strings.
- Do not invent values for optional fields. Omit them if not in the source.
- Output the YAML between --- markers. Nothing else.

Example of valid output for a research paper:
---
title: Sparse Mixture-of-Experts for Document Layout Analysis
summary: Introduces a sparse MoE architecture that improves layout F1 on academic PDFs by 4.2 points. Trained on a 1.2M-page subset of olmOCR-Mix.
tags: [machine-learning, document-ai, layout-analysis, sparse-moe, ocr]
authors: [Jane Doe, Mehmet Singh]
document_type: paper
topics: [computer-vision, information-extraction]
date: 2025-11-14
---

---MARKDOWN---
{markdown}
---END---"""

# Roughly the first 8K tokens — characters, not tokens, for simplicity.
MAX_CONTEXT_CHARS = 32_768

VALID_DOCUMENT_TYPES = {
    "paper", "book_chapter", "report", "article", "manual", "other",
}


def truncate(text: str, limit: int = MAX_CONTEXT_CHARS) -> str:
    return text[:limit]


def extract_yaml_block(raw: str) -> str:
    """Pull the YAML between --- markers, tolerating leading/trailing junk."""
    s = raw.strip()
    # Strip code fences the model sometimes adds despite being told not to.
    if s.startswith("```"):
        s = s.split("\n", 1)[1] if "\n" in s else ""
        if s.endswith("```"):
            s = s[: -len("```")].rstrip()
    # Now expect '---' fences. Find the first and last.
    if "---" in s:
        start = s.find("---")
        end = s.rfind("---")
        if end > start:
            return s[start : end + 3].strip()
    return s


def _coerce_list(value: Any) -> list[Any] | None:
    """Lenient: a YAML list stays a list; a string with whitespace splits."""
    if isinstance(value, list):
        return value
    if isinstance(value, str):
        parts = [p.strip().strip(",") for p in value.split() if p.strip()]
        if len(parts) >= 2:
            return parts
    return None


def validate_frontmatter(yaml_text: str) -> tuple[bool, str, dict[str, Any] | None]:
    """Return (ok, reason, normalized_dict). ok=True means safe to prepend.

    Normalizes the parsed dict by coercing string-emitted-as-list fields
    (tags/authors/topics) into actual lists when the model returned a
    space-separated string.
    """
    block = extract_yaml_block(yaml_text)
    if not block:
        return False, "no yaml block found", None
    inner = block.strip()
    if inner.startswith("---"):
        inner = inner[3:].lstrip("\n")
    if inner.endswith("---"):
        inner = inner[:-3].rstrip()

    try:
        parsed = yaml.safe_load(inner)
    except yaml.YAMLError as exc:
        return False, f"yaml parse: {exc}", None

    if not isinstance(parsed, dict):
        return False, "top-level not a mapping", None

    for k in ("title", "summary", "tags"):
        if k not in parsed:
            return False, f"missing required field: {k}", None

    # Coerce list-shaped fields the model may have emitted as strings.
    for field in ("tags", "authors", "topics"):
        if field in parsed:
            coerced = _coerce_list(parsed[field])
            if coerced is not None:
                parsed[field] = coerced

    title, summary, tags = parsed["title"], parsed["summary"], parsed["tags"]
    if not isinstance(title, str) or not title.strip():
        return False, "title not a non-empty string", None
    if not isinstance(summary, str) or not summary.strip():
        return False, "summary not a non-empty string", None
    if not isinstance(tags, list) or len(tags) < 3:
        return False, "tags must be a list with >= 3 entries", None
    if not all(isinstance(t, str) for t in tags):
        return False, "tags must all be strings", None

    if len(title) > 120:
        return False, f"title too long ({len(title)})", None
    if len(summary) > 300:
        return False, f"summary too long ({len(summary)})", None

    if "document_type" in parsed:
        if parsed["document_type"] not in VALID_DOCUMENT_TYPES:
            return False, f"document_type {parsed['document_type']!r} not in allowed set", None

    return True, "ok", parsed


def call_omlx(content: str) -> tuple[str | None, str]:
    """Call the local OpenAI-compatible endpoint. Returns (text, error)."""
    base = os.environ.get("PDF2MD_FRONTMATTER_SERVER", "http://localhost:8000").rstrip("/")
    model = os.environ.get("PDF2MD_FRONTMATTER_MODEL", "Qwen3-8B-MLX-4bit")
    api_key = os.environ.get("PDF2MD_OLMOCR_API_KEY", "")
    payload = {
        "model": model,
        "max_tokens": 1024,
        "temperature": 0.2,
        "messages": [{"role": "user", "content": PROMPT.format(markdown=content)}],
    }
    headers = {"Content-Type": "application/json"}
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"
    try:
        with httpx.Client(timeout=120.0) as client:
            r = client.post(f"{base}/v1/chat/completions", json=payload, headers=headers)
            r.raise_for_status()
            data = r.json()
            text = data["choices"][0]["message"]["content"]
            return text, ""
    except (httpx.HTTPError, KeyError, IndexError) as exc:
        return None, f"oMLX call failed: {exc}"


def call_claude(content: str) -> tuple[str | None, str]:
    api_key = os.environ.get("ANTHROPIC_API_KEY", "")
    if not api_key:
        return None, "ANTHROPIC_API_KEY not set"
    model = os.environ.get("PDF2MD_FRONTMATTER_FALLBACK_MODEL", "claude-haiku-4-5")
    payload = {
        "model": model,
        "max_tokens": 1024,
        "messages": [{"role": "user", "content": PROMPT.format(markdown=content)}],
    }
    headers = {
        "Content-Type": "application/json",
        "x-api-key": api_key,
        "anthropic-version": "2023-06-01",
    }
    try:
        with httpx.Client(timeout=120.0) as client:
            r = client.post("https://api.anthropic.com/v1/messages", json=payload, headers=headers)
            r.raise_for_status()
            data = r.json()
            text = "".join(b["text"] for b in data["content"] if b.get("type") == "text")
            return text, ""
    except (httpx.HTTPError, KeyError) as exc:
        return None, f"Claude call failed: {exc}"


def prepend_to_file(md_file: Path, yaml_block: str) -> None:
    body = md_file.read_text(encoding="utf-8")
    block = yaml_block.strip()
    if not block.startswith("---"):
        block = f"---\n{block}"
    if not block.endswith("---"):
        block = f"{block}\n---"
    md_file.write_text(f"{block}\n\n{body}", encoding="utf-8")


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: generate_frontmatter.py <md_file>", file=sys.stderr)
        return 2

    md_file = Path(sys.argv[1])
    if not md_file.is_file():
        print(f"error: {md_file} not found", file=sys.stderr)
        return 2

    backend = os.environ.get("PDF2MD_FRONTMATTER_BACKEND", "omlx_with_claude_fallback").strip()
    if backend not in {"omlx", "claude", "omlx_with_claude_fallback"}:
        print(f"error: PDF2MD_FRONTMATTER_BACKEND={backend!r} invalid", file=sys.stderr)
        return 2

    content = truncate(md_file.read_text(encoding="utf-8"))

    attempts: list[tuple[str, callable]] = []
    if backend in {"omlx", "omlx_with_claude_fallback"}:
        attempts.append(("oMLX", call_omlx))
    if backend in {"claude", "omlx_with_claude_fallback"}:
        attempts.append(("Claude", call_claude))

    for label, fn in attempts:
        text, err = fn(content)
        if text is None:
            print(f"→ {label} backend errored: {err}", file=sys.stderr)
            continue
        ok, reason, normalized = validate_frontmatter(text)
        if ok:
            # Re-serialize the normalized dict so any coerced fields
            # (string→list) end up in canonical YAML list syntax.
            yaml_body = yaml.safe_dump(normalized, sort_keys=False, allow_unicode=True).rstrip()
            prepend_to_file(md_file, yaml_body)
            print(f"→ Frontmatter via {label}: prepended.")
            return 0
        else:
            print(f"→ {label} output failed validation ({reason}); trying next backend.", file=sys.stderr)

    print(f"→ Frontmatter generation failed in all backends; left {md_file} untouched.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
