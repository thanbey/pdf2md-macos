#!/usr/bin/env bash
# pdf2md-macos installer — Apple Silicon Mac
# Run with: bash install.sh

set -euo pipefail

CONFIG_DIR="${HOME}/.config/pdf2md-macos"
BIN_DIR="${HOME}/bin"
PROFILE_DIR="${CONFIG_DIR}/profiles"
HELPERS_INSTALL_DIR="${HOME}/.local/share/pdf2md-macos/helpers"

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "==> pdf2md-macos setup"
echo ""

# ---------------------------------------------------------------------------
# 1. uv
# ---------------------------------------------------------------------------
if ! command -v uv &>/dev/null; then
  echo "==> Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="${HOME}/.local/bin:${PATH}"
else
  echo "==> uv already installed: $(uv --version)"
fi

# ---------------------------------------------------------------------------
# 2. CLI tools (isolated envs via uv tool)
# ---------------------------------------------------------------------------
echo ""
echo "==> Installing marker-pdf (used by best, auto, and the marker engine)..."
uv tool install --upgrade marker-pdf

echo ""
echo "==> Installing docling (used by auto for long native PDFs)..."
uv tool install --upgrade docling-slim

echo ""
echo "==> Installing olmocr (used by quality and hybrid)..."
uv tool install --upgrade olmocr

echo ""
echo "==> Installing huggingface_hub (provides the `hf` CLI used to fetch the MLX model)..."
uv tool install --upgrade "huggingface_hub"

# pymupdf4llm, pypdf, anthropic, pymupdf are libraries — not CLIs.
# We invoke them via PEP 723 inline-deps Python helpers under
# ${HELPERS_INSTALL_DIR}/, run with `uv run --script`. uv resolves their
# deps on first use and caches them, so no separate install step is needed.

# ---------------------------------------------------------------------------
# 2b. oMLX server (Apple-native MLX backend, OpenAI-compatible API on :8000)
# ---------------------------------------------------------------------------
echo ""
if ! command -v omlx &>/dev/null && ! brew list omlx &>/dev/null; then
  echo "==> Tapping and installing oMLX (jundot/omlx)..."
  # The tap repo is jundot/omlx (not jundot/homebrew-tap), so explicit URL is required.
  brew tap jundot/omlx https://github.com/jundot/omlx 2>/dev/null || true
  brew install omlx
else
  echo "==> oMLX already installed."
fi

if ! brew services list 2>/dev/null | awk '{print $1, $2}' | grep -qE '^omlx (started|running)'; then
  echo "==> Starting oMLX as a brew service..."
  brew services start omlx || echo "    (brew services start omlx failed — start it manually if needed)"
else
  echo "==> oMLX brew service already running."
fi

# ---------------------------------------------------------------------------
# 2c. olmOCR-2 8-bit MLX model (skipped if already present)
#
# Downloaded into a path matching the model name we expose in profiles
# (richardyoung/olmOCR-2-7B-1025-MLX-8bit). oMLX uses the on-disk path
# under ~/.omlx/models/ as the API model alias, so directory layout and
# the configured PDF2MD_OLMOCR_MODEL must match.
# ---------------------------------------------------------------------------
OMLX_MODELS_NEWLY_DOWNLOADED=0

OMLX_OCR_DIR="${HOME}/.omlx/models/richardyoung/olmOCR-2-7B-1025-MLX-8bit"
if [[ ! -d "$OMLX_OCR_DIR" ]] || [[ -z "$(ls -A "$OMLX_OCR_DIR" 2>/dev/null)" ]]; then
  echo ""
  echo "==> Downloading olmOCR-2-7B-1025-MLX-8bit (~9GB) to ${OMLX_OCR_DIR}"
  echo "    (first run only — subsequent installs detect this and skip.)"
  mkdir -p "$OMLX_OCR_DIR"
  if hf download richardyoung/olmOCR-2-7B-1025-MLX-8bit \
        --local-dir "$OMLX_OCR_DIR"; then
    OMLX_MODELS_NEWLY_DOWNLOADED=1
  else
    echo "    olmOCR model download failed — re-run install.sh or fetch manually."
  fi
else
  echo "==> olmOCR-2-MLX-8bit already present at ${OMLX_OCR_DIR}"
fi

OMLX_FM_DIR="${HOME}/.omlx/models/Qwen3-8B-MLX-4bit"
if [[ ! -d "$OMLX_FM_DIR" ]] || [[ -z "$(ls -A "$OMLX_FM_DIR" 2>/dev/null)" ]]; then
  echo ""
  echo "==> Downloading Qwen3-8B-MLX-4bit (~5GB) to ${OMLX_FM_DIR}"
  echo "    (used by the YAML frontmatter feature; also serves as the default LLM"
  echo "    in a broader oMLX stack.)"
  mkdir -p "$OMLX_FM_DIR"
  if hf download Qwen/Qwen3-8B-MLX-4bit \
        --local-dir "$OMLX_FM_DIR"; then
    OMLX_MODELS_NEWLY_DOWNLOADED=1
  else
    echo "    Qwen3 model download failed — frontmatter will fall back to Claude only."
  fi
else
  echo "==> Qwen3-8B-MLX-4bit already present at ${OMLX_FM_DIR}"
fi

# oMLX scans its model dir at startup. If we just downloaded a model
# while the service was already running, it won't see it until restart.
if (( OMLX_MODELS_NEWLY_DOWNLOADED == 1 )); then
  echo "==> Restarting oMLX so it picks up the new model(s)..."
  brew services restart omlx >/dev/null 2>&1 || true
  sleep 3
fi

# ---------------------------------------------------------------------------
# 3. jq + bc (required by frontmatter / router / hybrid logic)
# ---------------------------------------------------------------------------
for cmd in jq; do
  if ! command -v "$cmd" &>/dev/null; then
    echo ""
    echo "⚠️  $cmd is not installed. Some pdf2md features need it."
    echo "    Install with: brew install $cmd"
    echo ""
  fi
done

# ---------------------------------------------------------------------------
# 4. Directories
# ---------------------------------------------------------------------------
mkdir -p "${PROFILE_DIR}" "${BIN_DIR}" "${HELPERS_INSTALL_DIR}"

# ---------------------------------------------------------------------------
# 5. Remove known v1 profile names (clean migration to v2's 5-profile model)
# ---------------------------------------------------------------------------
V1_PROFILES=(
  marker-fast marker-book marker-scan marker-claude marker-ollama
  docling-fast docling-accurate docling-vlm compare olmocr
)
removed=()
for name in "${V1_PROFILES[@]}"; do
  f="${PROFILE_DIR}/${name}.profile"
  if [[ -f "$f" ]]; then
    rm -f "$f"
    removed+=("$name")
  fi
done
if (( ${#removed[@]} > 0 )); then
  echo ""
  echo "==> Removed v1 profiles (replaced by v2's 5-tier model): ${removed[*]}"
  echo "    See README → 'Migration from v1' for the mapping."
fi

# ---------------------------------------------------------------------------
# 6. Copy v2 profiles + helpers + main scripts
# ---------------------------------------------------------------------------
echo ""
echo "==> Installing profiles to ${PROFILE_DIR}"
cp "${SCRIPT_DIR}"/profiles/*.profile "${PROFILE_DIR}/"

echo "==> Installing helpers to ${HELPERS_INSTALL_DIR}"
cp "${SCRIPT_DIR}"/helpers/*.py "${HELPERS_INSTALL_DIR}/"
chmod +x "${HELPERS_INSTALL_DIR}"/*.py

# ---------------------------------------------------------------------------
# 6b. Apply per-model TTL so each model auto-unloads after idle time.
#     - olmOCR-2 (large, used per-conversion):   30 min default
#     - Qwen3-8B (frontmatter / general LLM):    15 min default
#     Skipped with actionable guidance if oMLX api_key isn't set.
# ---------------------------------------------------------------------------
PDF2MD_OMLX_TTL_SECONDS="${PDF2MD_OMLX_TTL_SECONDS:-1800}"
PDF2MD_FRONTMATTER_TTL_SECONDS=$(( ${PDF2MD_FRONTMATTER_TTL_MINUTES:-15} * 60 ))
PDF2MD_OLMOCR_MODEL_NAME="${PDF2MD_OLMOCR_MODEL:-olmOCR-2-7B-1025-MLX-8bit}"
PDF2MD_FRONTMATTER_MODEL_NAME="${PDF2MD_FRONTMATTER_MODEL:-Qwen3-8B-MLX-4bit}"

echo ""
echo "==> Applying oMLX per-model TTL..."
echo "    ${PDF2MD_OLMOCR_MODEL_NAME}: ${PDF2MD_OMLX_TTL_SECONDS}s"
uv run --script "${HELPERS_INSTALL_DIR}/setup_omlx_ttl.py" \
  "${PDF2MD_OLMOCR_MODEL_NAME}" "${PDF2MD_OMLX_TTL_SECONDS}" false || \
  echo "    (Continuing — re-run install.sh or the helper after setting an api_key.)"
echo "    ${PDF2MD_FRONTMATTER_MODEL_NAME}: ${PDF2MD_FRONTMATTER_TTL_SECONDS}s"
uv run --script "${HELPERS_INSTALL_DIR}/setup_omlx_ttl.py" \
  "${PDF2MD_FRONTMATTER_MODEL_NAME}" "${PDF2MD_FRONTMATTER_TTL_SECONDS}" false || true

echo "==> Installing pdf2md to ${BIN_DIR}/pdf2md"
cp "${SCRIPT_DIR}/pdf2md" "${BIN_DIR}/pdf2md"
chmod +x "${BIN_DIR}/pdf2md"

cp "${SCRIPT_DIR}/pdf2md-finder.sh" "${BIN_DIR}/pdf2md-finder.sh"
chmod +x "${BIN_DIR}/pdf2md-finder.sh"

# ---------------------------------------------------------------------------
# 7. Seed config if user doesn't have one
# ---------------------------------------------------------------------------
if [[ ! -f "${CONFIG_DIR}/config.sh" ]]; then
  cp "${SCRIPT_DIR}/config.example.sh" "${CONFIG_DIR}/config.sh"
  echo "==> Created ${CONFIG_DIR}/config.sh — edit it to add your ANTHROPIC_API_KEY"
else
  echo "==> Keeping existing ${CONFIG_DIR}/config.sh"
  echo "    (compare against config.example.sh for new v2 settings)"
fi

# ---------------------------------------------------------------------------
# 8. Finder Quick Action
# ---------------------------------------------------------------------------
SERVICES_DIR="${HOME}/Library/Services"
if [[ -d "${SCRIPT_DIR}/pdf2md.workflow" ]]; then
  echo "==> Installing Finder Quick Action to ${SERVICES_DIR}/pdf2md.workflow"
  mkdir -p "${SERVICES_DIR}"
  cp -R "${SCRIPT_DIR}/pdf2md.workflow" "${SERVICES_DIR}/"
else
  echo "==> Skipping Finder Quick Action (pdf2md.workflow not found in repo)"
fi

# ---------------------------------------------------------------------------
# 9. Output directory
# ---------------------------------------------------------------------------
mkdir -p "${HOME}/Documents/Pipelines/pdf2md-output"

if [[ -d "${HOME}/Documents/pdf2md-output" ]]; then
  mv "${HOME}/Documents/pdf2md-output"/* "${HOME}/Documents/Pipelines/pdf2md-output/" 2>/dev/null || true
  rmdir "${HOME}/Documents/pdf2md-output" 2>/dev/null || true
  echo "==> Migrated ~/Documents/pdf2md-output → ~/Documents/Pipelines/pdf2md-output"
fi

ln -sf "${SCRIPT_DIR}/README.md" "${HOME}/Documents/Pipelines/pdf2md-output/README.md"
echo "==> Output directory: ~/Documents/Pipelines/pdf2md-output"

# ---------------------------------------------------------------------------
# 10. PATH check
# ---------------------------------------------------------------------------
echo ""
if ! echo ":${PATH}:" | grep -q ":${HOME}/bin:"; then
  echo "⚠️  Add ~/bin to your PATH. Append this to ~/.zshrc:"
  echo ""
  echo '    export PATH="$HOME/bin:$HOME/.local/bin:$PATH"'
  echo ""
  echo "Then run: source ~/.zshrc"
fi

echo ""
echo "✅ Done."
echo ""
echo "Try:    pdf2md list"
echo "Then:   pdf2md auto /path/to/some.pdf"
echo ""
echo "Quality / hybrid use oMLX on http://localhost:8000."
echo "Verify the served model name (oMLX uses the leaf dir name):"
echo "        curl -s http://localhost:8000/v1/models | jq '.data[].id'"
echo ""
echo "Finder: right-click any PDF → Quick Actions → pdf2md"
