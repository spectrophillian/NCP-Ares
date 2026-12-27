#!/bin/bash
# dl.sh <repo> <file in repo> <folder under ComfyUI/models>
M=~/Projects/ncp-cast-work/ComfyUI/models; f=$(basename "$2"); mkdir -p "$M/$3"
[ -s "$M/$3/$f" ] && { echo "have $f"; exit; }
curl -fsSL --retry 5 --retry-delay 3 -C - "https://huggingface.co/$1/resolve/main/$2" -o "$M/$3/$f.part" && mv "$M/$3/$f.part" "$M/$3/$f" && echo "got $f $(stat -c %s "$M/$3/$f")" || echo "FAILED $f"
