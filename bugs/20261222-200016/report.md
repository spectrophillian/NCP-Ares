# Bug 20261222-200016

- **Category:** Visual
- **Reported:** 2026-12-22 20:00:16
- **Status:** fixed 2026-12-22

## What happened
teahouse roof is mostly see through

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (29.0, 5.8, 60.5), yaw 6.17, state `move`, hp 254/254, qi 113/144, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 5.73, swimming false, riding false
- camera at (30.1, 10.0, 50.8) looking (-0.1, -0.3, 1.0)
- realm lvl 7 (Foundation, Middle stage), cult 0/220, essence 0, stones 60, merit 0, kills 23
- mission `` 0, met elder true, won false, play time 1282s
- storm 0.00
- foes alive: 23; nearest:
  - bandit lv6 at (96.0, 7.8, 59.4), 67.1 m, hp 95/95, awake false, state `idle`
  - bandit lv7 at (98.9, 5.7, 41.3), 72.5 m, hp 105/105, awake false, state `idle`
  - bandit lv7 at (-69.6, 12.3, 86.1), 102.1 m, hp 105/105, awake false, state `idle`
  - bandit lv7 at (-87.3, 13.5, 92.6), 120.9 m, hp 105/105, awake false, state `idle`
  - bandit lv8 at (20.5, 13.0, 189.0), 129.0 m, hp 115/115, awake false, state `idle`
  - fox lv8 at (6.9, 13.6, 190.1), 131.7 m, hp 88/88, awake false, state `idle`
- fps 165, gpu 4.5 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 257 ms
terrain meshes in 160 ms
trees: 521 in 2942 ms
flora done in 4204 ms
world ready in 8055 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-195914
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-195947

```
