# Bug 20261222-221459

- **Category:** Visual
- **Reported:** 2026-12-22 22:14:59
- **Status:** open

## What happened
elder wen is now inside of a pillar

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.2, 38.5, -193.0), yaw 9.58, state `move`, hp 31413565152413/31413565152413, qi 1201/1344, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (0.3, 42.5, -187.0) looking (-0.1, -0.4, -0.9)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 65, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 27
- mission `` 0, met elder true, won false, play time 764s
- storm 0.00
- interact target: Elder Wen
- foes alive: 31; nearest:
  - guard lv107 at (31.9, 1.7, 29.1), 227.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (13.1, 3.3, 32.5), 228.7 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (19.4, 3.0, 32.6), 229.2 m, hp 524346210669/524346210669, awake false, state `idle`
  - rogue lv106 at (70.1, 3.4, 32.7), 239.0 m, hp 325224350085/325224350085, awake false, state `idle`
  - fox lv106 at (211.9, 10.2, -68.3), 247.7 m, hp 211395827555/211395827555, awake false, state `idle`
  - fox lv106 at (205.8, 9.3, -58.5), 247.8 m, hp 211395827555/211395827555, awake false, state `idle`
- fps 165, gpu 2.5 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 255 ms
terrain meshes in 163 ms
trees: 521 in 2589 ms
flora done in 3821 ms
world ready in 8030 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221243
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221331
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221440

```
