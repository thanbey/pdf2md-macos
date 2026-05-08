# pdf2md-macos — prerequisites

Everything you need before running `bash install.sh`. This guide assumes
a Mac with Apple Silicon (M1/M2/M3/M4).

## 1. Xcode Command Line Tools

Required for compiling Python packages that Marker and Docling depend on.
Skip if you've installed them before.

```bash
xcode-select --install
```

A dialog will pop up — click **Install** and wait for it to finish.

Verify:

```bash
xcode-select -p
# should print: /Library/Developer/CommandLineTools
```

## 2. Homebrew

The macOS package manager. Skip if you already have it.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow the instructions it prints at the end to add Homebrew to your PATH.
Then verify:

```bash
brew --version
```

## 3. uv

Fast Python tool manager. Installs Marker and Docling into isolated
environments so they don't conflict with each other or your system Python.

```bash
brew install uv
```

Verify:

```bash
uv --version
```

## 4. jq

Command-line JSON processor. Used by pdf2md-macos's YAML frontmatter feature
to build and parse LLM API requests.

```bash
brew install jq
```

Verify:

```bash
jq --version
```

## 5. Ollama (optional — for local LLM profiles)

Required for `marker-ollama` and for local YAML frontmatter generation.
Skip if you only plan to use Claude API or non-LLM profiles.

### Install Ollama

```bash
brew install ollama
```

### Start the Ollama server

```bash
ollama serve
```

Or launch **Ollama.app** from Applications — it runs the server in the
background automatically.

### Pull a vision model

```bash
ollama pull qwen2.5vl:7b
```

This downloads ~5GB. The model is used by `marker-ollama` for LLM-enhanced
PDF conversion and by the frontmatter generator.

Other vision models that work:

```bash
ollama pull llama3.2-vision        # ~7GB, alternative
```

Verify Ollama is running and the model is available:

```bash
ollama list
curl http://localhost:11434/api/tags
```

## 6. PATH setup

pdf2md-macos installs its CLI to `~/bin/`. Make sure that's on your PATH by
adding this to `~/.zshrc`:

```bash
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
```

Then reload:

```bash
source ~/.zshrc
```

## Summary

| Dependency       | Install command              | Required? |
|------------------|------------------------------|-----------|
| Xcode CLI Tools  | `xcode-select --install`     | Yes       |
| Homebrew         | see above                    | Yes       |
| uv               | `brew install uv`            | Yes       |
| jq               | `brew install jq`            | Yes       |
| Ollama           | `brew install ollama`        | Optional  |
| Vision model     | `ollama pull qwen2.5vl:7b`  | Optional  |

## Quick copy-paste

If you're starting from scratch on a fresh Mac, run these in order:

```bash
# Xcode CLI tools
xcode-select --install

# Homebrew (follow its post-install instructions)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Core dependencies
brew install uv jq

# Optional: local LLM support
brew install ollama
ollama serve &
ollama pull qwen2.5vl:7b

# PATH (add to ~/.zshrc if not already there)
echo 'export PATH="$HOME/bin:$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

Then proceed to the main install:

```bash
cd pdf2md-macos
bash install.sh
```
