# Bug 20261227-031828

- **Category:** Visual
- **Reported:** 2026-12-27 03:18:29
- **Status:** fixed

## What happened
make a new sword design, look up real life images of ancient chinese one handed swords. keep in mind to stay true to the style and theme of the game, especially the ps2 effect.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-1.8, 38.3, -107.1), yaw 6.03, state `move`, hp 44/44, qi 64/64, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-3.0, 40.1, -109.6) looking (0.4, -0.1, 0.9)
- character "Mia" (save c_mia_1798337685)
- qi lvl 1 (Mortal II), cult 3.8/23, essence 0; body lvl 0 (Skin Tempering I), 0/5.3; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 0, merit 0, kills 0
- mission `` 0, met elder false, won false, play time 78s
- storm 0.00
- foes alive: 156; nearest:
  - guard lv9 at (21.7, 0.3, 25.4), 139.8 m, hp 131/131, awake false, state `idle`
  - guard lv9 at (12.0, 3.9, 38.9), 150.7 m, hp 131/131, awake false, state `idle`
  - guard lv9 at (13.5, 4.1, 40.0), 151.8 m, hp 131/131, awake false, state `idle`
  - guard lv9 at (9.1, 3.8, 40.7), 152.2 m, hp 131/131, awake false, state `idle`
  - fox lv4 at (76.4, 4.9, 40.1), 170.0 m, hp 25/25, awake false, state `idle`
  - fox lv2 at (89.9, 3.8, 31.9), 170.1 m, hp 17/17, awake false, state `idle`
- fps 165, gpu 2.3 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 249 ms
terrain generated in 1945 ms
terrain meshes in 519 ms
Stone Forest: 1101 spires
outlands in 3913 ms
trees: 982 in 608 ms
flora done in 1906 ms
far lights: 734
world ready in 14267 ms
terrain generated in 1934 ms
terrain meshes in 524 ms
Stone Forest: 1101 spires
outlands in 3284 ms
trees: 982 in 613 ms
flora done in 1915 ms
far lights: 734
world ready in 12644 ms
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261227-031628
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261227-031650
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261227-031741

```
