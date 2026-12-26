# Bug 20261226-195253

- **Category:** Visual
- **Reported:** 2026-12-26 19:52:54
- **Status:** fixed

## What happened
where the river ends on the map there is just an open hole where players can fall out of the map.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (791.0, 52.9, 5.2), yaw -17.14, state `move`, hp 1957218/1957218, qi 65530673/176122063, on floor false, velocity (0.0, 0.0, 0.0)
- terrain height here -2.60, swimming false, riding true
- camera at (777.3, 58.8, 7.0) looking (0.9, -0.3, -0.1)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24001s
- storm 0.00
- foes alive: 181; nearest:
  - fang lv23 at (751.1, 18.5, -78.4), 98.8 m, hp 2324/2324, awake false, state `idle`
  - fang lv23 at (742.4, 18.5, -78.3), 102.5 m, hp 2324/2324, awake false, state `idle`
  - bandit lv20 at (741.8, 18.5, -89.7), 112.3 m, hp 715/715, awake false, state `idle`
  - fang lv23 at (738.3, 18.5, -95.2), 118.4 m, hp 2324/2324, awake false, state `idle`
  - fang lv21 at (733.3, 18.5, -104.2), 128.4 m, hp 1581/1581, awake false, state `idle`
  - fang lv26 at (724.3, 18.5, -108.8), 136.4 m, hp 4142/4142, awake false, state `idle`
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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194809
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194935
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195041
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195135

```
