# Bug 20261228-032346

- **Category:** Visual
- **Reported:** 2026-12-28 03:23:46
- **Status:** fixed

## What happened
when training body in the azure sect it still move the training dummy as if its getting punched, take that out.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (23.2, 38.2, -120.7), yaw -6.27, state `train`, hp 78/78, qi 156633/156633, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (19.1, 41.3, -121.9) looking (0.9, -0.4, 0.3)
- character "Mia" (save c_mia_1798337685)
- qi lvl 19 (Foundation Establishment II), cult 8.3K/56.1K, essence 0; body lvl 4 (Skin Tempering V), 8.7/8.3; fatigue 0
- path ``/``, rep 5.1, core 0, blood 0, method still tier 0, dark `` 0
- stones 12, merit 0, kills 1
- mission `` 0, met elder false, won false, play time 3654s
- storm 0.00
- foes alive: 197; nearest:
  - guard lv8 at (9.9, 1.2, 24.8), 150.7 m, hp 108/108, awake false, state `idle`
  - guard lv10 at (21.1, 0.9, 26.9), 152.3 m, hp 159/159, awake false, state `idle`
  - guard lv7 at (20.4, 4.1, 37.8), 162.2 m, hp 89/89, awake false, state `idle`
  - guard lv8 at (16.1, 4.3, 40.3), 164.7 m, hp 108/108, awake false, state `idle`
  - bandit lv3 at (81.1, 4.5, 36.4), 170.8 m, hp 27/27, awake false, state `idle`
  - bandit lv4 at (95.0, 3.5, 30.6), 171.0 m, hp 32/32, awake false, state `idle`
- fps 165, gpu 2.4 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 244 ms
terrain generated in 1937 ms
terrain meshes in 508 ms
Stone Forest: 1101 spires
outlands in 4064 ms
trees: 982 in 610 ms
flora done in 1914 ms
far lights: 734
world ready in 13925 ms

```
