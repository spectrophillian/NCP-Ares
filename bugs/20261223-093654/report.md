# Bug 20261223-093654

- **Category:** Visual
- **Reported:** 2026-12-23 09:36:54
- **Status:** open

## What happened
eyes too far back in the sockets

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (2.8, 38.5, -136.7), yaw -0.33, state `move`, hp 16966668452838/16966668452838, qi 1344/1344, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (1.2, 40.1, -134.3) looking (0.6, -0.0, -0.8)
- character "Wanderer" (save c_wanderer)
- qi lvl 107 (Golden Immortal IX), cult 870Qa/459Sx, essence 0; body lvl 107 (Undying Body IX), 655T/87.7Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 54, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 35
- mission `` 0, met elder true, won true, play time 2725s
- storm 0.00
- foes alive: 114; nearest:
  - guard lv9 at (14.0, 3.2, 31.2), 171.9 m, hp 360/360, awake false, state `idle`
  - guard lv8 at (17.5, 4.6, 39.7), 180.2 m, hp 291/291, awake false, state `idle`
  - guard lv10 at (24.7, 4.5, 39.5), 180.7 m, hp 447/447, awake false, state `idle`
  - fox lv7 at (182.4, 11.6, -88.6), 187.9 m, hp 117/117, awake false, state `idle`
  - fox lv5 at (88.1, 5.3, 41.2), 200.1 m, hp 76/76, awake false, state `idle`
  - rogue lv1 at (75.1, 8.1, 65.3), 216.6 m, hp 49/49, awake false, state `idle`
- fps 165, gpu 3.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not parse global class "Director" from "res://scripts/core/director.gd".
   at: GDScript::reload (res://scripts/world/isles.gd:59)
SCRIPT ERROR: Parse Error: Could not resolve external class member "director".
   at: GDScript::reload (res://scripts/world/isles.gd:59)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
   at: GDScript::reload (res://scripts/core/game_state.gd:0)
ERROR: Failed to load script "res://scripts/core/game_state.gd" with error "Compilation failed".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
SCRIPT ERROR: Parse Error: Could not parse global class "Director" from "res://scripts/core/director.gd".
   at: GDScript::reload (res://scripts/core/main.gd:10)
SCRIPT ERROR: Parse Error: Could not resolve class "Director", because of a parser error.
   at: GDScript::reload (res://scripts/core/main.gd:70)
ERROR: Failed to load script "res://scripts/core/main.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
synth baked in 246 ms

```
