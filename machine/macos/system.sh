#!/usr/bin/env bash
# Root-level macOS settings. Installs every LaunchDaemon in ./LaunchDaemons.
# Review the plists before running: they execute as root at boot.
set -euo pipefail
shopt -s nullglob

[[ "$(uname)" == "Darwin" ]] || { echo "Not macOS, skipping"; exit 0; }
DIR="$(cd "$(dirname "$0")" && pwd)"

for p in "$DIR"/LaunchDaemons/*.plist; do
  name="$(basename "$p" .plist)"
  label=$(/usr/libexec/PlistBuddy -c "Print :Label" "$p")
  [[ "$label" == "$name" ]] || {
    echo "Label mismatch in $p: expected $name, got $label"
      exit 1
  }
  dest="/Library/LaunchDaemons/$name.plist"
  plutil -lint "$p"
  sudo install -m 644 -o root -g wheel "$p" "$dest"
  [[ "$(stat -f '%Su:%Sg' "$dest")" == "root:wheel" ]] || { echo "Bad owner on $dest"; exit 1; }
  sudo launchctl bootout "system/$name" 2>/dev/null || true
  sudo launchctl bootstrap system "$dest"
  echo "Installed $name"
done
