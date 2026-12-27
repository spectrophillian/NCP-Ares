#!/bin/bash
# seven.sh id ... : side views, paint, build and rig for heads that were changed. Server alone, then builds two at a time
cd ~/Projects/ncp-cast-work; export VIEWS=${VIEWS:-back,left,right} OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3; T(){ date +%H:%M:%S; }
echo "== $(T) prepare"; for i in "$@"; do rm -f jobs/$i.json; done; printf '%s\n' "$@" | xargs -P 3 -I{} timeout 250 venv/bin/python scripts/phase.py prep {} 2>&1 | grep -E "prepared|Error|FAIL"
for i in "$@"; do [ -s jobs/$i.json ] || { echo "FAILED: no orders for $i"; exit 1; }; done
echo "== $(T) paint"; bash scripts/serve.sh "venv/bin/python scripts/phase.py paint $*" 2>&1 | grep -vE "(back|left|right)$" | cut -c1-200
for i in "$@"; do for k in ${VIEWS//,/ }; do cmp -s views/${i}_$k.png views_seen/${i}_$k.png && { echo "FAILED: ${i}_$k was not painted"; exit 1; }; done; done
echo "== $(T) build"; printf '%s\n' "$@" | xargs -P 2 -I{} timeout 300 venv/bin/python scripts/build.py {} 2>&1 | grep -E "overlap|Error|error" | cut -c1-150
echo "== $(T) rig"; timeout 300 scripts/rigs.sh "$@" | cut -c1-140; echo "== seven done $(T)"
