# Nine Cloud Peak 九霄峰

A small wuxia / cultivation action game in Godot 4.8. Rise from Body Tempering to Golden Core in the Azure Cloud Sect's valley, then face the Crimson Elder on the Summit of Severed Clouds. entirely made with ai

## Run
    godot --path ~/Projects/nine-cloud-peak

(Godot 4.8 lives in `~/.local/opt/godot/`, linked as `~/.local/bin/godot`.) The first launch imports assets, which takes a few minutes. After that the world builds in about 8 seconds.

## Options
Pause → Options: mouse, UI scale (60–125%), master / effects / ambience / music volume, screen shake, fullscreen, FPS meter.
Options → Graphics: render resolution (448 lines PS2 default, 720p, 1080p, native), upscaler (bilinear, AMD FSR 1.0, FSR 2.2),
anti-aliasing (FXAA, TAA, MSAA 4×), lighting (PS2 flat or Enhanced: SSAO, SSIL, volumetric light, soft shadows), shadows, view distance, model detail, frame limit, retro PS2 filter, glow, VSync.
DLSS is not available: Godot has no built-in support, and the one third-party plugin (godot-latency-upscaling) supports Godot 4.7 only.
Profiling: `godot --path . -- profile` prints frame times at several spots and with each system switched off.

## Controls
| | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | sticks |
| Strike (3-hit combo; in the air: dive) | LMB | X |
| Guard (tap just before a hit to parry and reflect bolts; you can step slowly while guarding) | RMB | LB / LT |
| Walk (hold) | Left Alt | Tilt the stick lightly |
| Emotes: dance / flip, different for her and him (moving or striking breaks them off) | N / J | |
| Dodge (tap) / sprint (hold). In the air: Air Dash (QC). While striking: Gale Lunge (Foundation). Again mid-roll: Shadow Step (Golden Core) | Shift | B |
| Jump / double jump (Qi Condensation) / third press mounts the flying sword (Foundation), or a cloud if the blade is sheathed (Nascent Soul) | Space | A |
| On the sword: hold to rise / hold to sink (it holds altitude when you let go; sink to the ground to step off). Double-tap forward for full speed; Shift still rolls and you stay on the blade | Space / Ctrl | A / RB |
| Qi Palm · Mountain Fall · Flying Swords | Q · E · R | D-pad ← ↑ → / RT for Q |
| Meditate · Train body · Break through (channelled; move to abandon) | C · T · B | Back · L3 · D-pad ↓ |
| Speak / lock on | F (middle mouse to lock) | Y / R3 |
| Pills (heal, qi, essence, calm) | 1 2 3 4 | |
| Techniques: Iron Mountain Fist · Dantian Burst · Blood-Boiling Art · Qi Pressure | Z · X · V · G | |
| Open a chest / gather a herb | F | Y |
| Cultivation record · inventory · pause | Tab · I · Esc | Start |
| Map (1 herbs, 2 foes) · sheathe / draw blade | M · Y | |
| Quest log (also in the pause menu and the cultivation record) | L | |
| Guidebook · debug menu · bug report | H · F9 · F8 | |

## Loop
A long, grindy climb (systems loosely inspired by Roblox cultivation games, all names and content original; tables live in `scripts/core/game_state.gd`):

- **Qi ladder:** 12 realms × 9 stages (Mortal → Golden Immortal). Requirements grow ×1.45 per stage and ×2.8 more per realm (body ×1.34 / ×2.6), and the base time per stage grows exponentially too (40 s × 1.08 per stage for qi, × 1.07 for body), so each breakthrough takes longer than the last; kill essence shrinks at the same rate. Numbers are shown as K/M/B/T/Qa…. Meditate (C) to gather qi and refine essence from kills. The last stage of every realm calls a lightning tribulation. Arts and movement still unlock at Qi Condensation and Foundation.
- **Body ladder:** 12 body realms × 9 stages (Skin Tempering → Undying Body), raised by training (T), landing hits, taking blows and kills. Health comes mostly from the body, strike mostly from qi.
- **Foes grow with you:** foes spawn at your Qi level plus a zone offset (camp −2 … Frost Pass +4, with minimums), and their body matches their qi. Neglecting either ladder makes fights harder. Essence per kill is a share of a stage at the foe's own rank.
- **Qi zones** (meditation ×, needs a Qi realm): Sect Spirit Array ×2, Whispering Pine Glade ×4 (QC), Sunken Ley Font ×10 (Foundation), Summit Golden Array ×25 (Golden Core), Cloud Sea Terrace ×80 (Spirit Severing; floats east of the sect, reach it on the sword).
- **Body zones** (training ×, needs a Body realm, otherwise it only hurts): Sect Training Yard ×1.5 (dummies), Cold Torrent Ford ×3, Ember Spring ×6, Scorched Ridge ×15, Frost Pass ×40.
- **Fatigue** 0–100: training raises it, meditating and resting lower it, death sets it to 100. No breakthroughs above 20; at 100 body gains halve. Calm Spirit Pill (4) or tea clears it.
- **Breakthroughs** are channelled (B): their time grows per level and is cut by breakthrough speed. They cost qi (qi ladder) or health (body), 25% of the pool plus 5% per stage and 1.5% per realm (+15% before a tribulation), and you resume meditating or training afterwards. Stage leaps can skip several stages (each further one at half the odds) and say how many.
- **Foes:** stuns weaken with each stun in quick succession (no stunlocking); elites and the Crimson Elder are immune. Foes respawn every 4-12 s; elites return after 5 minutes, the Crimson Elder after 4, and he gives up the chase 55 m out. NPCs with a job wear a floating marker. Sword flight speeds up with your max qi (up to ×4).
- **Paths** (from Qi Condensation; each forks again at Foundation): Righteous (Elder Wen): unbroken cultivation up to ×3 and renown boosts qi; Beast (Elder Wen): a beast core refined at the alchemist, ×1.48 qi each at ten times the stones; Demonic (the Veiled Man at the Sunken Shrine): more health, damage and stones, infamy adds health, blood stones from kills and dark contracts burn for a ×2+ surge.
- **Reputation:** sect missions give renown; killing the valley guards at the guard post (who never start fights) or doing dark contracts gives infamy.
- **Cultivation methods** (Archivist Shen, merit): Cloud-Drinking (more qi, slower barriers), Barrier-Piercing (the reverse), Still Water (even), each in 5 tiers gated by realm.

- **Gear** (inventory, I): sword (strike), robe (health), pendant (qi), ring (breakthrough speed), weights (training). Six tiers (Bronze/Iron … Star-Jade/Starfall) at ×1.2–×8 (weights ×1.25–×18), dormant below their realm. A better find replaces the worse, duplicates are melted for stones. Forge-master Bo in the training yard sells weights and the first two tiers of sword and robe; the rest comes from chests, elites and the wardens.
- **The outer lands:** the map is 1792 m across. Four passes lead through the valley wall to a ring of six settlements (villagers talk about whichever sects weigh on them, by distance to each sect's home), Red Lantern Market (Peddler Gao: pills and low-tier gear), and two rival sects, the Blood River Sect (west) and the Iron Fang Hall (east), with their own disciples. Foes and villagers more than 170 m away sleep.
- **Day, night and weather:** 50-minute day (25 min day, 25 min night) from the play clock; weather drifts every 3-7 minutes between clear, foggy, rain, heavy rain and thunderstorm (rain, wet ground, darker sky, distant lightning). Debug menu can set both.
- **Lights:** every town has a beacon tower, edge braziers and a lantern over each door; rival compounds have twin beacons and gate fires; the sect gate, tea house, guard post, bandit watchtower, shrine (ghost fire) and summit (blood fire) are lit. All lanterns also draw a far glow (shaders/halo.gdshader, scripts/world/glow.gd: one MultiMesh) that keeps a minimum size on screen, so lit places show from across the map at night.
- **Crimson Elder:** far stronger (about 20× the health, ×3 the hit, armour, three phases at 2/3 and 1/3 health that call blood disciples and raise his damage ×1.35 each, nova and blink, killing-intent slow).
- **Qi Sense** toggles with K; when on, the best qi zone and training ground for your level are marked ★ on the compass and stand under pillars of light.
- **Herb Gathering** is its own mastery (gathering speed, older herbs, double finds); every mastery now caps at 300 (Sage 150, Saint 200, Immortal 250, Transcendent 300).
- **Speed:** body stages raise running speed (+0.6% each), max qi raises flight speed; - / = set your pace (20–100% of the speed you have gained); Heaven's Wrath cuts all movement by 90%.
- **Spawns** never appear within 14 m of a qi zone or training ground (only foes drawn by cultivation come close). The Cloud Sea Terrace and other built ground count as land for sword and cloud flight.
- **Frost Pass:** snowfield (terrain shader snow_zone, snow caps above ~165 m) and snowfall; three spawn zones (pass, pass_low, pass_high) with Rime Foxes (frostbite slow) and Frozen Wraiths (ice bolts, ice nova), up to 17 foes, respawning every 4-5 s; they count for Hold the Frost Pass. The summit arena has a broken ring wall, colossal guardian statues at the gate, blood banners, a burning rune circle and four blood-fire beacons.
- **Endless ladder:** 1,012 qi and 1,012 body realms (9 stages each). The first 12 are named by hand; the rest are composed (e.g. Starfall Sovereign, Starsteel Body). Past Golden Immortal growth eases (qi requirements ×1.075 a stage, body requirements, health and damage ×1.0375, time ×1.0005) so every number stays finite; numbers beyond 1e36 show as 1.23e45.
- **Fixed foe levels:** every hunting ground has its own level range (camp 0–5 … Frost Pass 42–54); foes no longer scale with you. The map marks each ground ⚔ Lv lo–hi, coloured easy / your match / beyond you, and walking in shows the range.
- **Floating Isles** (scripts/world/isles.gd): a pair of sky islands for every realm from Void Refinement on, up the whole endless ladder: a cultivation isle (qi array and proving ring that need that realm; qi ×80·2.2^(realm−5), body ×6·1.9^(realm−2), gentler past realm 12) and a hunting isle across a bridge (foes of exactly that realm, Lv 9r–9r+8). Only the isles from one realm below yours to two above exist at a time, so they appear as you climb. Big signs and beacons show each isle's realm, bonuses and foe levels from far off.
- **Waystones** (fast travel, major places only): the sect, the valley crossroads, every settlement and every cultivation isle. Touch one to attune; travel to any attuned stone (not in a fight or a tribulation).
- **Path halls** (outer lands): Hall of Radiant Virtue (Righteous, south), Abyssal Lotus Pavilion (Demonic, north), Wildroar Den (Beast, east). Walled compounds with hall, pagoda, beacons, waystone, a master (Master Qinghe, Madam Yexue, Old Hu) and five disciples. Their meditation terrace (×30) and proving ring work only for that path; the master takes in the pathless (Qi Condensation+) and sells a 15-minute blessing (×1.5 breakthrough speed / strike / health) for merit.
- **Tribulations (regular):** 8 + 1.5×realm strikes (max 20), one every 1.35 s easing to 0.8 s, 1.05 s warning circles, one bolt per strike and later up to 1 + realm÷2 (max 5), each 19% of max health. Fleeing into the sky still brings Heaven's Wrath with its harsh numbers (24% hits, ×3 bolts, half the warning).
- **Stamina:** 100, refilling 26/s after 0.5 s. Roll 25 (−3 per Cloud Step level), Air Dash 20, Gale Lunge 18, Shadow Step 22 (+6 qi). Four dodges in a row, then about one a second.
- **Movement:** Body realm adds 4% run speed per realm. Air Dash, Gale Lunge, Shadow Step and Cloud Soaring open with the Qi realms; you can step while guarding and steer while striking.
- **Chests:** 28 (13 in the valley, 15 out beyond the passes) (Weathered, Bronze-Bound, Treasure), richer in harsher places (the summit, the ridge, the pass, the cloud terrace). They refill after 5, 12 or 30 minutes of play.
- **Herbs:** eight herbs in four natures (Earth, Heaven, Yin, Yang) glow in patches. F gathers (takes a few seconds; Beast path twice as fast). Age (1-year … 100,000,000-year, nine tiers, each older one rarer) rolls from the place and your harvest mastery. The Beast path can eat herbs raw for a qi boost. 23 patches (12 more added: valley and outer lands, older further out).
- **Harvesting assistants:** Herb-mistress Yun (by Alchemist Lu) gives three tasks (gather 12 herbs, hand over six 100-year+ herbs, drive off 15 fox spirits); each hires an assistant. Assistants gather from ready patches on their own; each gathers once every 10 s, so the full crew makes 3 harvests every 10 s. Their popups are see-through and give way to other messages.
- **Alchemy** (Alchemist Lu's cauldron): every pill has its own recipe of four named herbs, listed at the cauldron with how many you carry. Five recipes boost breakthrough speed, qi, training, strike and health, or clear fatigue. The grade (Low, Middle, High, Expert, Master, Peak: ×1.3–×4.5) follows from herb age alone: 1, 10, 100, 1,000, 10,000, 100,000 years and older (mixed ages: the average, rounded down). Alchemy mastery makes every pill stronger and last longer, up to an hour, and fail less often. You can have 1 + body realm ÷ 3 elixirs active at once. New: Swift Wind (speed) and Stone Skin (toughness) elixirs. Stat pills are timed now: Ox-Blood Vitality (max health), Qi Sea (max qi) and Tiger Fang (strike). Their strength (1 + 0.12·(q/40)^0.7) and duration (2 min·√(q/40), max 60 min) grow with the brew's quality q = herb ages × alchemy mastery. The old permanent pills and their bonuses are gone; anyone who took more than ten permanent health or qi pills glows bright pink for ever.
- **Techniques:** manuals dropped by particular foes or found in chests. Qi Sense (Rogue Disciples; shows foe ranks and health, and puts zones on the compass), Iron Mountain Fist (Valley Guards), Dantian Burst (Iron Tiger Wu), Blood-Boiling Art (Shadow Assassins), Qi Pressure (the Renegade Sect Master). Each has a requirement before you can use it.
- **Foes with techniques:** Rogue Disciples throw qi bolts; Shadow Assassins vanish and reappear behind you for a backstab; Blood Cultivators' bolts heal them and they detonate when you close in; Iron Tiger Wu leaps and bursts at the camp; the Renegade Sect Master's pressure slows you while he blinks and fans swords; the Ember Warden (ridge) burns and the Frost Warden (pass) slows with novas. Elites show a health bar and drop gear.

Missions, pill prices and drops scale with your realm. The Crimson Elder comes to the summit at Golden Core I.

## Characters and saves
Every character has a name and their own save in `user://saves/<id>.json` (on Linux `~/.local/share/godot/app_userdata/Nine Cloud Peak/saves/`).
The title screen has Continue (the most recently played), New Cultivator (name + swordsman/swordswoman) and Characters
(play, rename, delete). Pause → Save and return to title switches characters. The old single `save.json` was moved in as
"Wanderer" (the original is kept as `save_pre_slots.json`).

## Dev tools
- **F9** in play opens the debug menu: realms, body, stats, path, items, gear, techniques, god mode, teleports, elites, tribulation, storm, chests and story flags.
- `godot --path . -- autotest`: a scripted play-through that saves screenshots to `shots/play_*.png` (your save is backed up and restored; audio is muted, and runs should add `--audio-driver Dummy`).
- `godot --path . -s tools/world_shot.gd -- <view>`: world screenshots. `tools/char_shot.gd [-- head]`: character previews.
- `godot --path . -s tools/mh_shot.gd -- hero_m elder ...`: MakeHuman cast previews (poses and head close-ups) in `shots/mh_*.png`.
- Add `nomh` after `--` to any run to fall back to the old mannequins (handy for A/B checks).

## Characters (MakeHuman)

The players and disciples wear single-layer practice tunics, rolled or bound sleeves, tied sashes and loose trousers. The crossing lapel and peak emblem are drawn directly on the tunic in `shaders/fabric.gdshaderinc`. The travel outfits take their accents from the realm. The righteous path uses longer white uniforms, the demonic path uses raised collars and uneven hems, and the beast path uses short hunting tunics and shin wraps.

For the eight player outfits and three disciples, `tools/makehuman/portrait.py` sculpts the face around the fitted eyes before Blender reduces the visible body mesh. The head and neck share one continuous surface. Painted vertex colours shade the sockets, lips and hairline over the skin texture. The swept hair and loose temple strands are built in `hair.py`. Run `godot --headless --path . -s tools/hero_test.gd` to check the imported uniforms and player animations.

The heroes without a path are `mc_fighter` (male) and `mc_fighter_f` (female): Meshy AI models of 25k triangles, fitted with the game's skeleton, separate fingers, moving coat panels and a ponytail by `tools/meshy/rig_fighters.py`. Setting `Outfits.MALE_DEFAULT` or `FEMALE_DEFAULT` to `""` goes back to `hero_m` / `hero_f`. The earlier pair (`mc_cultivator`, `mc_cultivator_f`) is kept in `art_source/meshy_v1`.

Heroes on a path are `mc_righteous`, `mc_beast` and `mc_demonic` (`_f` for women), also Meshy models of 25k triangles: `tools/meshy/rig_paths.py` keeps Meshy's joints, body and finger weights and hangs the skirt, coat and ponytail on moving chains. `Outfits.PATH_MODELS := false` goes back to `hero_m_<path>` / `hero_f_<path>`. A path's own dance, flip or roll is a clip named `<move>_<path>_F` or `_M` (`Dance_beast_F`); `Rig.own()` falls back to the shared one. Check with `-- run=moves_test male path=beast` and `tools/gait_test.gd`.

Walking, running, idling, guarding and fighting are motion capture of real people, converted by `tools/mocap` (`clips.py` -> `clips.json` -> `tools/build_mocap.gd` -> `assets/chars/mocap.res`), laid over the UAL library under the same clip names and with the same hit moments. Clips ending in `_F` (women) or `_M` (male heroes) are their own versions, from the Meshy exports in `tools/mocap/meshy` and `meshy_m`; `Rig.own()` picks them. `Rig.gait()` matches the stride to the body's speed. `tools/motion_shot.gd` draws film strips.
Motion credits: Open Motion Project by ACCAD / The Ohio State University (CC BY 3.0, adapted). Other data used in this project was obtained from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. The CMU recordings may be used in a game but not resold as data.

The cast lives in `assets/chars/mh/` (one `.gltf` per character, shared textures in `tex/`). To change or add one:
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

### Bug reports
Press **F8** anywhere in the game, or choose *Report a bug* in the pause menu. The game pauses and keeps the
current frame. Type what happened, pick a category and save. Each report goes to `bugs/<date-time>/`:
- `report.md`: your note plus a snapshot of the game state (mode, player position and state, camera,
  realm and mission, nearest foes and their AI state, fps and GPU time) and the last 60 log lines
- `shot.png`: the captured frame

`bugs/INDEX.md` lists every report as a checkbox. Running from the project writes to `bugs/` in the
project; an exported build writes to `user://bugs`. Smoke test: `godot --path . -- run=bug_test`.

### PS2 style
The whole game is built to look like a gritty early-2000s PS2 action game:
- **Rendering** (`Atmosphere._present`): the 3D image is drawn at about 448 lines, then upscaled with hard
  edges. `shaders/ps2.gdshader` grades it muted and contrasty, with a green-grey shadow tint and crushed
  blacks. It adds film grain, a vignette, colour bleed, 15-bit colour with an ordered dither and faint
  scanlines. It also drains the colour toward red-grey when the player is badly hurt.
- **Lighting and air:** vertex lighting throughout (`force_vertex_shading`), filmic tonemap, an overcast sky
  with two scrolling cloud layers (`shaders/sky.gdshader`), close grey-green fog, hard 2048 px shadows.
  There is no GI, SSAO or volumetrics.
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
- **Characters:** heroes use about 20–22k triangles, disciples about 13k, and most other characters about 6–8k.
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

### Hanfu and cloth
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

## Windows build

`godot --headless --path . --export-release "Windows Desktop" build/windows/NineCloudPeak.exe` (needs the 4.8 export
templates in `~/.local/share/godot/export_templates/4.8.stable/`). It leaves out `tools/`, `shots/` and `bugs/`. The
F9 debug menu stays on for testers. F8 bug reports go to `%APPDATA%\Godot\app_userdata\Nine Cloud Peak\bugs`.

## Android build
`tools/build_android.sh APK-BUILD-1 1` (name, version code: raise the code for every new build) writes `build/android/<name>.apk`, signed, arm64 only.
It exports from a mirror in `~/.cache/ncp-android/project` with phone-sized textures, so this folder's imports stay untouched. The signing key is in
`~/Android/keystores/`: keep it, updates must be signed with the same key. It is never committed.

- `scripts/ui/touch.gd` holds the touch controls and the key-hint rewording. `-- touch` turns them on on a PC (add `--rendering-method mobile`).
- `tools/touch_test.gd` drives them with fake fingers: `-- touch run=touch_test part=play|menus|people out=<dir>`.
- Phones start with interface size 1.5, PS2 lighting, low shadows and a 60 fps cap; "Enhanced" lighting needs the desktop renderer.
- Looping sounds need one spare sample after `loop_end` (`synth.gd`): the mixer reads it, and Android crashes without it.

## Eepy batch 1
- Weather: clear skies ~74% of the time, rain (any kind) ~23%, fog the rarest (~3%).
- The Crimson Elder's arena forces a thunderstorm with lightning striking the stones while you stand in it.
- Foes no longer show levels anywhere: the map shows their qi and body realms (hunting grounds and foe dots). Map key 3 / the ★ button: ring the best qi pool, training ground and hunting ground for any major realm.
- Training fatigue builds at 45% of the old rate.
- Flight is always on the sword (no cloud). Path hall masters stand on their hall floor. Debug menu: Respawn boss.
- The body ladder runs on past Undying Body IX (Starsteel Body and beyond).

## Eepy batch 2: breakthroughs at any time
- No breakthrough bars. Press B whenever you like: the odds are (gathered ÷ need)³ (50% of the need ≈ 12%), shown on the HUD. Shift+B forces the body ladder. Failing scatters a quarter of what you gathered, hurts and adds 35 fatigue.
- Gathering never stops: past the need it goes on at 35% speed, the surplus raises max qi / max health (+10% per need's worth, up to +90%), and at the breakthrough the leftover carries you through further stages (qi: up to the next tribulation; body: unlimited).
- Qi Sea and Vitality pills multiply breakthrough power, so heavy alchemy can skip stretches of the ladder.
- Pace: a stage takes 40 s at first at the best grounds, 4.2% longer each stage, ~54 min by Golden Immortal IX, then the endless ladder carries on from there, 0.05% longer each stage (its ninth stages: 34 min at realm 13, 51 min at 100, 5 h at 500, 51 h at 1,012); poorer grounds are proportionally slower. Hunting keeps its old worth.

## Eepy batch 3
- Herb-specific recipes (e.g. Barrier-Breaking: 2 Mountain Ginseng + 2 Stoneroot Tuber); the cauldron lists each pill's herbs in green (enough) or red (missing).
- Swimming mastery (泳): +1% swim speed per level, raised by swimming (faster while sprinting).
- Circles: `scripts/fx/seal_art.gd` holds the pathless symbols, `path_seals.gd` those of each path, `shaders/cultivation.gdshader` the rims and glow. All on one sheet: `godot --headless --path . -s tools/seal_sheet.gd [-- righteous|demonic|beast]`.
- Standing, jumping, falling, landing and sword-riding poses of the player: `scripts/actors/travel.gd`, baked per hero. Check: `godot --headless --fixed-fps 60 --path . -- run=travel_test`.
- Sword combos: `scripts/actors/blade_forms.gd` bakes the jian and dao swings per hero from key poses; `scripts/fx/blade_trail.gd` draws the trail; timings and damage are `COMBO` / `COMBO_DAO` in player.gd. Check: `godot --headless --fixed-fps 60 --path . -- run=blade_test`.
- Gambling: Gambler Qian at Red Lantern Market. Three-dice Big/Small (1:1, triples lose) or a Triple (30:1), and stone gambling: buy a rough spirit stone and cut it (mostly duds; chips, veins, cores, ancient herbs, a rare Stone Heart ×20 or Immortal's Marrow ×80). Stakes grow with your realm.

## Eepy batch 4: renown by path
- Demonic: your strikes cut down villagers, sect disciples and Righteous disciples too (infamy +40/80/120 × (realm+1), and blood stones); they come back after ten minutes. Infamy's gift climbs exponentially to its peak at 50K infamy (blood stones ×3, health ×4.5 with the path), then fades slowly (×0.74 of it at 500K, ×0.59 at 5M).
- Beast: renown from missions and from killing demonic-sect foes (Blood River disciples, blood and demonic cultivators, masters, Ember Wardens; +25 × (realm+1)). Renown speeds movement and herb gathering: +10% per tenfold, up to +80%.

## Eepy batch 5: vistas and blade styles
- Six vistas in the outer lands, drawn from Chinese landscapes: the Stone Forest of Ten Thousand Spires (karst pillars), Dragon-Spine Terraces (rice terraces round a pavilion), Moonlit Pagoda Lake (pagoda, arched bridge, lantern pavilion), Hanging Cloud Monastery (red-pillared halls pinned to a cliff), Ridge of the Long Wall (wall and watchtowers along a ridge) and the Cliff of the Carved Sage (a seated stone sage in a cliff face). Each has a gate, braziers, and a mark on the map.
- Not every realm floats now: every other realm from 7 on (7, 9, 11 ...) has its cultivation grounds and hunting ground at a vista on the ground; the others keep their sky isles. The map's best-grounds filter points at whichever it is.
- Jian and dao fight differently: the jian keeps its quick three-cut flow; the dao has its own heavier chain: a hooking slash, a broad cut, then a big overhead chop (more damage and knockback per swing, slower).
- tools/vista_shot.gd: `godot --path . -- run=vista_shot [kind ...]` photographs the vistas with a throwaway character.

## Eepy batch 6: hard requirements
- Meditating slowly raises Max Qi; training slowly raises Max Health. Every stage has a hard requirement, following the qi and body realm tables of the Soul Cultivation Trello (Max Qi 61 to leave Mortal I, ×1.378 a stage, ×3.72 more into the next realm, ×49 a realm; Max Health 50, ×1.118 a stage, ×2.79 more into a new realm, ×5.66 a realm). Our realms have nine stages: the ninth takes the table's step into the next realm. Past the twelve named realms they grow gently (×1.075 / ×1.0375 a stage).
- Breakthroughs no longer roll odds and never fail: B works once you meet the requirement. Max Qi / Max Health pills count, and enough for several stages leaps them (never a tribulation). Gathering past the requirement runs at 35%.
- Body breakthroughs check Tempering, not Max Health: trained health × the square root of the lasting bonuses (path, infamy, robe, manuals; `BODY_BONUS`) × health pills. Trained health is kept through a leap, so `bpts` can be negative. Check: `-- run=body_test`.
- Breakthrough bars are back: they show how far Max Qi / Max Health has come from the stage's floor to its requirement.
- Foes' health and damage are rebased on the body requirement curve (health keys on the body ladder, damage on the qi ladder), so equal-rank fights stay as even as before. Arts and flight cost qi in proportion to your stage's pool.
- Qi Sense marks only the best cultivation spot and the best training spot open to you.
- Pace (- / =) now goes below 20%: 15, 10, 5, 2 and 1%.
- Old saves keep the share of their current stage. `-- run=zone_list` prints every cultivation and training zone with its multiplier.

## Eepy batch 7: fixes and comfort
- Bug reports: hair sits close to the skull (no helmet), eyes brought forward in their sockets, time and weather no longer overlap the stones box.
- The body breakthrough can always be attempted (Shift+B): short of the Max Health requirement the tempering drains you until you die.
- Pills no longer interrupt meditation, training or a breakthrough, and can be taken in quick succession.
- Training no longer builds fatigue.
- The sheathed sword crosses the middle of the back.
- The map no longer marks chests; herb patches show their names.
- Brighter moonlight and night ambience.
- The flying cloud is gone (flight is always the sword); fast flight no longer makes the robe stream off and snap back.
- Foes heal fully when you leave their range or they lose you.

## Eepy batch 8: foes and the Frost Pass
- Valley Guards and the new Righteous Enforcers (at the Hall of Radiant Virtue) leave you be, unless you walk the demonic path: then they hunt you on sight.
- Renown: infamy grows more gently (innocents 12, sect disciples 24, righteous 36, guards 20, enforcers 25, × realm); putting down evil foes (the ones that attack on sight) earns a little renown back (bosses more).
- Every regular foe returns 4 s after one dies. Each hunting ground now has its own overworld boss, back 30 s after it falls: Bandit King Zhao, the Nine-Tailed Matriarch, the Shrine Demon Lord, the Blood River Patriarch and the Iron Fang Elder join Iron Tiger Wu, the Renegade Sect Master and the Wardens.
- Bigger populations everywhere (valley, outer lands, isles), and nothing spawns within 32 m of a qi or training ground.
- Spirit stones from foes scale with their level (×3.2 a realm).
- The Crimson Elder is far stronger: he fights at Golden Immortal VI with half again his old health and more damage (since batch 12: Qi Rank 100).
- Tribulations pick a random shape for each volley (a bolt where you'll be, a ring with one gap, a line across your path, a cross, a scatter) on an uneven rhythm.
- The Frost Pass is now a broad snowy shelf on the summit's flank (flat, so foes stay put), with stone stairways up from the valley and on to the summit gate; snow covers the whole mountain.

## Eepy batch 9: one pill system, herbs, inventory
- Pills and elixirs are one thing now: **pills**, all in the inventory's Pills tab. Every pill can be brewed at Alchemist Lu's cauldron, including the ones he and Peddler Gao sell (healing, qi, calm, essence, Thunder Ward); the shops still sell plain low-grade ones.
- A pill's quality = herb age × herb rarity × alchemy mastery. Quality sets its strength, and a timed pill's duration (up to six times longer).
- The 1–4 pill keys are gone. Take pills from the inventory (I), as many as you like one after another; healing pills taken back to back add up. The strongest Thunder Ward is swallowed by itself when tribulation lightning strikes.
- Eight new herbs (Jade Dew Leaf, Sky Reed, Frost Lily, Embercap; rare: Dragon-Bone Moss, Cloud-Veil Orchid, Nightbloom Cereus, Sun Peach). Rare herbs grow on the Frost Pass, the Scorched Ridge, the shrine and the far outer lands, and turn up in drops a fifth as often as common ones. Two new pills: Clear Mind (mastery gain) and Golden Fortune (stones from foes).
- Inventory items have pixel sprites: a plant for each herb (old ones glow), pills in their recipe's colour with their own markings and a gold halo at higher grades, crystals for stones, gear icons. A Sort button lists everything A–Z.
- Old saves: shop pills and old elixirs carry over.

## Eepy batch 10: progression and menus
- Realm numbers: Options → "Realms shown as" switches between names and numbers (Qi Rank 1 … 1012, Body Rank 1 … 1012) everywhere, zone signs included.
- Gathering speed (qi from meditating, body points from training) is now one rate for a whole major realm and rises only at a major breakthrough, by as much as the requirements climb. The exception is the ninth stage, whose requirement leaps: there you gather faster until you meet it, so it takes 1.5 times as long as the eighth (`PEAK_TIME` in `game_state.gd`; `tools/pace_test.gd` lists the minutes per stage).
- Qi Pressure (G) is a switch: on until you press G again or your qi runs out (it drains a twentieth of your qi a second). Its reach grows with your qi realm: 6 m, +2 m a realm, up to 60 m.
- Every cultivation and training ground carries a floating sign with its name, multiplier and the realm it asks for (hidden once you stand in it). Qi grounds and training grounds never overlap; on the isles each has its own sign.
- Breaking through has its own look: on the qi ladder you stand and rise off the ground inside a tightening spiral of qi under a pillar of light; on the body ladder you crouch and shake as red sparks burst from you. The meditation lotus and disc stay for meditating.
- Menus: Options grouped into Display and text / Controls / Sound / Comfort, in two columns; the pause menu grouped; the Cultivation sheet split into Qi, Body, Strength, Possessions, Path and Manuals. New "Bold text" option (on by default) thickens the pixel font; UI scale goes up to 150%.

## Eepy batch 11: isles, the Carved Sage, performance
- Floating isles: jagged undersides with hanging crags and drifting shards, boulders round the rim; each cultivation isle has a meditation hall, a pavilion, pines, lanterns, rim posts, a brazier and a gate; each hunting isle a ruined outpost with broken walls, pillars and braziers. An arched, railed stone bridge joins the two, flush with both tops.
- The isles (and the Cloud Sea Terrace) are solid all the way down: you can no longer fly up through their undersides.
- The Cliff of the Carved Sage: a craggy, broken cliff with an arched niche, and a seated sage made of rounded forms (lotus pedestal, crossed legs, folded hands, long ears, topknot, a halo).
- Performance: at most one foe is built per frame (zones used to respawn together and stutter); hunting grounds far from you lie dormant and refill as you approach; live foes are counted in one pass; curved roofs are built once per size and reused, and an isle now builds in ~70 ms instead of ~360 ms, one per second, nearest first. On a test flight, frames over 25 ms fell from 120 to 50.
- Tools: `run=hitch` (frame-time hunt along a route), `run=isle_cost` (what an isle costs to build).

## Eepy batch 12: hotkeys, the tempering, the Elder, the swords
- Pill hotkeys 1-5: select a pill in the inventory and click a number under it (or press 1-5 there) to put it on that key; click again to take it off. In play, 1-5 take it at once, even mid-fight or mid-meditation. When the exact pill runs out the key takes your strongest of the same kind. The five slots sit beside the arts bar with the pill's sprite and count. New characters (and older saves) start with their pills filled in.
- A body breakthrough short of its requirement no longer kills: at 1 health the tempering fails, you are knocked down and your fatigue is set to 100.
- The Crimson Elder now fights at Qi Rank 100 (Dao Ancestor I), deep in the endless ladder: only a cultivator who has climbed that far can win.
- Homing Swords run lighter: the swords are copied from one prebuilt blade, each trails one particle emitter (instead of a new particle system per blade per frame), targets are found once per volley, and their hits no longer each freeze time (17 hitstops a volley read as stutter). Every effect's particle materials are now cached. Frames over 25 ms during volleys fell from about 340 to 85 on the test.
- Tool: `run=swords_cost` (frame times while casting volleys).
