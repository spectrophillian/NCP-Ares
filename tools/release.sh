#!/usr/bin/env bash
# Export the Windows and the Mac build from this folder, zip them, try them and upload them to the v0.1-test release.
# Usage: tools/release.sh notes.txt [--no-upload]   (notes: the "New in this build" lines)
# Leaves build/NineCloudPeak-windows.zip and build/NineCloudPeak-mac.zip behind.
set -euo pipefail
cd "$(dirname "$0")/.."
notes="${1:?notes file}"
repo=spectrophillian/NCP-Ares
mkdir -p build/windows build/macos
rm -f build/windows/* build/macos/*
python3 - "$notes" <<'PY'
import sys
new = open(sys.argv[1]).read().rstrip('\n')
for name in ('', '_mac'):
    t = open(f'tools/release_readme{name}.txt').read().replace('{NOTES}', new)
    open(f'build/README{name}.txt', 'w', newline='\n' if name else '\r\n').write(t)
PY
# one export after the other: both write to .godot
export_as() { godot --headless --audio-driver Dummy --path . --export-release "$1" "$2" 2>&1 | grep -iE "error|fail" || true; test -s "$2"; }
export_as "Windows Desktop" build/windows/NineCloudPeak.exe
test -s build/windows/NineCloudPeak.pck
export_as macOS build/macos/NineCloudPeak.zip
unzip -qo -j build/macos/NineCloudPeak.zip '*/Contents/Resources/*.pck' -d build/macos

# does what was packed start, on both?
try() { godot --headless --audio-driver Dummy --main-pack "$1" --quit-after 600 > "$1.log" 2>&1 || true; grep -q "world ready" "$1.log" && ! grep -q "SCRIPT ERROR" "$1.log" || { echo "$1 does not start:"; tail -20 "$1.log"; return 1; }; echo "$1 starts"; }
pack() { python3 - "$1" <<'PY'
import shutil, sys, zipfile
if sys.argv[1] == 'windows':
    zp = 'build/NineCloudPeak-windows.zip'
    with zipfile.ZipFile(zp, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        z.write('build/README.txt', 'NineCloudPeak/README.txt')
        for f in ('exe', 'pck'): z.write(f'build/windows/NineCloudPeak.{f}', f'NineCloudPeak/NineCloudPeak.{f}')
else:   # Godot's own zip keeps the app's file modes; only the readme is added
    zp = 'build/NineCloudPeak-mac.zip'
    shutil.copyfile('build/macos/NineCloudPeak.zip', zp)
    with zipfile.ZipFile(zp, 'a', zipfile.ZIP_DEFLATED) as z: z.write('build/README_mac.txt', 'README.txt')
assert zipfile.ZipFile(zp).testzip() is None
PY
}
pids=()
try build/windows/NineCloudPeak.pck & pids+=($!)
try "$(ls build/macos/*.pck)" & pids+=($!)
pack windows & pids+=($!)
pack mac & pids+=($!)
for p in "${pids[@]}"; do wait "$p"; done
rm -f build/macos/*.pck build/macos/*.log build/windows/*.log
ls -l build/NineCloudPeak-*.zip
[ "${2:-}" = --no-upload ] && exit
~/.local/bin/gh release upload v0.1-test build/NineCloudPeak-windows.zip build/NineCloudPeak-mac.zip --clobber -R "$repo"
~/.local/bin/gh release view v0.1-test -R "$repo" --json assets --jq '.assets[] | "\(.name) \(.size) \(.state)"'
tools/post_notes.sh   # patch notes: add an entry at the top of PATCH_NOTES.md before every release
