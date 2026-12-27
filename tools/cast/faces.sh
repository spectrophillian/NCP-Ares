#!/bin/bash
# faces.sh out.png id ... : drawing | painted model x5 | bare shape x5, one row per character. DIR=m4 by default
cd ~/Projects/ncp-cast-work; W=$PWD; out=$1; shift; D=${DIR:-m4}; L=(); for i in "$@"; do L+=("$W/$D/$i.glb"); done
run(){ (cd game; timeout 100 xvfb-run -a -s "-screen 0 1280x1024x24" godot --audio-driver Dummy --path . -s $W/scripts/faces.gd -- $W/shots/_f$1.png $1 "${L[@]}" 2>&1 | grep rror | grep -v "Unref\|leaked"); }
run paint & sleep 2; run clay & wait
venv/bin/python - "$out" "$@" <<'P'
import sys,json;from PIL import Image;import numpy as np
o,*ids=sys.argv[1:];p=json.load(open('pick.json'));a=Image.open('shots/_fpaint.png');b=Image.open('shots/_fclay.png');S=420;q=Image.new('RGB',(S*11,S*len(ids)))
for r,i in enumerate(ids):
    d=Image.open(f'draw/{i}_{p.get(i,1)}.png').convert('RGB');g=np.asarray(d).min(2)<235;ys=np.nonzero(g.sum(1)>3)[0];h=ys[-1]-ys[0];c=np.nonzero(g[ys[0]:ys[0]+int(.12*h)].any(0))[0].mean();w=.17*h;y=ys[0]-.0*h
    q.paste(d.crop((int(c-w/2),int(y),int(c+w/2),int(y+w))).resize((S,S),3),(0,r*S));q.paste(a.crop((0,r*S,S*5,r*S+S)),(S,r*S));q.paste(b.crop((0,r*S,S*5,r*S+S)),(S*6,r*S))
q.save(o);print(q.size)
P
