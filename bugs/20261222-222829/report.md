# Bug 20261222-222829

- **Category:** Visual
- **Reported:** 2026-12-22 22:28:29
- **Status:** open

## What happened
torches are floating partially on the side of the mountain

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (44.4, 82.9, 285.3), yaw 5.42, state `move`, hp 31413565152413/31413565152413, qi 1294/1344, on floor false, velocity (-0.0, 0.0, 0.0)
- terrain height here 73.87, swimming false, riding true
- camera at (39.7, 90.6, 280.8) looking (0.5, -0.7, 0.5)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 53, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 30
- mission `` 0, met elder true, won true, play time 865s
- storm 0.00
- foes alive: 30; nearest:
  - frost lv107 at (59.1, 69.5, 286.8), 19.9 m, hp 9075222876972/9075222876972, awake true, state `chase`
  - bandit lv107 at (-10.7, 12.3, 196.0), 126.5 m, hp 342841753130/342841753130, awake false, state `idle`
  - master lv107 at (12.3, 15.0, 171.1), 136.7 m, hp 3226745911812/3226745911812, awake false, state `idle`
  - bandit lv107 at (2.1, 17.0, 162.1), 146.0 m, hp 342841753130/342841753130, awake false, state `idle`
  - blood lv107 at (199.8, 2.9, 149.4), 221.3 m, hp 443677562874/443677562874, awake false, state `idle`
  - demon lv107 at (203.1, 2.9, 152.5), 221.8 m, hp 403343238976/403343238976, awake false, state `idle`
- fps 165, gpu 1.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 260 ms
terrain meshes in 166 ms
trees: 521 in 2601 ms
flora done in 3840 ms
world ready in 8198 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-222809

```
