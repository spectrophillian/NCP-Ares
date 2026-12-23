# Bug 20261222-145712

- **Category:** Gameplay
- **Reported:** 2026-12-22 14:57:12
- **Status:** open

## What happened
make it so you don't slide when you block, but you slowly step forward or back or side to side, legs visually moving, make it so you can move while you attack, add new chest locations, expand the map and populate it with random settlements, and npcs with random dialogue about the struggles with the different sects based on closeness to the sect homes, make a market where you can buy pills and low tier gear, in exchange for spirit stones in one of the new settlements

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-3.1, 38.5, -138.1), yaw 38.08, state `move`, hp 100/100, qi 60/60, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-4.1, 41.7, -131.9) looking (0.2, -0.2, -1.0)
- character "Xu Ying" (save c_xu_ying_1797980180)
- qi lvl 0 (Mortal I), cult 4.6/30, essence 0; body lvl 0 (Skin Tempering I), 0/60; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 0, merit 0, kills 0
- mission `` 0, met elder false, won false, play time 24s
- storm 0.00
- foes alive: 32; nearest:
  - guard lv4 at (21.7, 3.8, 36.2), 179.4 m, hp 123/123, awake false, state `idle`
  - guard lv4 at (12.9, 3.8, 37.6), 179.8 m, hp 123/123, awake false, state `idle`
  - fox lv0 at (152.6, 9.1, -47.9), 182.3 m, hp 26/26, awake false, state `idle`
  - guard lv4 at (20.1, 4.5, 39.7), 182.5 m, hp 123/123, awake false, state `idle`
  - bandit lv0 at (77.8, 4.8, 38.6), 197.2 m, hp 34/34, awake false, state `idle`
  - rogue lv0 at (86.3, 5.2, 44.2), 205.7 m, hp 40/40, awake false, state `idle`
- fps 120, gpu 6.5 ms, window (2560, 1440), AMD Radeon RX 9070 XT

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.367 - Forward+ - Using Device #0: AMD - AMD Radeon RX 9070 XT

synth baked in 330 ms
terrain meshes in 179 ms
trees: 521 in 2946 ms
flora done in 4446 ms
world ready in 15565 ms
ERROR: Condition "!is_inside_tree()" is true.
   at: _push_unhandled_input_internal (scene/main/viewport.cpp:3664)

```
