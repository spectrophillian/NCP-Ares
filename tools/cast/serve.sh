#!/bin/bash
# serve.sh "command" ... : starts the drawing server, runs the commands one after another, stops the server again (memory guard included)
cd ~/Projects/ncp-cast-work; export OMP_NUM_THREADS=4 OPENBLAS_NUM_THREADS=4; S=0; G=0
free_mb(){ awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo; }
down(){ [ $G -ne 0 ] && kill $G 2>/dev/null; G=0; if [ $S -ne 0 ]; then kill $S 2>/dev/null; for k in $(seq 1 30); do kill -0 $S 2>/dev/null || break; sleep 1; done; kill -9 $S 2>/dev/null; wait $S 2>/dev/null; S=0; echo "$(date +%H:%M:%S) server stopped, $(free_mb) MB free"; fi; }
trap down EXIT; trap 'exit 1' INT TERM
up(){ (cd ComfyUI && exec ../venv/bin/python main.py --listen 127.0.0.1 --port 8199 --disable-auto-launch --disable-api-nodes > ../comfy.log 2>&1) & S=$!; for k in $(seq 1 90); do curl -s -m 2 127.0.0.1:8199/queue >/dev/null && break; kill -0 $S 2>/dev/null || { echo "FAILED: the server did not start"; exit 1; }; sleep 1; done
  (while sleep 2; do m=$(free_mb); if [ $m -lt 3500 ]; then echo "STOP: only $m MB of memory left, server stopped"; kill $S; kill $$; break; fi; done) & G=$!; echo "$(date +%H:%M:%S) server up, $(free_mb) MB free"; }
[ $(free_mb) -ge 14000 ] || { echo "STOP: only $(free_mb) MB free before the start"; exit 1; }
up; for c in "$@"; do echo "== $c"; eval "$c"; done; down; echo "== served $(date +%H:%M:%S)"
