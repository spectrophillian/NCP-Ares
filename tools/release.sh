#!/usr/bin/env bash
# Export the Windows tester build, zip it and upload it to the v0.1-test release.
# Usage: tools/release.sh notes.txt [zipname]   (notes: the "New in this build" lines;
#        zipname defaults to NineCloudPeak-windows, e.g. testerEepy for the eepy branch's separate build)
set -euo pipefail
cd "$(dirname "$0")/.."
notes="${1:?notes file}"
zipname="${2:-NineCloudPeak-windows}"
mkdir -p build/windows
rm -f build/windows/*
python3 - "$notes" <<'PY'
import sys
t = open('tools/release_readme.txt').read().replace('{NOTES}', open(sys.argv[1]).read().rstrip('\n'))
open('build/README.txt', 'w', newline='\r\n').write(t)
PY
godot --headless --audio-driver Dummy --path . --export-release "Windows Desktop" build/windows/NineCloudPeak.exe 2>&1 | grep -iE "error|fail" || true
test -s build/windows/NineCloudPeak.pck
godot --headless --audio-driver Dummy --main-pack build/windows/NineCloudPeak.pck --quit-after 600 2>&1 | grep -E "SCRIPT ERROR|world ready" | head -3
python3 - "build/$zipname.zip" <<'PY'
import zipfile, sys
zp = sys.argv[1]
with zipfile.ZipFile(zp, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    z.write('build/README.txt', 'NineCloudPeak/README.txt')
    z.write('build/windows/NineCloudPeak.exe', 'NineCloudPeak/NineCloudPeak.exe')
    z.write('build/windows/NineCloudPeak.pck', 'NineCloudPeak/NineCloudPeak.pck')
assert zipfile.ZipFile(zp).testzip() is None
PY
~/.local/bin/gh release upload v0.1-test "build/$zipname.zip" --clobber
~/.local/bin/gh release view v0.1-test --json assets --jq '.assets[] | "\(.name) \(.size) \(.state)"'
tools/post_notes.sh   # patch notes: add an entry at the top of PATCH_NOTES.md before every release
