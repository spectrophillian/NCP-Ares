# Bug 20261222-215657

- **Category:** Gameplay
- **Reported:** 2026-12-22 21:56:57
- **Status:** open

## What happened
there is no body training button anymore

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-89.8, 11.3, 77.5), yaw -3.72, state `move`, hp 30175510786583/30175510786583, qi 1262/1344, on floor true, velocity (0.0, 0.0, -0.0)
- terrain height here 11.30, swimming false, riding false
- camera at (-91.3, 13.0, 79.8) looking (0.5, -0.1, -0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -2.2K, core 0, blood 63, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 13
- mission `` 0, met elder true, won false, play time 445s
- storm 0.00
- foes alive: 31; nearest:
  - bandit lv105 at (-193.2, 14.0, 99.7), 105.8 m, hp 222900094801/222900094801, awake false, state `idle`
  - bandit lv106 at (-194.3, 14.0, 110.9), 109.7 m, hp 276440697573/276440697573, awake false, state `idle`
  - bandit lv106 at (-201.5, 13.9, 105.9), 115.3 m, hp 276440697573/276440697573, awake false, state `idle`
  - guard lv107 at (22.2, 4.8, 42.6), 117.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (20.8, 3.7, 35.6), 118.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (24.4, 4.3, 39.4), 120.6 m, hp 524346210669/524346210669, awake false, state `idle`
- fps 93, gpu 10.4 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 257 ms
terrain meshes in 163 ms
trees: 521 in 3125 ms
flora done in 4400 ms
world ready in 8912 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-215235
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-215346
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-215441

```
