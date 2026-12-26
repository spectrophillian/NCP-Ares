# Bug 20261226-194229

- **Category:** Visual
- **Reported:** 2026-12-26 19:42:29
- **Status:** fixed

## What happened
lantern post in a bush there. bushes also do not conform to overall style, the game having a more semi-realistic ps2 style.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (28.3, 10.9, 98.8), yaw -6.29, state `move`, hp 1934146/1934146, qi 176122063/176122063, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 10.63, swimming false, riding false
- camera at (29.8, 17.8, 105.8) looking (-0.2, -0.6, -0.8)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 50.9K; body lvl 57 (Bronze Body IV), -810K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.2K, core 0, blood 75, method still tier 0, dark `` 0
- stones 27.8K, merit 13, kills 167
- mission `` 0, met elder true, won false, play time 23627s
- storm 0.00
- foes alive: 165; nearest:
  - rogue lv3 at (58.5, 5.6, 48.5), 58.9 m, hp 31/31, awake false, state `idle`
  - bandit lv3 at (64.1, 6.2, 50.6), 60.2 m, hp 27/27, awake false, state `idle`
  - guard lv9 at (17.9, 3.4, 34.2), 65.8 m, hp 131/131, awake false, state `idle`
  - demon lv16 at (21.2, 13.8, 167.9), 69.5 m, hp 389/389, awake false, state `idle`
  - guard lv10 at (15.1, 2.5, 30.3), 70.3 m, hp 159/159, awake false, state `idle`
  - guard lv8 at (27.1, 1.7, 29.1), 70.4 m, hp 108/108, awake false, state `idle`
- fps 165, gpu 1.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 246 ms
terrain generated in 1572 ms
terrain meshes in 510 ms
Stone Forest: 810 spires
outlands in 2477 ms
trees: 982 in 749 ms
flora done in 2481 ms
far lights: 575
world ready in 13883 ms
terrain generated in 1550 ms
terrain meshes in 523 ms
Stone Forest: 810 spires
outlands in 1958 ms
trees: 982 in 621 ms
flora done in 2275 ms
far lights: 575
world ready in 11333 ms
terrain generated in 1564 ms
terrain meshes in 519 ms
Stone Forest: 810 spires
outlands in 1925 ms
trees: 982 in 629 ms
flora done in 2290 ms
far lights: 575
world ready in 11316 ms

```
