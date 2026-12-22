# Bug 20261222-223135

- **Category:** Visual
- **Reported:** 2026-12-22 22:31:35
- **Status:** open

## What happened
teahouse is partially floating and the other part is buries inside the hill, make it connect properly

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (34.8, 8.7, 66.0), yaw 0.37, state `move`, hp 31413565152413/31413565152413, qi 1249/1344, on floor false, velocity (0.0, 0.0, 0.0)
- terrain height here 6.56, swimming false, riding true
- camera at (31.9, 14.3, 58.5) looking (0.3, -0.4, 0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 53, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 30
- mission `` 0, met elder true, won true, play time 958s
- storm 0.00
- foes alive: 32; nearest:
  - guard lv107 at (23.0, 3.6, 34.7), 33.8 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (11.3, 3.6, 36.8), 37.8 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (22.3, 0.6, 26.1), 42.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - bandit lv105 at (104.7, 5.0, 35.4), 76.4 m, hp 222900094801/222900094801, awake false, state `idle`
  - rogue lv106 at (108.0, 5.8, 42.1), 77.1 m, hp 325224350085/325224350085, awake false, state `idle`
  - bandit lv107 at (7.6, 17.4, 161.8), 100.0 m, hp 342841753130/342841753130, awake false, state `idle`
- fps 115, gpu 7.0 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-222829
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-222924
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-223011

```
