# Bug 20261222-215441

- **Category:** Gameplay
- **Reported:** 2026-12-22 21:54:41
- **Status:** open

## What happened
flying is very jittery

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-4.0, 50.1, -80.1), yaw -3.12, state `move`, hp 30175510786583/30175510786583, qi 1311/1344, on floor false, velocity (-0.0, 0.0, -0.1)
- terrain height here 27.09, swimming false, riding true
- camera at (-3.9, 54.1, -75.4) looking (-0.0, -0.5, -0.9)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -2.2K, core 0, blood 63, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 11
- mission `` 0, met elder true, won false, play time 363s
- storm 0.00
- foes alive: 33; nearest:
  - guard lv107 at (12.1, 3.4, 32.6), 123.0 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (22.8, 4.0, 36.9), 128.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (31.1, 4.0, 41.7), 134.8 m, hp 524346210669/524346210669, awake false, state `idle`
  - bandit lv105 at (78.3, 5.2, 42.4), 154.2 m, hp 222900094801/222900094801, awake false, state `idle`
  - fox lv107 at (145.5, 11.6, -57.6), 156.0 m, hp 262173105334/262173105334, awake false, state `idle`
  - rogue lv106 at (101.5, 7.8, 54.8), 176.4 m, hp 325224350085/325224350085, awake false, state `idle`
- fps 113, gpu 7.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
