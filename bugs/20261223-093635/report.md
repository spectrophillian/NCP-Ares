# Bug 20261223-093635

- **Category:** Visual
- **Reported:** 2026-12-23 09:36:36
- **Status:** open

## What happened
character hair too big for their head

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (2.8, 38.5, -136.7), yaw -0.33, state `move`, hp 16966668452838/16966668452838, qi 1344/1344, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (0.4, 40.0, -135.2) looking (0.9, 0.0, -0.5)
- character "Wanderer" (save c_wanderer)
- qi lvl 107 (Golden Immortal IX), cult 870Qa/459Sx, essence 0; body lvl 107 (Undying Body IX), 655T/87.7Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 54, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 35
- mission `` 0, met elder true, won true, play time 2720s
- storm 0.00
- foes alive: 114; nearest:
  - guard lv9 at (14.0, 3.2, 31.2), 171.9 m, hp 360/360, awake false, state `idle`
  - guard lv8 at (17.5, 4.6, 39.7), 180.2 m, hp 291/291, awake false, state `idle`
  - guard lv10 at (24.7, 4.5, 39.5), 180.7 m, hp 447/447, awake false, state `idle`
  - fox lv7 at (182.4, 11.6, -88.6), 187.9 m, hp 117/117, awake false, state `idle`
  - fox lv5 at (88.1, 5.3, 41.2), 200.1 m, hp 76/76, awake false, state `idle`
  - rogue lv1 at (75.1, 8.1, 65.3), 216.6 m, hp 49/49, awake false, state `idle`
- fps 110, gpu 8.4 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 244 ms
terrain generated in 1055 ms
terrain meshes in 491 ms
outlands in 3474 ms
trees: 982 in 2563 ms
flora done in 3863 ms
far lights: 241
world ready in 12877 ms
terrain generated in 1004 ms
terrain meshes in 503 ms
outlands in 3157 ms
trees: 982 in 2643 ms
flora done in 3959 ms
far lights: 241
world ready in 12521 ms
terrain generated in 997 ms
terrain meshes in 500 ms
outlands in 3127 ms
trees: 982 in 2622 ms
flora done in 3954 ms
far lights: 241
world ready in 12517 ms
terrain generated in 992 ms
terrain meshes in 499 ms
outlands in 3094 ms
trees: 982 in 2648 ms
flora done in 3987 ms
far lights: 241
world ready in 12584 ms
terrain generated in 998 ms
terrain meshes in 500 ms
outlands in 3509 ms
trees: 982 in 2605 ms
flora done in 3948 ms
far lights: 241
world ready in 13123 ms
terrain generated in 998 ms
terrain meshes in 501 ms
outlands in 3514 ms
trees: 982 in 2783 ms
flora done in 4136 ms
far lights: 241
world ready in 13360 ms

```
