#!/bin/bash
# rigs.sh <id>... : rig in three parallel Blenders
cd ~/Projects/ncp-cast-work; printf '%s\n' "$@" | xargs -P 3 -n $(( ($# + 2) / 3 )) blender -b --factory-startup -P scripts/rig.py -- 2>&1 | grep -E "^RIG|Error|line [0-9]" | cut -c1-360
