# Bug 20261226-194554

- **Category:** Visual
- **Reported:** 2026-12-26 19:45:55
- **Status:** fixed

## What happened
the listening well is overlapping on the road.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-125.8, 6.6, -57.1), yaw -6.77, state `move`, hp 1941873/1944888, qi 160266232/176122063, on floor false, velocity (-0.0, -0.0, 0.0)
- terrain height here 1.96, swimming false, riding true
- camera at (-116.8, 17.1, -50.2) looking (-0.6, -0.6, -0.5)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 561K; body lvl 57 (Bronze Body IV), -802K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.1K, core 0, blood 79, method still tier 0, dark `` 0
- stones 30.0K, merit 13, kills 174
- mission `` 0, met elder true, won false, play time 23752s
- storm 0.00
- foes alive: 165; nearest:
  - bandit lv1 at (-87.3, 11.6, 75.0), 137.7 m, hp 18/18, awake false, state `idle`
  - guard lv6 at (-0.6, 0.4, 19.9), 147.1 m, hp 73/73, awake false, state `idle`
  - bandit lv3 at (-86.4, 13.5, 91.7), 154.1 m, hp 27/27, awake false, state `idle`
  - bandit lv1 at (-88.9, 13.4, 94.7), 156.4 m, hp 18/18, awake false, state `idle`
  - bandit lv2 at (-80.2, 13.9, 96.1), 160.0 m, hp 22/22, awake false, state `idle`
  - rogue lv2 at (-89.2, 13.2, 100.6), 162.1 m, hp 26/26, awake false, state `idle`
- fps 165, gpu 1.6 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
