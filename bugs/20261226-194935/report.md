# Bug 20261226-194935

- **Category:** Visual
- **Reported:** 2026-12-26 19:49:35
- **Status:** fixed

## What happened
righteous sect entrance is directly against a mountain, move it all back so the back of the sect is near the mountain on the other side instead

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (50.6, 53.5, 621.9), yaw 3.45, state `move`, hp 1957218/1957218, qi 102666344/176122063, on floor false, velocity (0.0, 0.0, -0.0)
- terrain height here 15.21, swimming false, riding true
- camera at (58.2, 64.7, 614.2) looking (-0.5, -0.7, 0.5)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 23909s
- storm 0.00
- foes alive: 173; nearest:
  - enforcer lv13 at (37.1, 18.4, 621.0), 37.6 m, hp 317/317, awake true, state `chase`
  - enforcer lv14 at (28.7, 19.5, 623.2), 40.5 m, hp 384/384, awake true, state `chase`
  - bandit lv15 at (38.2, 19.8, 695.0), 81.4 m, hp 273/273, awake false, state `idle`
  - enforcer lv10 at (-24.4, 19.8, 640.1), 84.2 m, hp 177/177, awake false, state `idle`
  - fox lv17 at (24.1, 19.4, 715.7), 103.3 m, hp 307/307, awake false, state `idle`
  - banditking lv24 at (18.5, 19.6, 715.3), 104.5 m, hp 23639/23639, awake false, state `idle`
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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194229
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194430
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194554
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194809

```
