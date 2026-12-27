#!/bin/bash
# eyes.sh out.png model.glb x y span : painted row and clay row, five sides
W=$HOME/Projects/ncp-cast-work; cd $W/game; n=$(basename $1 .png)
for c in 0 1; do timeout 60 xvfb-run -a -s "-screen 0 1280x1024x24" godot --audio-driver Dummy --path . -s $W/scripts/eyes.gd -- $W/shots/${n}_$c.png $W/$2 $3 $4 $5 $c -0.8 -0.4 0 0.4 0.8 2>&1 | grep rror | grep -v "Unref\|leaked" & sleep 1.5; done; wait
$W/venv/bin/python -c "
from PIL import Image
a,b=[Image.open('$W/shots/${n}_%d.png'%c) for c in(0,1)];q=Image.new('RGB',(a.width,a.height*2));q.paste(a,(0,0));q.paste(b,(0,a.height));q.resize((2240,2240*q.height//q.width)).save('$W/shots/$n.png')"
