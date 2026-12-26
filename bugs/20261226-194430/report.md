# Bug 20261226-194430

- **Category:** Gameplay
- **Reported:** 2026-12-26 19:44:30
- **Status:** fixed

## What happened
there is a body training zone inside the bandit camp where enemies WILL attack the player. place the training zone nearby the bandit camp instead so training wont be interrupted

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-204.9, 13.9, 108.1), yaw -5.84, state `move`, hp 1939786/1939786, qi 176122063/176122063, on floor true, velocity (-0.0, 0.0, 0.1)
- terrain height here 13.92, swimming false, riding false
- camera at (-206.1, 18.5, 116.4) looking (0.1, -0.3, -0.9)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 51.0K; body lvl 57 (Bronze Body IV), -806K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.1K, core 0, blood 79, method still tier 0, dark `` 0
- stones 28.3K, merit 13, kills 172
- mission `` 0, met elder true, won false, play time 23680s
- storm 0.00
- foes alive: 164; nearest:
  - bandit lv2 at (-206.0, 14.0, 91.4), 16.7 m, hp 22/22, awake false, state `idle`
  - bandit lv5 at (-188.7, 14.0, 117.8), 18.8 m, hp 39/39, awake false, state `idle`
  - bandit lv5 at (-200.2, 14.0, 128.5), 20.9 m, hp 39/39, awake false, state `idle`
  - bandit lv5 at (-222.9, 14.0, 119.3), 21.2 m, hp 39/39, awake false, state `idle`
  - bandit lv1 at (-194.4, 14.0, 87.9), 22.8 m, hp 18/18, awake false, state `idle`
  - bandit lv2 at (-218.1, 14.0, 87.5), 24.5 m, hp 22/22, awake false, state `idle`
- fps 164, gpu 2.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
