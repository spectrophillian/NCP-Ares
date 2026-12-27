#!/bin/bash
# import.sh <id>... : rigged models into the private copy of the game, with the settings the heroes use
cd ~/Projects/ncp-cast-work; G=game/assets/chars/mh
for i in "$@"; do n=nc_$i; [ -f rigged/$n.gltf ] || continue; cp rigged/$n.gltf rigged/$n.bin $G/; cp rigged/tex/${n}_diffuse.png $G/tex/; rm -f game/.godot/imported/$n.gltf-* game/.godot/imported/${n}_diffuse.png-*
  [ -f $G/$n.gltf.import ] || sed -e "s/mc_fighter/$n/g" -e '/^uid=/d' -e '/^path=/d' -e '/^dest_files=/d' game/assets/chars/mh/mc_fighter.gltf.import > $G/$n.gltf.import
done
cd game && timeout 170 xvfb-run -a -s "-screen 0 640x480x24" godot --audio-driver Dummy --path . --import 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head
