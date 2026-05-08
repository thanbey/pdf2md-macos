# pdf2md-macos — Marker + Docling workflows for macOS (Apple Silicon)

A profile-based wrapper around [Marker](https://github.com/datalab-to/marker) and
[Docling](https://github.com/docling-project/docling) for Apple Silicon Macs.
Run named presets like `pdf2md marker-book some.pdf` or `pdf2md compare some.pdf`
from the terminal, or right-click PDFs in Finder.

## What's in here

```
pdf2md-macos/
├── install.sh              ← run this once
├── pdf2md                  ← main CLI, gets installed to ~/bin/
├── pdf2md-finder.sh        ← called by Automator Quick Action
├── pdf2md.workflow/        ← Finder Quick Action (auto-installed)
├── config.example.sh       ← seeds ~/.config/pdf2md-macos/config.sh
├── profiles/
│   ├── marker-fast.profile
│   ├── marker-book.profile
│   ├── marker-scan.profile
│   ├── marker-claude.profile
│   ├── marker-ollama.profile
│   ├── docling-fast.profile
│   ├── docling-accurate.profile
│   ├── docling-vlm.profile
│   └── compare.profile
├── PREREQS.md
└── README.md
```

## Install

**First time on this Mac?** See [PREREQS.md](PREREQS.md) to install
Homebrew, uv, jq, and optionally Ollama before running the installer.

```bash
cd pdf2md-macos
bash install.sh
```

This will:

1. Install `uv` (fast Python tool manager) if you don't have it.
2. Install `marker-pdf` and `docling-slim` as isolated tools (no Python env conflicts).
3. Copy `pdf2md` to `~/bin/` and profiles to `~/.config/pdf2md-macos/profiles/`.
4. Seed `~/.config/pdf2md-macos/config.sh` with a config template.

If you don't already have `~/bin` on your PATH, add this to `~/.zshrc`:

```bash
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
```

Then `source ~/.zshrc`.

**First conversion is slow.** Marker downloads ~2GB of Surya OCR/layout
models on first run. Docling's first run also downloads its layout model
(~500MB). After that, conversions are fast.

## Configure

Edit `~/.config/pdf2md-macos/config.sh`:

- Set `ANTHROPIC_API_KEY` if you want to use the `marker-claude` profile.
- Optionally change `PDF2MD_CLAUDE_MODEL` (default: `claude-sonnet-4-6`).
- Optionally change `PDF2MD_OUTPUT_DIR` (default: `~/Documents/Pipelines/pdf2md-output`).
- Set `PDF2MD_FRONTMATTER` to `"true"` to auto-generate YAML frontmatter (see below).

For `marker-ollama`, also install Ollama and pull a vision model:

```bash
brew install ollama
ollama serve &              # or just launch Ollama.app
ollama pull qwen2.5vl:7b
```

## Usage

```bash
pdf2md list                         # show all profiles
pdf2md show marker-book             # see what a profile does
pdf2md help marker                  # show marker_single's actual flags
pdf2md help docling                 # show docling's actual flags

pdf2md marker-fast some.pdf         # convert
pdf2md marker-book some.pdf
pdf2md compare some.pdf             # run both tools

pdf2md open marker-book some.pdf    # open the output folder in Finder
```

Output structure:

```
~/Documents/Pipelines/pdf2md-output/
└── <profile-name>/
    └── <pdf-basename>/
        ├── <basename>.md
        └── <basename>_meta.json   (or images/, depending on tool)
```

## Picking a profile

| If your PDF is...                                  | Start with              | Accuracy |
|----------------------------------------------------|-------------------------|----------|
| Native text, simple layout (most PDFs)             | `marker-fast`           | 5/10     |
| A book, textbook, technical manual                 | `marker-book`           | 7/10     |
| Scanned (image-only, no selectable text)           | `marker-scan`           | 6.5/10   |
| You want free LLM enhancement (local Ollama)       | `marker-ollama`         | 7.5/10   |
| Has tricky tables and you want the best output     | `docling-accurate`      | 8/10     |
| Visually weird (newspapers, brochures, banner art) | `docling-vlm`           | 7.5/10   |
| Best quality, costs API tokens                     | `marker-claude`         | 9.5/10   |
| You don't know — let me see both                   | `compare`               | 9/10     |

Workflow tip: run `marker-fast` first as a sanity check. If headings or
tables look wrong, escalate to `marker-claude` (best quality, costs tokens)
or try `compare` to pick a winner per-document.

## Batch processing

```bash
# All PDFs in a directory
for f in ~/Documents/pdfs/*.pdf; do pdf2md marker-fast "$f"; done

# Recursive (subdirectories too)
find ~/Documents/pdfs -name '*.pdf' -exec pdf2md marker-fast {} \;
```

## Adding your own profile

Drop a new file in `~/.config/pdf2md-macos/profiles/`. Format:

```bash
# my-custom.profile
DESCRIPTION="What it does, shown in `pdf2md list`"
TOOL=marker                          # marker | docling | both
MARKER_ARGS=(
  --output_format markdown
  --page_range "10-50"               # only convert pages 10-50
  --disable_image_extraction         # skip images entirely
)
```

Run `pdf2md help marker` and `pdf2md help docling` to see every flag the
tools actually support — those help outputs are the source of truth.

## Finder Quick Action (right-click on PDFs)

The installer automatically copies `pdf2md.workflow` to `~/Library/Services/`.
After running `install.sh`, right-click any PDF in Finder → **Quick Actions** →
**pdf2md**. You'll get a profile picker, then a notification when it finishes,
and the output folder will open automatically.

To convert several PDFs at once, select them all and run the Quick Action —
each one will be processed with the same profile.

## YAML frontmatter

When `PDF2MD_FRONTMATTER="true"` in your config, pdf2md will send the
converted markdown to an LLM after each conversion and prepend auto-generated
YAML frontmatter. The LLM reads the document and decides which fields suit
it — a research paper might get `title`, `authors`, `abstract`, `keywords`;
a book chapter might get `title`, `book_title`, `chapter`, `summary`, `topics`.

It always includes at least `title`, `summary`, and `tags`.

By default it uses Ollama (free, local). If Ollama isn't running and
`ANTHROPIC_API_KEY` is set, it falls back to Claude.

Config options in `~/.config/pdf2md-macos/config.sh`:

```bash
export PDF2MD_FRONTMATTER="true"                    # enable/disable
export PDF2MD_FRONTMATTER_MODEL="qwen2.5vl:7b"      # which Ollama model to use
```

If a `.md` file already has frontmatter (starts with `---`), it will be
skipped on re-runs.

## Troubleshooting

**`pdf2md: command not found`**
~/bin isn't on your PATH. Add the export line above to ~/.zshrc.

**Marker is using CPU instead of GPU**
On Apple Silicon, Marker auto-uses MPS (Metal). If it's not, check
`marker_single --help | grep -i device` and force it.

**`marker-claude` errors with "key not set"**
Edit `~/.config/pdf2md-macos/config.sh` and put your real key on the
`ANTHROPIC_API_KEY=` line. Or `export ANTHROPIC_API_KEY=...` in your shell
rc — the profile picks up either.

**`marker-ollama` hangs on first page**
Ollama is loading the model into memory. First page can take 30-60 seconds.
After that it's much faster. To verify Ollama is up:
`curl http://localhost:11434/api/tags`

**Profile flags fail with "unknown option"**
Marker and Docling change flags between releases. Run `pdf2md help marker`
or `pdf2md help docling` to see what's actually supported in your installed
version, then edit the profile.

**Reinstall / upgrade tools**
```bash
uv tool upgrade marker-pdf
uv tool upgrade docling-slim
```
