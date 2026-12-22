# Bug 20261222-223011

- **Category:** Other
- **Reported:** 2026-12-22 22:30:11
- **Status:** open

## What happened
much is unclear, add simple tutorials in the way of a guidebook

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.3, 38.5, -140.0), yaw 10.07, state `move`, hp 31413565152413/31413565152413, qi 1227/1344, on floor true, velocity (-0.0, 0.0, -0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (1.6, 42.3, -134.3) looking (-0.3, -0.4, -0.9)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 53, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 30
- mission `` 0, met elder true, won true, play time 895s
- storm 0.00
- foes alive: 32; nearest:
  - guard lv107 at (16.8, 1.3, 27.2), 172.1 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (13.6, 3.5, 34.6), 178.6 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (26.1, 3.8, 34.6), 180.0 m, hp 524346210669/524346210669, awake false, state `idle`
  - rogue lv106 at (97.7, 5.5, 40.2), 207.8 m, hp 325224350085/325224350085, awake false, state `idle`
  - bandit lv105 at (104.2, 5.9, 40.9), 211.5 m, hp 222900094801/222900094801, awake false, state `idle`
  - fox lv105 at (210.5, 9.5, -65.4), 225.5 m, hp 170453013671/170453013671, awake false, state `idle`
- fps 138, gpu 6.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
