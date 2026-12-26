# Bug 20261226-195616

- **Category:** Visual
- **Reported:** 2026-12-26 19:56:17
- **Status:** fixed

## What happened
terrace looks much better, but look up real images of these terraces, have it resemble real ones more. if redoing the mountains maybe integrade the terrace directly into them

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (126.2, 52.2, -671.4), yaw -26.90, state `move`, hp 1957218/1957218, qi 39357141/176122063, on floor false, velocity (-0.3, 0.0, 0.0)
- terrain height here 17.94, swimming false, riding true
- camera at (121.5, 60.3, -659.4) looking (0.3, -0.5, -0.8)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24066s
- storm 0.00
- foes alive: 181; nearest:
  - fox lv14 at (158.1, 18.0, -661.6), 47.8 m, hp 172/172, awake true, state `chase`
  - bandit lv19 at (181.3, 18.6, -664.4), 64.9 m, hp 590/590, awake false, state `idle`
  - fox lv14 at (196.9, 18.5, -675.9), 78.4 m, hp 172/172, awake false, state `idle`
  - bandit lv19 at (200.9, 18.6, -679.7), 82.3 m, hp 590/590, awake false, state `idle`
  - bandit lv17 at (209.1, 18.7, -675.6), 89.5 m, hp 401/401, awake false, state `idle`
  - bandit lv18 at (211.0, 18.0, -707.6), 98.3 m, hp 486/486, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
