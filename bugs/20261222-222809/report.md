# Bug 20261222-222809

- **Category:** Visual
- **Reported:** 2026-12-22 22:28:09
- **Status:** open

## What happened
random square block on top of the mountain

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (31.4, 78.0, 338.8), yaw 2.86, state `move`, hp 31413565152413/31413565152413, qi 1310/1344, on floor true, velocity (0.0, 0.0, -0.0)
- terrain height here 78.00, swimming false, riding false
- camera at (33.5, 82.5, 333.3) looking (-0.3, -0.4, 0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 53, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 30
- mission `` 0, met elder true, won true, play time 856s
- storm 0.00
- foes alive: 30; nearest:
  - frost lv107 at (65.6, 70.7, 293.2), 57.4 m, hp 9075222876972/9075222876972, awake false, state `idle`
  - bandit lv107 at (-6.7, 12.8, 196.7), 161.0 m, hp 342841753130/342841753130, awake false, state `idle`
  - master lv107 at (10.0, 14.9, 175.8), 176.1 m, hp 3226745911812/3226745911812, awake false, state `idle`
  - bandit lv107 at (9.4, 16.3, 166.3), 184.5 m, hp 342841753130/342841753130, awake false, state `idle`
  - ember lv107 at (-215.9, 22.7, 266.0), 263.7 m, hp 9075222876972/9075222876972, awake false, state `idle`
  - blood lv107 at (199.8, 2.9, 149.4), 264.3 m, hp 443677562874/443677562874, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 260 ms
terrain meshes in 166 ms
trees: 521 in 2601 ms
flora done in 3840 ms
world ready in 8198 ms

```
