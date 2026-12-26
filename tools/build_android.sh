#!/usr/bin/env bash
# Build the signed Android APK: tools/build_android.sh <name> <version code>   e.g. APK-BUILD-1 1
# Works in a mirror of the project (~/.cache/ncp-android/project), where textures are shrunk to 1024 and compressed
# for phones, so the PC project and its import cache stay as they are. The mirror's cache makes later builds quick.
# Needs: ~/Android/{jdk,Sdk}, Godot's Android templates and the signing key in ~/Android/keystores (kept out of git;
# an update only installs over the old game when it is signed with the same key).
set -euo pipefail
cd "$(dirname "$0")/.."
name="${1:?name}"; code="${2:?version code}"
src="$PWD"; work="$HOME/.cache/ncp-android"; mir="$work/project"
keys="$HOME/Android/keystores"; ks="$keys/ninecloudpeak.keystore"; pw="$keys/ninecloudpeak.pass"
export JAVA_HOME="$HOME/Android/jdk" ANDROID_HOME="$HOME/Android/Sdk"; export PATH="$JAVA_HOME/bin:$PATH"
bt="$ANDROID_HOME/build-tools/36.1.0"
mkdir -p "$mir" "$work/config/godot" "$keys" build/android
if [ ! -f "$ks" ]; then
  [ -f "$pw" ] || (umask 077; head -c 24 /dev/urandom | base64 | tr -dc A-Za-z0-9 > "$pw")
  keytool -genkeypair -keystore "$ks" -storepass:file "$pw" -keypass:file "$pw" -alias game -keyalg RSA -keysize 3072 -validity 20000 -dname "CN=Nine Cloud Peak"
  chmod 600 "$ks" "$pw"
fi
cat > "$work/config/godot/editor_settings-4.8.tres" <<CFG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
CFG
[ -d "$mir/.godot" ] || cp -r .godot "$mir/.godot"
rsync -a --delete --exclude .git --exclude .godot --exclude build --exclude shots --exclude bugs --exclude art_source --exclude '*.import' ./ "$mir/"
rsync -a --ignore-existing --include '*/' --include '*.import' --exclude '*' --exclude bugs --exclude art_source --prune-empty-dirs ./ "$mir/"
python3 - "$mir" "$code" "$name" <<'PY'
import os, re, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
mir, code, name = sys.argv[1:4]
n = 0
for d, _, fs in os.walk(mir):
    if '/.godot' in d or '/android_res' in d: continue
    for f in fs:
        if not re.search(r'\.(png|jpg|jpeg|webp)\.import$', f): continue
        p = os.path.join(d, f); img = p[:-7]
        if not os.path.exists(img): continue
        t = open(p).read()
        if 'importer="texture"' not in t: continue
        w, h = Image.open(img).size
        if max(w, h) < 512: continue          # small art stays exact
        u = re.sub(r'compress/mode=\d+', 'compress/mode=2', t)
        lim = re.search(r'process/size_limit=(\d+)', u)
        if lim and (int(lim[1]) == 0 or int(lim[1]) > 1024): u = u.replace(lim[0], 'process/size_limit=1024')
        u = re.sub(r'mipmaps/generate=false', 'mipmaps/generate=true', u)
        if u != t: open(p, 'w').write(u); n += 1
print('phone textures switched:', n)
p = mir + '/project.godot'; t = open(p).read()
t = t.replace('textures/vram_compression/import_etc2_astc=true\n', '')   # the project sets it for Macs
t = t.replace('[rendering]\n', '[rendering]\ntextures/vram_compression/import_etc2_astc=true\ntextures/vram_compression/import_s3tc_bptc=false\n', 1)
t = t.replace('config/name=', 'config/version="%s"\nconfig/name=' % name, 1)
open(p, 'w').write(t)
p = mir + '/export_presets.cfg'; t = open(p).read()
t = re.sub(r'version/code=\d+', 'version/code=' + code, t); t = re.sub(r'version/name=".*?"', 'version/name="%s"' % name, t)
open(p, 'w').write(t)
PY
export XDG_CONFIG_HOME="$work/config"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$ks" GODOT_ANDROID_KEYSTORE_RELEASE_USER=game GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$pw")"
nice godot --headless --audio-driver Dummy --path "$mir" --import > "$work/import.log" 2>&1 || true
[ "${3:-}" = import ] && { grep -c ERROR "$work/import.log" || true; exit 0; }
raw="$work/raw.apk"; rm -f "$raw"
godot --headless --audio-driver Dummy --path "$mir" --export-release "Android" "$raw" > "$work/export.log" 2>&1 || { tail -30 "$work/export.log"; exit 1; }
test -s "$raw"
# 16 KB pages for new phones, all three signature schemes for picky installers
out="$src/build/android/$name.apk"
"$bt/zipalign" -P 16 -f 4 "$raw" "$out.tmp"
"$bt/apksigner" sign --ks "$ks" --ks-key-alias game --ks-pass "file:$pw" --min-sdk-version 24 --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true "$out.tmp"
"$bt/zipalign" -P 16 -c 4 "$out.tmp"
mv "$out.tmp" "$out"; rm -f "$raw" "$out.tmp.idsig"
"$bt/apksigner" verify --verbose --min-sdk-version 24 "$out" | grep -E "^Verif"
"$bt/aapt2" dump badging "$out" | grep -E "^package|sdkVersion|targetSdk|native-code|uses-permission|application-label:"
ls -la "$out"
