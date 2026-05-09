#!/usr/bin/env bash
# pdf2md-finder.sh — called by an Automator Quick Action when you
# right-click PDFs in Finder. Receives PDF paths as arguments.
#
# Flow:
#   1. Show a profile picker (osascript dialog).
#   2. For each selected PDF, run pdf2md with that profile.
#   3. Notify on success/failure and open the output folder.

set -euo pipefail

# Automator runs with a minimal PATH — make sure our tools are findable.
export PATH="${HOME}/bin:${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

CONFIG_DIR="${HOME}/.config/pdf2md-macos"
PROFILE_DIR="${CONFIG_DIR}/profiles"

# Source config so PDF2MD_OUTPUT_DIR is available
if [[ -f "${CONFIG_DIR}/config.sh" ]]; then
  # shellcheck disable=SC1091
  source "${CONFIG_DIR}/config.sh"
fi
OUTPUT_DIR="${PDF2MD_OUTPUT_DIR:-${HOME}/Documents/Pipelines/pdf2md-output}"

# Build comma-separated profile list for AppleScript (skip internal `_*` profiles)
profile_list=""
for f in "${PROFILE_DIR}"/*.profile; do
  [[ -f "$f" ]] || continue
  name="$(basename "$f" .profile)"
  [[ "$name" == _* ]] && continue
  if [[ -z "$profile_list" ]]; then
    profile_list="\"$name\""
  else
    profile_list="$profile_list, \"$name\""
  fi
done

if [[ -z "$profile_list" ]]; then
  osascript -e 'display alert "pdf2md" message "No profiles found in ~/.config/pdf2md-macos/profiles/"'
  exit 1
fi

# Show picker
profile=$(osascript <<EOF
set profileList to {$profile_list}
set chosen to choose from list profileList ¬
  with prompt "Convert with which pdf2md profile?" ¬
  default items {"auto"}
if chosen is false then return ""
return item 1 of chosen
EOF
)

# User cancelled
[[ -z "$profile" ]] && exit 0

LOG=/tmp/pdf2md-macos-finder.log
: > "$LOG"

for pdf in "$@"; do
  base="$(basename "${pdf%.*}")"
  out="${OUTPUT_DIR}/${profile}/${base}"

  osascript -e "display notification \"Starting: $base\" with title \"pdf2md ($profile)\""

  if pdf2md "$profile" "$pdf" >>"$LOG" 2>&1; then
    osascript -e "display notification \"Done: $base\" with title \"pdf2md ($profile)\" sound name \"Glass\""
    open "$out"
  else
    osascript -e "display notification \"Failed: $base — see $LOG\" with title \"pdf2md\" sound name \"Basso\""
  fi
done
