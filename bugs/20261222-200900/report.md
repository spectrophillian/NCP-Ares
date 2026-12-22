# Bug 20261222-200900

- **Category:** Movement / physics
- **Reported:** 2026-12-22 20:09:00
- **Status:** fixed 2026-12-22

## What happened
on pressing shift while on sword it just rolls me off the sword

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.4, 8.0, 37.6), yaw -0.74, state `move`, hp 254/254, qi 85/144, on floor false, velocity (-0.1, 0.1, 0.2)
- terrain height here 4.00, swimming false, riding true
- camera at (-2.2, 8.8, 28.8) looking (0.2, 0.1, 1.0)
- realm lvl 7 (Foundation, Middle stage), cult 16/220, essence 0, stones 60, merit 0, kills 23
- mission `` 0, met elder true, won false, play time 1323s
- storm 0.00
- foes alive: 23; nearest:
  - fox lv6 at (78.8, 4.6, 36.9), 79.2 m, hp 72/72, awake false, state `idle`
  - bandit lv6 at (-69.2, 12.4, 80.2), 81.0 m, hp 95/95, awake false, state `idle`
  - fox lv6 at (84.7, 4.9, 40.0), 85.2 m, hp 72/72, awake false, state `idle`
  - bandit lv7 at (-87.5, 13.7, 97.2), 105.7 m, hp 105/105, awake false, state `idle`
  - demon lv7 at (-8.7, 15.8, 170.3), 133.2 m, hp 124/124, awake false, state `idle`
  - fox lv7 at (-0.5, 13.3, 195.3), 157.8 m, hp 80/80, awake false, state `idle`
- fps 112, gpu 7.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 253 ms
terrain meshes in 161 ms
trees: 521 in 2986 ms
flora done in 4263 ms
world ready in 8261 ms

```
