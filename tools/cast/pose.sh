#!/bin/bash
# pose.sh <out.png> <id>...  : in the private copy of the game
cd ~/Projects/ncp-cast-work; out=$(realpath -m "$1"); shift; cd game
XDG_DATA_HOME=~/Projects/ncp-cast-work/data timeout 110 xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . -s ~/Projects/ncp-cast-work/scripts/pose.gd -- "$out" "$@" 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head
