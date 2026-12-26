# Bug 20261226-194809

- **Category:** Visual
- **Reported:** 2026-12-26 19:48:09
- **Status:** fixed

## What happened
moonlit islet bridge is too zigzaggy, just make it straight

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-342.8, 29.2, 646.9), yaw -18.44, state `move`, hp 1941873/1944888, qi 120148123/176122063, on floor false, velocity (0.1, 0.0, 1.0)
- terrain height here 16.39, swimming false, riding true
- camera at (-347.7, 42.0, 639.1) looking (0.3, -0.8, 0.5)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 561K; body lvl 57 (Bronze Body IV), -802K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.1K, core 0, blood 79, method still tier 0, dark `` 0
- stones 30.0K, merit 13, kills 174
- mission `` 0, met elder true, won false, play time 23860s
- storm 0.00
- foes alive: 173; nearest:
  - enforcer lv13 at (-25.3, 20.1, 696.3), 321.4 m, hp 317/317, awake false, state `idle`
  - rogue lv11 at (-353.4, 29.8, 324.9), 322.1 m, hp 148/148, awake false, state `idle`
  - bandit lv10 at (-355.8, 28.3, 318.7), 328.4 m, hp 104/104, awake false, state `idle`
  - enforcer lv14 at (-14.6, 20.1, 634.2), 328.6 m, hp 384/384, awake false, state `idle`
  - banditking lv18 at (-366.2, 26.4, 317.3), 330.4 m, hp 7444/7444, awake false, state `idle`
  - rogue lv12 at (-363.5, 27.0, 315.8), 331.7 m, hp 180/180, awake false, state `idle`
- fps 165, gpu 1.7 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194229
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194430
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194554

```
