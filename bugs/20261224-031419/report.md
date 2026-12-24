# Bug 20261224-031419

- **Category:** UI
- **Reported:** 2026-12-24 03:14:19
- **Status:** fixed

## What happened
pill making screen is cut off at the top, give it a scrollbar instead

## Game state
- mode `dialog`, screen `dialog`, paused: true (when F8 was pressed)
- player at (-31.6, 38.2, -153.3), yaw -1.91, state `move`, hp 45/45, qi 267/422, on floor true, velocity (-0.0, 0.0, -0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-31.0, 39.7, -154.0) looking (-0.9, -0.1, -0.5)
- character "Bai Ruo" (save c_bai_ruo_1798077974)
- qi lvl 7 (Mortal VIII), cult 4.4/158, essence 0; body lvl 0 (Skin Tempering I), 0.9/5.3; fatigue 0
- path ``/``, rep 9, core 0, blood 0, method still tier 0, dark `` 0
- stones 123, merit 0, kills 6
- mission `` 0, met elder false, won false, play time 404s
- storm 0.00
- interact target: Alchemist Lu
- foes alive: 164; nearest:
  - guard lv9 at (16.6, 2.5, 30.5), 193.4 m, hp 131/131, awake false, state `idle`
  - guard lv10 at (9.6, 3.5, 34.9), 195.8 m, hp 159/159, awake false, state `idle`
  - guard lv8 at (21.7, 2.9, 32.7), 196.6 m, hp 108/108, awake false, state `idle`
  - guard lv10 at (24.6, 4.2, 37.5), 201.8 m, hp 159/159, awake false, state `idle`
  - fox lv7 at (167.0, 10.6, -121.5), 203.0 m, hp 44/44, awake false, state `idle`
  - fox lv3 at (136.5, 7.2, -33.9), 208.5 m, hp 20/20, awake false, state `idle`
- fps 165, gpu 1.7 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 250 ms
terrain generated in 1285 ms
terrain meshes in 526 ms
outlands in 1065 ms
trees: 982 in 2833 ms
flora done in 4181 ms
far lights: 242
world ready in 9836 ms
terrain generated in 1143 ms
terrain meshes in 520 ms
outlands in 617 ms
trees: 982 in 2508 ms
flora done in 3827 ms
far lights: 242
world ready in 8151 ms
terrain generated in 1184 ms
terrain meshes in 529 ms
outlands in 614 ms
trees: 982 in 2503 ms
flora done in 3831 ms
far lights: 242
world ready in 8256 ms
terrain generated in 1145 ms
terrain meshes in 520 ms
outlands in 628 ms
trees: 982 in 2502 ms
flora done in 3831 ms
far lights: 242
world ready in 8169 ms

```
