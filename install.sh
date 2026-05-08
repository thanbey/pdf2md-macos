#!/usr/bin/env bash
# pdf2md-macos installer — Apple Silicon Mac
# Run with: bash install.sh

set -euo pipefail

CONFIG_DIR="${HOME}/.config/pdf2md-macos"
BIN_DIR="${HOME}/bin"
PROFILE_DIR="${CONFIG_DIR}/profiles"

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "==> pdf2md-macos setup"
echo ""

# ---------------------------------------------------------------------------
# 1. Install uv (fast Python package + tool manager) if missing
# ---------------------------------------------------------------------------
if ! command -v uv &>/dev/null; then
  echo "==> Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  # uv installs to ~/.local/bin
  export PATH="${HOME}/.local/bin:${PATH}"
else
  echo "==> uv already installed: $(uv --version)"
fi

# ---------------------------------------------------------------------------
# 2. Install marker-pdf as an isolated tool
#    First conversion downloads ~2GB of ML models — that's normal.
# ---------------------------------------------------------------------------
echo ""
echo "==> Installing marker-pdf (isolated env)..."
uv tool install --upgrade marker-pdf

# ---------------------------------------------------------------------------
# 3. Install docling as an isolated tool
# ---------------------------------------------------------------------------
echo ""
echo "==> Installing docling (isolated env)..."
uv tool install --upgrade docling-slim

# ---------------------------------------------------------------------------
# 4. Check for jq (required by YAML frontmatter feature)
# ---------------------------------------------------------------------------
if ! command -v jq &>/dev/null; then
  echo ""
  echo "⚠️  jq is not installed. The YAML frontmatter feature requires it."
  echo "    Install with: brew install jq"
  echo ""
fi

# ---------------------------------------------------------------------------
# 5. Create config + bin directories
# ---------------------------------------------------------------------------
mkdir -p "${PROFILE_DIR}" "${BIN_DIR}"

# ---------------------------------------------------------------------------
# 5. Copy profiles
# ---------------------------------------------------------------------------
echo ""
echo "==> Installing profiles to ${PROFILE_DIR}"
cp "${SCRIPT_DIR}"/profiles/*.profile "${PROFILE_DIR}/"

# ---------------------------------------------------------------------------
# 6. Copy main scripts
# ---------------------------------------------------------------------------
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
fi

# ---------------------------------------------------------------------------
# 8. Install Finder Quick Action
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
# 9. Create output directory under ~/Documents/Pipelines
# ---------------------------------------------------------------------------
mkdir -p "${HOME}/Documents/Pipelines/pdf2md-output"

# Migrate old directory if it exists
if [[ -d "${HOME}/Documents/pdf2md-output" ]]; then
  mv "${HOME}/Documents/pdf2md-output"/* "${HOME}/Documents/Pipelines/pdf2md-output/" 2>/dev/null || true
  rmdir "${HOME}/Documents/pdf2md-output" 2>/dev/null || true
  echo "==> Migrated ~/Documents/pdf2md-output → ~/Documents/Pipelines/pdf2md-output"
fi

# Symlink README for reference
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
echo "Then:   pdf2md marker-fast /path/to/some.pdf"
echo ""
echo "Finder: right-click any PDF → Quick Actions → pdf2md"
