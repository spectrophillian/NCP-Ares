# How the people of the valley are made

These tools made the `nc_*` models: 50 people and 3 foxes. They run outside the game, in a work folder `~/Projects/ncp-cast-work`:
this folder as `scripts/`, the three `.json` files beside it, a copy of the game in `game/`, ComfyUI in `ComfyUI/`, a Python environment in `venv/`
(numpy, scipy, Pillow, opencv, torch, xatlas, fast-simplification). Start everything from the work folder.

| Step | Command | What comes out |
|---|---|---|
| 1. Hero pictures | `blender -b -P scripts/ref.py -- <hero.gltf> refs/<hero>` | the hero a character is drawn from |
| 2. Drawing | `scripts/serve.sh "venv/bin/python scripts/draw.py <id>"` | `draw/<id>_<seed>.png`; descriptions in `cast.py`, chosen seed in `pick.json` |
| 3. Dense model | `scripts/serve.sh "venv/bin/python scripts/model.py <id>"` | `m3/<id>_hi.glb` |
| 4. Side views, paint, rig | `scripts/seven.sh <id>` | `views/`, `m4/<id>.glb` (12,000 triangles, one 1024 px sheet), `rigged/nc_<id>.gltf` |
| 5. Repairs by hand | `venv/bin/python scripts/patch.py <id>`, then `scripts/rigs.sh <id>` | for keeper, demonic_f, old_m, town_f, veiled, beast_master and fangelder; needed after every build of these |
| 6. Into the game | `scripts/import.sh <id>` | `game/assets/chars/mh/nc_<id>.*` |

- `serve.sh` runs the drawing server only as long as its commands need it and stops it when memory runs short. Never run a build or Blender beside it.
- When a painted face does not sit on the head: `marks.py <id>` draws a measuring sheet, the pairs of points go into `M` in `facefix.py`, then `facefix.py fit <id>` finds the head's own camera and moves the features. Marks must land on the front of the head (`front()`).
- `heads.json`: heads that get more triangles and paint. `rigfix.json`: hems, legs and sleeves the rigger cannot guess.
- Foxes: `foxes.py` draws them in the pose of the old fox, `foxrig.py` puts them on its skeleton.
- Look at the result: `look.sh`, `faces.sh`, `eyes.sh` (pictures of a model), `pose.sh` (in motion), `tear_new.py` (stretched triangles in ten poses), `cost.gd` (triangles, draw calls, time). In the game: `run=cast_test`.
- The approved drawings are in `art_source/npc_cast_v2`; the tools want them as `draw/<id>_<seed>.png`. The dense models (2 GB) are not in the repository.

Models used: FLUX.2 [klein] 4B (Apache 2.0), TRELLIS.2 (MIT), DINOv3 (DINOv3 licence), BiRefNet (MIT), fetched with `dl.sh`.
