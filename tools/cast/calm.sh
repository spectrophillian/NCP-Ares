#!/bin/bash
# calm.sh <id>... : builds one character at a time, and only while at least 10 GB of memory is free
cd ~/Projects/ncp-cast-work; export OMP_NUM_THREADS=4 OPENBLAS_NUM_THREADS=4
for i in "$@"; do
  a=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo); [ $a -lt 10000 ] && { echo "STOP before $i: only $a MB free"; exit 1; }
  flock heavy.lock venv/bin/python -c 'import sys,runpy,resource,time;t=time.time();sys.argv=["scripts/build.py",sys.argv[1]];sys.path.insert(0,"scripts");runpy.run_path("scripts/build.py",run_name="__main__");print("  peak",resource.getrusage(resource.RUSAGE_SELF).ru_maxrss//1024,"MB")' $i 2>&1 | cut -c1-150
done
