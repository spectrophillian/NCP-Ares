# Bug 20261226-205916

- **Category:** Visual
- **Reported:** 2026-12-26 20:59:17
- **Status:** fixed

## What happened
remove all trees and grass from the stone forest, only keep the single tree by the stairs

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (341.8, 38.2, 524.5), yaw -9.86, state `move`, hp 1957218/1957218, qi 123397682/176766544, on floor false, velocity (0.1, -0.0, -0.2)
- terrain height here 21.53, swimming false, riding true
- camera at (340.6, 47.1, 536.9) looking (0.1, -0.5, -0.9)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24359s
- storm 0.00
- foes alive: 165; nearest:
  - rogue lv68 at (295.3, 20.9, 502.3), 54.3 m, hp 8700994/8700994, awake false, state `idle`
  - rogue lv70 at (287.2, 22.1, 501.6), 61.4 m, hp 12788978/12788978, awake false, state `idle`
  - rogue lv71 at (279.2, 20.3, 515.2), 65.7 m, hp 15504913/15504913, awake false, state `idle`
  - blood lv63 at (278.0, 20.2, 514.9), 66.9 m, hp 3654215/3654215, awake false, state `idle`
  - blood lv67 at (286.3, 20.0, 489.7), 68.0 m, hp 7894563/7894563, awake false, state `idle`
  - rogue lv67 at (274.9, 19.8, 515.2), 70.0 m, hp 7176875/7176875, awake false, state `idle`
- fps 165, gpu 2.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 245 ms
terrain generated in 1698 ms
terrain meshes in 511 ms
Stone Forest: 1082 spires
outlands in 2525 ms
trees: 982 in 612 ms
flora done in 1890 ms
far lights: 583
world ready in 12566 ms
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205711
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205832

```
