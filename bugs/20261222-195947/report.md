# Bug 20261222-195947

- **Category:** Gameplay
- **Reported:** 2026-12-22 19:59:47
- **Status:** fixed 2026-12-22

## What happened
flying is broken, only works if spacebar is held and instead of standing on the blade the character lies down on the handle. the blade faces the wrong way too

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-2.4, 38.5, -143.8), yaw 6.56, state `move`, hp 254/254, qi 144/144, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-12.5, 39.9, -144.6) looking (1.0, 0.0, 0.1)
- realm lvl 7 (Foundation, Middle stage), cult 0/220, essence 0, stones 60, merit 0, kills 23
- mission `` 0, met elder true, won false, play time 1261s
- storm 0.00
- foes alive: 23; nearest:
  - bandit lv7 at (92.8, 5.1, 38.9), 208.7 m, hp 105/105, awake false, state `idle`
  - bandit lv6 at (94.7, 8.2, 60.9), 228.6 m, hp 95/95, awake false, state `idle`
  - fox lv6 at (214.7, 8.8, -49.2), 238.7 m, hp 72/72, awake false, state `idle`
  - fox lv6 at (211.9, 7.9, -40.9), 239.7 m, hp 72/72, awake false, state `idle`
  - fox lv6 at (210.1, 6.8, -34.1), 241.2 m, hp 72/72, awake false, state `idle`
  - bandit lv7 at (-71.7, 12.3, 88.5), 243.8 m, hp 105/105, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
