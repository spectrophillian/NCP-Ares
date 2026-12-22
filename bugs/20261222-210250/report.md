# Bug 20261222-210250

- **Category:** Visual
- **Reported:** 2026-12-22 21:02:51
- **Status:** open

## What happened
no legs visible during attack anims and cultivating.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.6, 38.5, -139.4), yaw 0.29, state `move`, hp 100/100, qi 60/60, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-0.7, 40.9, -142.1) looking (0.0, -0.3, 1.0)
- realm lvl 0 (Body Tempering, Early stage), cult 9/30, essence 0, stones 0, merit 0, kills 0
- mission `` 0, met elder false, won false, play time 42s
- storm 0.00
- foes alive: 23; nearest:
  - fox lv1 at (163.3, 9.6, -48.9), 189.5 m, hp 33/33, awake false, state `idle`
  - fox lv1 at (59.7, 4.9, 40.2), 192.4 m, hp 33/33, awake false, state `idle`
  - fox lv1 at (194.6, 10.8, -78.1), 206.4 m, hp 33/33, awake false, state `idle`
  - bandit lv0 at (76.5, 7.2, 55.3), 211.7 m, hp 34/34, awake false, state `idle`
  - fox lv0 at (210.2, 9.5, -46.6), 232.1 m, hp 26/26, awake false, state `idle`
  - fox lv0 at (222.5, 9.5, -80.5), 232.6 m, hp 26/26, awake false, state `idle`
- fps 125, gpu 7.3 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 255 ms
terrain meshes in 161 ms
trees: 521 in 2997 ms
flora done in 4223 ms
world ready in 8364 ms

```
