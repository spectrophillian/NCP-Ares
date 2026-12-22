# Bug 20261222-224347

- **Category:** Visual
- **Reported:** 2026-12-22 22:43:47
- **Status:** open

## What happened
the clothes do not work right on female characters.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.3, 38.5, -139.3), yaw -0.29, state `move`, hp 100/100, qi 60/60, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-2.1, 40.2, -135.8) looking (0.5, -0.0, -0.9)
- character "Ye He" (save c_ye_he_1797975797)
- qi lvl 0 (Mortal I), cult 1.5/30, essence 0; body lvl 0 (Skin Tempering I), 0/60; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 0, merit 0, kills 0
- mission `` 0, met elder false, won false, play time 9s
- storm 0.00
- foes alive: 32; nearest:
  - guard lv5 at (14.0, 3.6, 35.9), 179.2 m, hp 152/152, awake false, state `idle`
  - guard lv4 at (16.2, 3.9, 37.8), 181.2 m, hp 123/123, awake false, state `idle`
  - guard lv4 at (24.4, 4.5, 42.3), 186.5 m, hp 123/123, awake false, state `idle`
  - fox lv0 at (62.2, 3.3, 32.8), 186.5 m, hp 26/26, awake false, state `idle`
  - rogue lv0 at (71.1, 3.7, 33.6), 190.3 m, hp 40/40, awake false, state `idle`
  - assassin lv1 at (190.6, 11.5, -74.0), 203.6 m, hp 37/37, awake false, state `idle`
- fps 115, gpu 6.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 257 ms
terrain meshes in 164 ms
trees: 521 in 2634 ms
flora done in 3900 ms
world ready in 8461 ms
ERROR: Condition "!is_inside_tree()" is true.
   at: _push_unhandled_input_internal (scene/main/viewport.cpp:3664)
   GDScript backtrace (most recent call first):
       [0] _input (res://scripts/ui/hud.gd:104)
terrain meshes in 163 ms
trees: 521 in 2613 ms
flora done in 3868 ms
world ready in 8077 ms
ERROR: Condition "!is_inside_tree()" is true.
   at: _push_unhandled_input_internal (scene/main/viewport.cpp:3664)
   GDScript backtrace (most recent call first):
       [0] _input (res://scripts/ui/hud.gd:104)
terrain meshes in 163 ms
trees: 521 in 2630 ms
flora done in 3890 ms
world ready in 8063 ms

```
