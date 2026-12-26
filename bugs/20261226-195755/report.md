# Bug 20261226-195755

- **Category:** Visual
- **Reported:** 2026-12-26 19:57:55
- **Status:** fixed

## What happened
remove grass sprouts from established roads, and draw a road for the entire map, making sure to make an efficient road that visits all major spots

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-322.9, 30.6, -232.7), yaw -24.00, state `move`, hp 1957218/1957218, qi 31102691/176122063, on floor false, velocity (0.0, -0.0, 0.0)
- terrain height here 18.52, swimming false, riding true
- camera at (-325.2, 36.4, -234.9) looking (0.4, -0.8, 0.4)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24122s
- storm 0.00
- foes alive: 181; nearest:
  - rogue lv10 at (-371.8, 29.7, -277.0), 66.0 m, hp 122/122, awake false, state `idle`
  - rogue lv14 at (-379.3, 28.8, -268.9), 67.1 m, hp 265/265, awake false, state `idle`
  - rogue lv13 at (-379.2, 28.9, -287.8), 78.8 m, hp 218/218, awake false, state `idle`
  - rogue lv16 at (-386.0, 27.2, -283.1), 80.8 m, hp 389/389, awake false, state `idle`
  - banditking lv18 at (-404.0, 27.5, -286.0), 97.1 m, hp 7444/7444, awake false, state `idle`
  - riverblade lv22 at (-517.1, 20.7, -429.5), 276.7 m, hp 1422/1422, awake false, state `idle`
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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194935
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195041
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195135
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195253
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195323
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195512
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195616

```
