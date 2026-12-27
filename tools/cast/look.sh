#!/bin/bash
# look.sh <out.png> <glb>...   pictures from five sides
cd ~/Projects/nine-cloud-peak && out=$(realpath -m "$OLDPWD/$1"); shift; f=(); for a in "$@"; do f+=("$(realpath "$OLDPWD/$a" 2>/dev/null || realpath "$a")"); done
timeout 80 xvfb-run -a -s "-screen 0 1280x960x24" godot --audio-driver Dummy --path . -s ~/Projects/ncp-cast-work/scripts/look.gd -- "$out" "${f[@]}" 2>&1 | grep -E "triangles|cannot|ERROR|rror:" | head -20
