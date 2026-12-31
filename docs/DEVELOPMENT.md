# Developer notes

For playing, see the [README](../README.md). The project needs Godot 4.8; the first time it is opened it imports every texture.

## Where things are

| | |
|---|---|
| Rules, realms, pills, prices | `scripts/core/game_state.gd` |
| Spawns, missions, tribulations, breakthroughs | `scripts/core/director.gd` |
| Player, moves, arts | `scripts/actors/player.gd` (jumping and riding: `travel.gd`) |
| Fighting forms | `scripts/actors/form_jian.gd`, `form_dao.gd` and `form_fist.gd` (bare hands) (the moves as key poses, with timing and damage), `blade_forms.gd` (bakes them for every body). After changing a sword pose run `tools/form_rolls.py write` twice (not needed for bare hands), then `tools/form_test.gd`; `tools/form_shot.gd` makes a picture sheet, `tools/fight_shot.gd` one from the game. What was there before is kept in `art_source/sword_forms_v1` and `art_source/fist_combo_v1` |
| Foes and animation | `scripts/actors/foe.gd`, `rig.gd` |
| Terrain and world assembly | `scripts/world/terrain.gd`, `world.gd` |
| Mountain ranges | `scripts/world/massif.gd` (shape), `shaders/mountain_rock.gdshaderinc` (rock, shared with the cliffs of the landmarks) |
| Roads | `scripts/world/roads.gd`, written by `tools/plan_roads.py` (see below) |
| Where the river rises and ends | `scripts/world/river_ends.gd` |
| Azure Cloud Sect | `scripts/world/azure_sect.gd` |
| Summit, tea house, shrine | `scripts/world/inner_valley.gd` |
| Landmarks and the land under them | `scripts/world/landmarks.gd`, `vistas.gd` |
| The Carved Sage | `scripts/world/sage.gd`; the sculpture itself is made by `tools/blender/sage.py` (`blender -b --python tools/blender/sage.py`), modelled on photos of the Leshan and Longmen Buddhas |
| The Long Wall and its garrison | `scripts/world/long_wall.gd` |
| Red Lantern Market | `scripts/world/lantern_town.gd` |
| The five outer sects | `scripts/world/sects.gd` |
| Cultivation and training grounds | `scripts/world/grounds.gd`; how strong each step is: `scripts/core/tiers.gd` |
| The lands behind the sects | `scripts/world/domains.gd` (where: valleys, stops, hunting grounds, water, names), `land_sites.gd` (what stands there), `sect_towns.gd` (their settlements, gates, people, patrols and what stands beside the roads) |
| The outer settlements | `scripts/world/villages.gd` (the five villages and their people), `homestead.gd` (cottages, piers, kilns and other parts) |
| Falling water | `scripts/world/cataract.gd` with `shaders/cataract.gdshader`: ponds, falls, foam and spray |
| Floating isles | `scripts/world/isles.gd`, `sky_isle.gd`, `storm_isle.gd` |
| Shared building parts | `scripts/world/site_kit.gd`, `builder.gd` |
| Cultivation circles | `scripts/fx/taiji.gd` (the inner ten metres, realms 1 to 12), `seal_crown.gd` (the rings of realms 13 to 300), drawn by `seal_art.gd` and `path_seals.gd` |
| HUD and menus | `scripts/ui/hud.gd`; touch: `touch.gd`; guidebook text: `guide.gd` |
| Sound, all synthesised | `scripts/core/synth.gd` |

`-- valley_classic` and `-- sect_classic` build the older valley and sect.

## Rules worth knowing

- **Requirements:** Max Qi 61 to leave Mortal I, ×1.378 a stage and ×49 a realm; Max Health 50, ×1.118 a stage and ×5.66 a realm. From the 13th realm on the qi grows ×1.3 a stage and ×9.2 a realm. 300 realms (`NREALMS`), and their names end with `LAST_QI` and `LAST_BODY`.
- **Grounds** come in 45 steps (`scripts/core/tiers.gd`): which realm opens a step, and how strong it is. In the first eight steps every open ground has a strength and a stage of its own (`Tiers.SHARED`); a path's own ground is as strong as its step begins. After a change run `pace_test` and `grounds_test`.
- **Pace:** `target_secs` says how long a stage takes at the best open grounds with a ×2 method: some 6 hours for the first twelve realms, about 100 minutes for each one after, 500 hours a ladder.
- **Old saves** are carried over from the ladder of 1,012 realms on loading (`_old_need`).
- **Leaps:** `G.leap_need` sets the surplus, `LEAP_MAX` the most stages. Past a requirement gathering runs at `OVERFLOW` (20%).
- **What is gathered stays as it was** through a breakthrough, so `cult` and `bpts` can be below zero after a pill carried you.
- **Body breakthroughs** count lasting health bonuses at their square root (`BODY_BONUS`), pills in full.
- **Gathering speed** is one rate per realm and rises only at a major breakthrough; the ninth stage takes 1.5 times as long as the eighth (`PEAK_TIME`).
- **Foes** have fixed levels per hunting ground. Nothing spawns near a cultivation ground, inside a wall or in deep water.
- **Terrain rows are built on worker threads:** any list they read must exist before `Terrain.generate()` starts them.

- **The splat map** is drawn by `terrain.gdshader` at the scale `World._terrain_mat` hands over. Change the size of the
  land there too, or every road and courtyard is painted in the wrong place.
- **Training and cultivation grounds** (`Grounds.spots`) belong where no foe zone comes near. Keep 45 m or more.

### The lands behind the sects

The world is 2,560 m across (`Terrain.HALF`). The mountains beyond 800 m are cut by the `ways` in `Domains.LANDS`: lines of [x, z, height, half width]. A stop has a frame of its own (`Domains.frame`, +z towards its way in), and `Domains.AT` places its array and ring in it. Stop n of a path is step n of the grounds. After moving anything there, plan the roads and run `tools/lands_test.gd`.

### Roads

`tools/plan_roads.py` lays them; never edit `roads.gd` by hand. After moving a town, sect, landmark or ground:

    godot --headless -s tools/road_survey.gd -- DIR
    python3 tools/plan_roads.py DIR [picture.png] [--lands]
    godot --headless --fixed-fps 60 -s tools/roads_test.gd

With `--lands` every road inside the old lands stays as it is, and only those behind the sects are laid anew.

## Checks

Add `--headless --audio-driver Dummy --fixed-fps 60 --path .` to the first two kinds. Set `XDG_DATA_HOME` to a scratch folder to stay away from real saves, and to run several side by side.

| Start with | Tests |
|---|---|
| `-s tools/<name>.gd` | `leap_test`, `valley_test`, `sights_test` (parts `sights`, `sects`, `ground`), `roads_test` (parts `walk`, `rest`), `wall_test` (the Long Wall walked end to end, the market's streets), `grounds_test`, `lands_test` (the lands behind the sects), `azure_sect_test`, `isles_window`, `gait_test`, `hero_test` |
| `-- run=<name>` | `body_test`, `seal_test`, `regen_test` (add `part=kills`, `part=quiet`, `part=0`, `part=50` or `part=100` to run its parts side by side), `quest_test`, `crew_test` (the assistants; `part=work`, or `part=menu` with a display for pictures), `travel_test`, `blade_test`, `lake_test`, `valley_fight`, `towns_test` (every settlement: people stand free, patrols walk, guards attack where they should) |
| `-- run=<name>`, needs a display | `cast_test`, `garrison_test`, `moves_test`, `bug_test`, `pills_test` (pills, meridians, blood stones and their display), `steady_test` (the circles turn without pulsing); `perf` (frame times per place), `draw_census` (what is drawn, by distance), `place_shot`, `vista_shot`, `map_shot`, `sword_shot`, `seal_shot` (pictures) |
| `-- autotest fast`, needs a display | a scripted play-through, pictures in `shots/play_*.png` |

## Saves

One file per character in `user://saves/` (on Linux `~/.local/share/godot/app_userdata/Nine Cloud Peak/saves/`). Bug reports go to `bugs/` when the game runs from the project.

## Windows and Mac builds
`tools/release.sh notes.txt` exports both from the same commit, zips them, uploads them to the `v0.1-test` release and posts the newest patch note.
It needs the Godot 4.8 export templates for Windows and macOS (`macos.zip`). The Mac app is universal and carries an ad-hoc signature only: it is not
notarized, so players have to allow it once by hand. Apple silicon needs `import_etc2_astc` in `project.godot`.

## Android build
`tools/build_android.sh APK-BUILD-1 1` (name, version code: raise the code for every new build) writes `build/android/<name>.apk`, signed, arm64 only.
It exports from a mirror in `~/.cache/ncp-android/project` with phone-sized textures, so this folder's imports stay untouched. The signing key is in
`~/Android/keystores/`: keep it, updates must be signed with the same key. It is never committed.

- `scripts/ui/touch.gd` holds the touch controls and the key-hint rewording. `-- touch` turns them on on a PC (add `--rendering-method mobile`).
- `tools/touch_test.gd` drives them with fake fingers: `-- touch run=touch_test part=play|menus|people out=<dir>`.
- Phones start with interface size 1.5, PS2 lighting, low shadows and a 60 fps cap, and draw buildings to 560 m and trees to two thirds of the usual distance (`Atmosphere._phone_range`); "Enhanced" lighting needs the desktop renderer.
- Looping sounds need one spare sample after `loop_end` (`synth.gd`): the mixer reads it, and Android crashes without it.

## Characters

The MakeHuman players (`hero_*`) wear single-layer practice tunics, rolled or bound sleeves, tied sashes and loose trousers. The crossing lapel and peak emblem are drawn directly on the tunic in `shaders/fabric.gdshaderinc`. The travel outfits take their accents from the realm. The righteous path uses longer white uniforms, the demonic path uses raised collars and uneven hems, and the beast path uses short hunting tunics and shin wraps.

For the eight `hero_*` outfits, `tools/makehuman/portrait.py` sculpts the face around the fitted eyes before Blender reduces the visible body mesh. The head and neck share one continuous surface. Painted vertex colours shade the sockets, lips and hairline over the skin texture. The swept hair and loose temple strands are built in `hair.py`. Run `godot --headless --path . -s tools/hero_test.gd` to check the imported uniforms and player animations.

The heroes without a path are `mc_fighter` (male) and `mc_fighter_f` (female): Meshy AI models of 25k triangles, fitted with the game's skeleton, separate fingers, moving coat panels and a ponytail by `tools/meshy/rig_fighters.py`. Setting `Outfits.MALE_DEFAULT` or `FEMALE_DEFAULT` to `""` goes back to `hero_m` / `hero_f`. The earlier pair (`mc_cultivator`, `mc_cultivator_f`) is kept in `art_source/meshy_v1`.

Heroes on a path are `mc_righteous`, `mc_beast` and `mc_demonic` (`_f` for women), also Meshy models of 25k triangles: `tools/meshy/rig_paths.py` keeps Meshy's joints, body and finger weights and hangs the skirt, coat and ponytail on moving chains. `Outfits.PATH_MODELS := false` goes back to `hero_m_<path>` / `hero_f_<path>`. A path's own dance, flip or roll is a clip named `<move>_<path>_F` or `_M` (`Dance_beast_F`); `Rig.own()` falls back to the shared one. Check with `-- run=moves_test male path=beast` and `tools/gait_test.gd`.

Walking, running, idling, guarding and fighting are motion capture of real people, converted by `tools/mocap` (`clips.py` -> `clips.json` -> `tools/build_mocap.gd` -> `assets/chars/mocap.res`), laid over the UAL library under the same clip names and with the same hit moments. Clips ending in `_F` (women) or `_M` (male heroes) are their own versions, from the Meshy exports in `tools/mocap/meshy` and `meshy_m`; `Rig.own()` picks them. `Rig.gait()` matches the stride to the body's speed. `tools/motion_shot.gd` draws film strips.
Motion credits: Open Motion Project by ACCAD / The Ohio State University (CC BY 3.0, adapted). Other data used in this project was obtained from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. The CMU recordings may be used in a game but not resold as data.

### The people of the valley (`nc_*`)
Everyone who is not the player has a model of their own in `assets/chars/mh/nc_<id>.gltf`: about 12,000 triangles, one surface, one 1024 px sheet that holds body, clothes, hair and headgear. `scripts/actors/cast.gd` says who wears which model, what they hold, how tall they are and which glow they have; `Cast.look("<id>")` gives the look for `Rig.setup()`. `Cast.villager()` picks a body that suits a trade and dyes the clothes: vertex colour red marks the cloth that `shaders/cast.gdshader` may dye. The foxes are `assets/chars/nc_<fox>.glb`.

`tools/cast` makes them (see its README): a drawing made from one of the heroes, a dense 3D model of that drawing, then `build.py` reduces it to 12,000 triangles (more on face and hands), unwraps it and paints it from the drawing and three painted views, and `rig.py` puts it on the game's skeleton with weights lent by the hero it was drawn from. Robes and coats hang on twelve `cl_skirt` chains, long hair on `cl_hair0`, both moved by `ClothSim`.

Twelve foes seven metres away, shadows included (`tools/cast/cost.gd`): 222,000 triangles and 94 draw calls; the MakeHuman cast took 418,000 and 638. Putting one in the world takes 0.4 ms instead of 3.5.
`-- run=cast_test [out=<png>] [people] [warn]` checks every body, clip and move and draws them all on one sheet.

### The MakeHuman cast
The first cast is kept in `art_source/npc_cast_v1` and is no longer in the game (its README tells how to bring it back); the outfits `hero_*` below still live in `assets/chars/mh/` (one `.gltf` per character, shared textures in `tex/`). To change or add one:
1. Edit the `CAST` table in `tools/makehuman/build_chars.py` (body macros, skin, brows, eye colour), the
   `HAIR` table (style and beard) and `OUTFIT` (clothes).
2. `blender -b -P tools/makehuman/build_chars.py -- <id> [<id>...]` (no ids rebuilds everyone).
3. `godot --headless --path . --import`, then `python3 tools/makehuman/patch_imports.py` (adds the retarget
   settings to new imports) and `python3 tools/ps2_textures.py`, then delete the changed characters' old imports
   (`.godot/imported/<id>.gltf-*.scn` and `*.md5`) and import again. For players and disciples the builder embeds a buffer digest in the `.gltf`, so a normal reimport picks up geometry changes.
4. Check the clothes in motion: `xvfb-run -a godot --audio-driver Dummy --path . -s tools/outfit_shot.gd -- <id>...`
   writes contact sheets (ten moves, front and back) to `shots/outfit_<id>.png`.
5. Use it with `mh = "<id>"` in a look dictionary (`Rig.setup`).

Outfits by path: the player wears `hero_<m|f>` until choosing a path, then `hero_<m|f>_<righteous|demonic|beast>`
(cuts in `OUTFIT`, colours per path and leaning in `scripts/actors/outfits.gd`). Below the sash every robe and skirt is
cut into panels (`LAYOUTS` in `hanfu.py`) on their own cloth chains; the game swings each front and back panel with
its own thigh, so legs move panels aside instead of pushing through them.

Needs Blender 4.2+ with the MPFB extension and the MakeHuman CC0 system asset pack (installed into MPFB's
user data folder: `~/.config/blender/<ver>/extensions/.user/user_default/mpfb/data`). Hats, topknots,
headbands and the demon mask are generated in `rig.gd` and fitted to each head at load.

## The PS2 look
The whole game is built to look like a gritty early-2000s PS2 action game:
- **Rendering** (`Atmosphere._present`): the 3D image is drawn at about 448 lines, then upscaled with hard
  edges. `shaders/ps2.gdshader` grades it muted and contrasty, with a green-grey shadow tint and crushed
  blacks. It adds film grain, a vignette, colour bleed, 15-bit colour with an ordered dither and faint
  scanlines. It also drains the colour toward red-grey when the player is badly hurt.
- **Lighting and air:** vertex lighting throughout (`force_vertex_shading`), filmic tonemap, an overcast sky
  with two scrolling cloud layers (`shaders/sky.gdshader`), close grey-green fog, hard 2048 px shadows.
  "Enhanced" lighting (the PC default) adds SSAO, SSIL and volumetric light; phones use the flat PS2 lighting.
- **World surfaces** (`Mats.pbr` → `shaders/ps2_surface.gdshaderinc`): albedo only, without normal or
  roughness maps. Two stand-ins for the baked lighting of the era:
  - grime blotches and vertical rain streaks from a global noise texture
  - contact shadows that darken walls and posts where they meet the ground (a global terrain height map;
    both globals are set in `Mats.setup_globals`)
- **Terrain** (`shaders/terrain.gdshader`): albedo-only layers with noisy, hard-ish splat edges, desaturated
  cliff rock with moss, damp dark banks and two scales of grime.
- **Vegetation:** grass is sparse crossed alpha cards with a generated blade texture, drawn within about 45 m.
  Tree leaves are muted, with no normal maps or translucency.
- **Water:** a murky translucent plane with scrolling ridged ripples, a flat sky sheen, grey bank foam and
  depth-darkening.
- **Characters:** heroes use about 25k triangles, everyone else about 12k in a single surface. The notes below are about the MakeHuman models:
  - the visible body including the head uses about 4,900 triangles for players and 3,200 for disciples. Other NPCs use MakeHuman's low-poly proxy mesh (`male1591` / `female1605`, ~2.8k triangles). The
    clothes are still tailored on the full base mesh, and the skin they always cover is dropped from the
    proxy. Under long robes and skirts that includes the legs; those characters wear knee boots instead.
  - solid sculpted hair (`tools/makehuman/hair.py`) instead of alpha cards: a helmet cap over the skull with
    an angled hairline, plus a ponytail, braid or long loose hair on a `cl_hair` chain that swings in the
    cloth sim. Beards are solid too: a drooping moustache and a chin beard on a `cl_beard` chain.
    `shaders/hair_ps2.gdshader` paints strands and a shine band along the UVs.
  - the eyes use low-poly meshes. Players and disciples have a small catchlight and muted iris colours.
  - Cycles bakes ambient occlusion into vertex colours for fabric, hair and unpainted skin
  - fabric uses stepped shadows. Practice uniforms have minimal wear, while other robes pick up grime and dust from the ground.
- **Textures:** `python3 tools/ps2_textures.py` caps every 3D texture's import size: 256 px, 128 for eyes,
  brows and fabric. Run it after adding textures, then reimport. FX use small posterised textures with
  nearest sampling.
- **UI** (`Hud`):
  - **Canvas:** everything is laid out on a 1080-line canvas and rendered at 540 lines in a SubViewport,
    then scaled up with nearest filtering. Mouse and key input is pushed into it, scaled to match.
  - **Text:** body text uses Fusion Pixel 12 at exact multiples, with drop shadows. Titles keep the brush
    and serif fonts.
  - **Panels:** generated pixel-art nine-patches: a gold-bevelled frame with corner studs, small slot
    frames, and a highlighted row with a ▶ cursor for menus.
  - **Screens:** title (letterboxed logo, PRESS ANY KEY, then the menu), NOW LOADING with a segmented bar,
    a centred pause box, framed area banners and dialogue boxes.

## Hanfu and cloth
`tools/makehuman/hanfu.py` tailors the clothes to each body during the build. The `OUTFIT` table in
`build_chars.py` picks the outfit:
- `robe`: a long wrap robe, left lapel over right, with a white inner collar, hem and closure trims, a sash
  with knot and ribbons, wide/mid/narrow sleeves, an optional jade pendant, boots and trousers.
- `ruqun`: a short wrap top under a chest-high pleated skirt, with an optional gauze shawl (`pibo`).

The body skin the clothes always cover is masked off. Skirts, sleeves, ribbons, shawls and pendants get
`cl_*` bone chains, which `scripts/actors/cloth_sim.gd` simulates in game (Verlet):
- pulled softly toward the animated pose
- pushed out of leg and torso capsules
- skirt chains tied in a ring, hung from the waist (they turn with the hips but don't tilt with them)
  and partly carried by both thighs, so panels in front of a striding leg move with it
- hair and beard chains hang from the head
- paused off-screen and beyond 16 m

`--preview` on the build renders Cycles turnarounds to `shots/blend_<id>_*.png`.
`godot --path . -s tools/cloth_shot.gd -- <ids>` runs characters around to check the cloth (`nocloth` turns
the sim off). Fabric materials are `shaders/fabric*.gdshader` (damask, fret trim, twill weave, sheen); their
textures come from `python3 tools/gen_fabric.py`.
