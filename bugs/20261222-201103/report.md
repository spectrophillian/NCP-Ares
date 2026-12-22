# Bug 20261222-201103

- **Category:** Visual
- **Reported:** 2026-12-22 20:11:03
- **Status:** fixed 2026-12-22

## What happened
weird flat rock textures poking out of the central hill

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-48.4, 11.9, -71.9), yaw 4.83, state `move`, hp 254/254, qi 86/144, on floor false, velocity (-0.0, -0.0, 0.0)
- terrain height here 7.89, swimming false, riding true
- camera at (-44.4, 12.4, -64.0) looking (-0.5, 0.1, -0.9)
- realm lvl 7 (Foundation, Middle stage), cult 16/220, essence 0, stones 60, merit 0, kills 23
- mission `` 0, met elder true, won false, play time 1431s
- storm 0.00
- foes alive: 23; nearest:
  - bandit lv6 at (-69.2, 12.0, 71.0), 144.4 m, hp 95/95, awake false, state `idle`
  - fox lv6 at (78.4, 5.0, 40.7), 169.8 m, hp 72/72, awake false, state `idle`
  - fox lv6 at (78.8, 5.1, 41.9), 170.9 m, hp 72/72, awake false, state `idle`
  - bandit lv7 at (-91.1, 13.0, 97.2), 174.4 m, hp 105/105, awake false, state `idle`
  - bandit lv6 at (-188.9, 14.0, 110.7), 230.4 m, hp 95/95, awake false, state `idle`
  - bandit lv7 at (-202.9, 14.0, 99.7), 230.9 m, hp 105/105, awake false, state `idle`
- fps 128, gpu 7.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 253 ms
terrain meshes in 161 ms
trees: 521 in 2986 ms
flora done in 4263 ms
world ready in 8261 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-200900

```
