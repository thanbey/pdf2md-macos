# pdf2md-macos — five-tier PDF→Markdown for Apple Silicon

A profile-based wrapper that lets you escalate along a single
speed → quality → cost axis:

```
fast   →   auto   →   quality   →   hybrid   →   best
 ▲                                                  ▲
 │                                                  │
no ML                                          full Claude
PyMuPDF                                        on every page
```

| Profile   | Engine                                | Speed (per page) | Quality | API cost |
|-----------|---------------------------------------|------------------|---------|----------|
| `fast`    | PyMuPDF4LLM (no ML)                   | <1s              | 5/10    | none     |
| `auto`    | Router → Marker or Docling            | 1-5s             | 6-8/10  | none     |
| `quality` | olmOCR-2 8-bit MLX via oMLX           | 5-10s            | 8.5/10  | none     |
| `hybrid`  | olmOCR-2 (oMLX) + Claude on flagged pages | 7-15s avg    | 9/10    | low      |
| `best`    | Marker + Claude on every page         | 15-30s           | 9.5/10  | full     |

## Escalation flow

```
pdf2md auto some.pdf            # default — handles ~80% of cases
  ↓ output looks rough?
pdf2md quality some.pdf         # olmOCR-2 on the whole doc
  ↓ still rough on some pages?
pdf2md hybrid some.pdf          # Claude cleans up flagged pages only
  ↓ critical document?
pdf2md best some.pdf            # Claude on every page
```

`fast` sits outside the escalation — use it when you know the PDF is
clean native text and don't want to spin up any ML.

## Picker table

| If you want…                                                  | Use         |
|---------------------------------------------------------------|-------------|
| Speed above all, native PDFs only                             | `fast`      |
| Sensible default, don't make me think                         | `auto`      |
| Best free quality (hard scans, academic, equation-heavy)      | `quality`   |
| Near-best quality with cost control                           | `hybrid`    |
| Maximum quality, willing to pay full token cost               | `best`      |

## What's in here

```
pdf2md-macos/
├── install.sh                  ← run this once
├── pdf2md                      ← main CLI, installed to ~/bin/
├── pdf2md-finder.sh            ← Automator Quick Action handler
├── pdf2md.workflow/            ← Finder Quick Action (auto-installed)
├── config.example.sh           ← seeds ~/.config/pdf2md-macos/config.sh
├── helpers/
│   ├── analyze_pdf.py            ← used by `auto`'s router (pypdf)
│   ├── pymupdf_convert.py        ← `fast` engine (pymupdf4llm)
│   ├── claude_patch.py           ← `hybrid` Claude fallback (anthropic + pymupdf)
│   ├── generate_frontmatter.py   ← YAML frontmatter, locked schema (yaml + httpx)
│   └── setup_omlx_ttl.py         ← apply per-model idle TTL via oMLX admin API
├── profiles/
│   ├── fast.profile
│   ├── auto.profile
│   ├── quality.profile
│   ├── hybrid.profile
│   ├── best.profile
│   └── _*_internal.profile     ← targets the router dispatches to
├── PREREQS.md
└── README.md
```

## Install

See [PREREQS.md](PREREQS.md) for the one-time setup. Then:

```bash
cd pdf2md-macos
bash install.sh
```

What it does:

1. Installs `uv` if missing.
2. Installs `marker-pdf`, `docling-slim`, and `olmocr` via `uv tool` (each in its own env).
3. Copies the helper Python scripts to `~/.local/share/pdf2md-macos/helpers/`. Their deps (`pypdf`, `pymupdf4llm`, `pymupdf`, `anthropic`) are declared inline (PEP 723) and resolved by `uv run --script` on first use.
4. Removes any v1 profiles still lying in `~/.config/pdf2md-macos/profiles/` and copies the v2 ones in their place.
5. Copies `pdf2md` to `~/bin/` and seeds `~/.config/pdf2md-macos/config.sh`.

If `~/bin` isn't on your PATH, add to `~/.zshrc`:

```bash
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
```

**First conversions are slow.** Marker downloads ~2GB of Surya models on
first run. Docling downloads its layout model (~500MB). oMLX loads
olmOCR-2 into memory on its first request. After that, conversions are
quick.

## Configure

Edit `~/.config/pdf2md-macos/config.sh`:

- `ANTHROPIC_API_KEY` — needed for `best` and `hybrid`.
- `PDF2MD_CLAUDE_MODEL` — defaults to `claude-sonnet-4-6`.
- `PDF2MD_OLMOCR_SERVER` — defaults to `http://localhost:8000` (oMLX).
- `PDF2MD_OLMOCR_MODEL` — defaults to `olmOCR-2-7B-1025-MLX-8bit` (the name oMLX advertises on `/v1/models`; verify with `curl -s http://localhost:8000/v1/models | jq '.data[].id'`).
- `PDF2MD_OLMOCR_FILTER` — set to `true` to enable olmocr's English/non-spam filter.
- `PDF2MD_OMLX_TTL_SECONDS` — idle TTL applied by `install.sh` so oMLX auto-unloads the model after N seconds of inactivity (default 1800 = 30 min, set 0 to keep resident). Requires oMLX to have an `api_key` set via the menubar app.
- `PDF2MD_FALLBACK_MAX_PAGES` — caps `hybrid`'s Claude pages (default 20).
- `PDF2MD_OUTPUT_DIR` — defaults to `~/Documents/Pipelines/pdf2md-output`.
- Auto-router thresholds: `PDF2MD_ROUTER_NATIVE_THRESHOLD`, `PDF2MD_ROUTER_SCANNED_THRESHOLD`, `PDF2MD_ROUTER_EQUATION_THRESHOLD`.

## Usage

```bash
pdf2md list                         # show user-facing profiles
pdf2md show quality                 # see what a profile does
pdf2md help marker                  # show marker_single's actual flags
pdf2md help docling                 # show docling's actual flags
pdf2md help olmocr                  # show olmocr's actual flags

pdf2md auto some.pdf                # default
pdf2md quality some.pdf             # escalate
pdf2md hybrid some.pdf              # escalate further

pdf2md open quality some.pdf        # open the output folder in Finder
```

Output structure:

```
~/Documents/Pipelines/pdf2md-output/
└── <profile-name>/
    └── <pdf-basename>/
        ├── <basename>.md
        ├── _meta.json              (auto: routing decision; hybrid: fallback list)
        └── images/                 (when applicable)
```

For `auto`, `_meta.json` records the routing decision:

```json
{
  "profile_requested": "auto",
  "profile_dispatched": "_marker_scan_internal",
  "analysis": {
    "total_pages": 47,
    "text_ratio": 0.04,
    "classification": "scanned",
    "equation_density": 0.2
  }
}
```

For `hybrid`, it lists the fallback pages and a rough cost estimate:

```json
{
  "profile": "hybrid",
  "olmocr_pages": 47,
  "claude_fallback_pages": [12, 18, 33, 41],
  "fallback_cost_estimate_usd": 0.04
}
```

## Migration from v1 (10 profiles → 5)

| v1 profile         | v2 equivalent           | Notes                                 |
|--------------------|-------------------------|---------------------------------------|
| `marker-fast`      | `auto` (auto-detected)  | Router picks Marker for short native  |
| `marker-book`      | `auto` or `quality`     | `--paginate_output` rolled into auto  |
| `marker-scan`      | `auto` (auto-detected)  | Router picks Marker for scanned       |
| `marker-claude`    | `best`                  | Renamed                               |
| `marker-ollama`    | dropped                 | `quality` (olmOCR-2 + oMLX) is strictly better |
| `docling-fast`     | `auto` (auto-detected)  | Router picks Docling for long native  |
| `docling-accurate` | `auto`                  | Router enables accurate tables        |
| `docling-vlm`      | dropped                 | Edge case → `quality` or `best`       |
| `compare`          | dropped                 | Replaced by the escalation flow       |
| _(none)_           | `fast`                  | New: PyMuPDF zero-ML lane             |
| _(none)_           | `quality`               | New: olmOCR-2                         |
| _(none)_           | `hybrid`                | New: olmOCR + Claude fallback         |

`install.sh` removes the v1 profile files automatically. For the
Ollama→oMLX backend swap step-by-step (including how to roll back), see
[MIGRATION.md](MIGRATION.md).

## Batch processing

```bash
for f in ~/Documents/pdfs/*.pdf; do pdf2md auto "$f"; done

find ~/Documents/pdfs -name '*.pdf' -exec pdf2md auto {} \;
```

## Adding your own profile

Drop a file in `~/.config/pdf2md-macos/profiles/`. Format:

```bash
# my-custom.profile
DESCRIPTION="What it does, shown in `pdf2md list`"
TOOL=marker                          # marker | docling | both | pymupdf | router | olmocr | hybrid
MARKER_ARGS=(
  --output_format markdown
  --page_range "10-50"               # only convert pages 10-50
  --disable_image_extraction         # skip images entirely
)
```

Profiles whose name starts with `_` are hidden from `pdf2md list` (used
by the router internally).

## Finder Quick Action

`install.sh` copies `pdf2md.workflow` to `~/Library/Services/`. After
that, right-click any PDF in Finder → **Quick Actions** → **pdf2md**,
pick a profile, and you'll get a notification when it finishes plus the
output folder opens automatically. Multi-select works too.

## YAML frontmatter

When `PDF2MD_FRONTMATTER="true"`, every converted `.md` gets YAML
frontmatter prepended. The schema is **locked** — every document gets the
same shape so your corpus stays consistent:

```yaml
title:    <required, max 80 chars>
summary:  <required, 1-2 sentences, max 200 chars>
tags:     <required, 3-7 lowercase strings>
authors:  <optional, list of strings>
document_type:  <optional: paper|book_chapter|report|article|manual|other>
topics:   <optional, 2-5 broader subject areas>
date:     <optional, YYYY-MM-DD if explicit in document>
```

Three backend modes via `PDF2MD_FRONTMATTER_BACKEND`:

| Mode | Behavior |
|---|---|
| `omlx` | Local only — Qwen3-8B on oMLX. ~5% may produce malformed YAML you accept or fix. |
| `claude` | API only — claude-haiku-4-5 by default. ~$0.001-0.005 per doc. |
| `omlx_with_claude_fallback` ⭐ | Default. Local first; Claude rescues anything that fails YAML validation. |

The frontmatter generator (`helpers/generate_frontmatter.py`) parses the
YAML, type-checks each field, range-checks lengths, and only prepends if
valid. Failed local generations trigger the Claude fallback (in mixed
mode); failed Claude generations leave the file untouched and log a
warning — the conversion itself never fails because of frontmatter.

Files that already start with `---` are skipped on re-runs unless you
set `PDF2MD_FRONTMATTER_SKIP_EXISTING="false"`.

The frontmatter model uses ~2.5GB and gets a 15-min idle TTL by default
(separate from olmOCR-2's 30-min TTL). Tune via
`PDF2MD_FRONTMATTER_TTL_MINUTES` in `config.sh`.

## Troubleshooting

**`pdf2md: command not found`**
~/bin isn't on your PATH. Add the export line above to ~/.zshrc.

**`hybrid` errors with "ANTHROPIC_API_KEY not set"**
Edit `~/.config/pdf2md-macos/config.sh` and put your real key on the
`ANTHROPIC_API_KEY=` line.

**`quality` or `hybrid` hangs on first page**
oMLX is loading the model into memory. First page can take 30-60s.
Verify oMLX is up: `curl http://localhost:8000/v1/models` should list
the model. Restart with `brew services restart omlx` if needed.

**Model stays resident in RAM forever**
By default `install.sh` sets a 30-minute idle TTL via oMLX's admin API
so the model auto-unloads. That step is skipped silently if you haven't
set an oMLX `api_key`. To enable it: open the oMLX menubar app →
Settings → Security → API Key, then re-run `install.sh` (or run
`uv run --script ~/.local/share/pdf2md-macos/helpers/setup_omlx_ttl.py
olmOCR-2-7B-1025-MLX-8bit 1800 false`). Adjust the TTL via
`PDF2MD_OMLX_TTL_SECONDS` in your config.sh.

**olmocr complains about `--server` model not found**
oMLX uses the leaf of the directory layout under `~/.omlx/models/` as the
model name it advertises on `/v1/models` — so a model downloaded to
`~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit/` is served as
`olmOCR-2-7B-1025-MLX-8bit` (no `richardyoung/` prefix). Run
`curl http://localhost:8000/v1/models | jq '.data[].id'` to see the
exact name and set `PDF2MD_OLMOCR_MODEL` to match.

**Profile flags fail with "unknown option"**
Marker/Docling/olmocr change flags between releases. Run
`pdf2md help marker` (or `docling`/`olmocr`) to see what's actually
supported in your installed version, then edit the profile.

**Reinstall / upgrade engines**
```bash
uv tool upgrade marker-pdf
uv tool upgrade docling-slim
uv tool upgrade olmocr
```
