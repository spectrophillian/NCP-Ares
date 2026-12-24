#!/usr/bin/env bash
# Show the newest entry of PATCH_NOTES.md on the GitHub release page (release.sh runs this after each upload).
# Usage: tools/post_notes.sh [--print]
set -euo pipefail
cd "$(dirname "$0")/.."
repo=spectrophillian/NCP-Ares
body="$(cat <<'T'
Windows test build. Download NineCloudPeak-windows.zip, unzip it and run NineCloudPeak.exe (README.txt inside explains the SmartScreen warning, F9 debug menu and F8 bug reports).

T
awk '/^## /{n++} n==1' PATCH_NOTES.md
printf '\n[All patch notes](https://github.com/%s/blob/main/PATCH_NOTES.md)\n' "$repo")"
grep -q '^## ' <<<"$body" || { echo "PATCH_NOTES.md has no entry" >&2; exit 1; }
if [ "${1:-}" = --print ]; then printf '%s\n' "$body"; exit; fi
printf '%s\n' "$body" | ~/.local/bin/gh release edit v0.1-test -R "$repo" --notes-file - >/dev/null
echo "patch notes posted"
