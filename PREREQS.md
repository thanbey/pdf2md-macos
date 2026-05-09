# pdf2md-macos — prerequisites

Everything you need before running `bash install.sh`. This guide assumes
a Mac with Apple Silicon (M1/M2/M3/M4).

## 1. Xcode Command Line Tools

```bash
xcode-select --install
```

Verify:

```bash
xcode-select -p
# /Library/Developer/CommandLineTools
```

## 2. Homebrew

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow its post-install instructions to add it to your PATH, then:

```bash
brew --version
```

## 3. uv

uv is the Python tool manager. It installs each engine into its own
environment and runs the helper scripts (PEP 723 inline-deps style).

```bash
brew install uv
```

## 4. jq

Used by the YAML-frontmatter generator, the router meta file, and the
hybrid pipeline's bookkeeping.

```bash
brew install jq
```

## 5. oMLX (required for `quality` and `hybrid` profiles)

oMLX is an Apple-native MLX-backed model server with an OpenAI-compatible
API. It serves the olmOCR-2 MLX build on `http://localhost:8000`. ~30%
faster than Ollama on Apple Silicon for this model and uses ~10% less RAM.

Skip only if you intend to use just `fast`, `auto` (without
equation-heavy docs), and `best`.

### Install + start

```bash
brew tap jundot/omlx https://github.com/jundot/omlx
brew install omlx
brew services start omlx
```

`install.sh` will run all three of these for you.

### Download the olmOCR-2 MLX model

```bash
# olmOCR-2 — used by `quality` and `hybrid` for the actual OCR pass
hf download richardyoung/olmOCR-2-7B-1025-MLX-8bit \
  --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit

# Qwen3-8B — used by the YAML frontmatter feature (text-only, ~5 GB,
# runs on the same oMLX server). Doubles as a general default LLM if
# you're using oMLX for more than just pdf2md.
hf download Qwen/Qwen3-8B-MLX-4bit \
  --local-dir ~/.omlx/models/Qwen3-8B-MLX-4bit
```

oMLX exposes each model under the **leaf** of its directory path, so the
downloads above are served as `olmOCR-2-7B-1025-MLX-8bit` and
`Qwen3-8B-MLX-4bit` on `/v1/models` — no `<author>/` prefix.
Verify with:

```bash
curl -s http://localhost:8000/v1/models | jq '.data[].id'
```

`install.sh` will also do this if the directory is missing.

Lighter alternatives (smaller RAM footprint, lower quality):

- `richardyoung/olmOCR-2-7B-1025-MLX-6bit`
- `richardyoung/olmOCR-2-7B-1025-MLX-4bit`

If you switch, update `PDF2MD_OLMOCR_MODEL` in `~/.config/pdf2md-macos/config.sh`.

### Verify

```bash
curl http://localhost:8000/v1/models
```

Should list the model you downloaded.

## 6. Ollama (no longer required)

v1 used Ollama for `marker-ollama` and a custom olmOCR setup. v2 has
moved to oMLX. Ollama is not used by any v2 profile. You can leave it
installed for unrelated purposes — `pdf2md` does not touch it.

If you want Ollama to drive the YAML frontmatter feature instead of
oMLX (e.g. so you can use a small text model like `llama3.2:3b`), set:

```bash
export PDF2MD_FRONTMATTER_URL="http://localhost:11434"
export PDF2MD_FRONTMATTER_MODEL="llama3.2:3b"
```

Both Ollama and oMLX expose `/v1/chat/completions`, so the same
frontmatter code path works for either.

## 7. PATH setup

pdf2md-macos installs its CLI to `~/bin/`:

```bash
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
```

Add that to `~/.zshrc` and `source ~/.zshrc`.

## Summary

| Dependency       | Install command                                                | Required for                |
|------------------|----------------------------------------------------------------|-----------------------------|
| Xcode CLI Tools  | `xcode-select --install`                                       | All                         |
| Homebrew         | see above                                                      | All                         |
| uv               | `brew install uv`                                              | All                         |
| jq               | `brew install jq`                                              | router, hybrid, frontmatter |
| oMLX             | `brew tap jundot/omlx https://github.com/jundot/omlx && brew install omlx && brew services start omlx` | `quality`, `hybrid` |
| olmOCR-2 MLX     | `hf download richardyoung/olmOCR-2-7B-1025-MLX-8bit --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit` | `quality`, `hybrid` |
| Qwen3-8B-MLX     | `hf download Qwen/Qwen3-8B-MLX-4bit --local-dir ~/.omlx/models/Qwen3-8B-MLX-4bit` | YAML frontmatter |
| Anthropic key    | export `ANTHROPIC_API_KEY`                                     | `best`, `hybrid` fallback   |

## Quick copy-paste

```bash
# Xcode CLI tools
xcode-select --install

# Homebrew (follow its post-install instructions)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Core dependencies
brew install uv jq

# oMLX + olmOCR-2 (for quality + hybrid)
brew tap jundot/omlx https://github.com/jundot/omlx
brew install omlx
brew services start omlx
uv tool install huggingface_hub
hf download richardyoung/olmOCR-2-7B-1025-MLX-8bit \
  --local-dir ~/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit
hf download Qwen/Qwen3-8B-MLX-4bit \
  --local-dir ~/.omlx/models/Qwen3-8B-MLX-4bit

# PATH (add to ~/.zshrc if not already there)
echo 'export PATH="$HOME/bin:$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

Then:

```bash
cd pdf2md-macos
bash install.sh
```
