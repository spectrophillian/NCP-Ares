# Bug 20261222-215235

- **Category:** Visual
- **Reported:** 2026-12-22 21:52:35
- **Status:** open

## What happened
elder wen is floating in the air

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.9, 38.3, -190.0), yaw -8.14, state `move`, hp 30175510786583/30175510786583, qi 1330/1344, on floor true, velocity (-0.0, 0.0, -0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-3.4, 39.6, -188.8) looking (0.9, 0.1, -0.4)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -2.2K, core 0, blood 63, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 11
- mission `` 0, met elder true, won false, play time 308s
- storm 0.00
- interact target: Elder Wen
- foes alive: 31; nearest:
  - fox lv107 at (141.2, 11.6, -59.9), 194.5 m, hp 262173105334/262173105334, awake false, state `idle`
  - guard lv107 at (27.7, 1.1, 27.7), 222.8 m, hp 524346210669/524346210669, awake false, state `idle`
  - fox lv105 at (181.7, 9.9, -59.5), 226.2 m, hp 170453013671/170453013671, awake false, state `idle`
  - guard lv107 at (12.3, 3.7, 36.5), 229.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - fox lv105 at (186.5, 9.5, -47.8), 237.0 m, hp 170453013671/170453013671, awake false, state `idle`
  - guard lv107 at (19.3, 5.1, 45.4), 238.6 m, hp 524346210669/524346210669, awake false, state `idle`
- fps 112, gpu 7.6 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 257 ms
terrain meshes in 163 ms
trees: 521 in 3125 ms
flora done in 4400 ms
world ready in 8912 ms

```
