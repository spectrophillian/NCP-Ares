# Bug 20261224-025344

- **Category:** UI
- **Reported:** 2026-12-24 02:53:44
- **Status:** fixed

## What happened
graphics screen cut off at the bottom

## Game state
- mode `title`, screen `title`, paused: false (when F8 was pressed)
- player at (0.0, 38.6, -140.0), yaw 3.14, state `sit`, hp 366/366, qi 3055/3055, on floor false, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (5.2, 40.4, -136.1) looking (-0.8, -0.1, -0.6)
- character "Lin Lie" (save c_lin_lie_1798018321)
- qi lvl 10 (Qi Condensation II), cult 47/1.1K, essence 0; body lvl 12 (Flesh Forging IV), 13/42; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 118, merit 0, kills 19
- mission `` 0, met elder false, won false, play time 2578s
- storm 0.00
- foes alive: 156; nearest:
  - fox lv5 at (164.9, 12.3, -75.8), 178.9 m, hp 30/30, awake false, state `idle`
  - guard lv9 at (8.2, 3.6, 35.6), 179.2 m, hp 131/131, awake false, state `idle`
  - guard lv9 at (18.3, 3.9, 35.4), 179.8 m, hp 131/131, awake false, state `idle`
  - guard lv7 at (23.4, 4.3, 36.9), 181.7 m, hp 89/89, awake false, state `idle`
  - guard lv10 at (15.9, 4.3, 39.0), 183.0 m, hp 159/159, awake false, state `idle`
  - bandit lv3 at (80.7, 1.7, 28.0), 190.0 m, hp 27/27, awake false, state `idle`
- fps 165, gpu 2.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 246 ms
terrain generated in 1183 ms
terrain meshes in 508 ms
outlands in 944 ms
trees: 982 in 2486 ms
flora done in 3802 ms
far lights: 242
world ready in 9094 ms

```
