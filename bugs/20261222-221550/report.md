# Bug 20261222-221550

- **Category:** Audio
- **Reported:** 2026-12-22 22:15:50
- **Status:** open

## What happened
when speaking to someone the interact noise is way too high pitched, as well as the lightning sound effect first tone

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (2.2, 38.3, -105.1), yaw 14.73, state `move`, hp 31413565152413/31413565152413, qi 1239/1344, on floor true, velocity (0.0, 0.0, -0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-1.4, 39.7, -99.6) looking (0.5, 0.0, -0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 65, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 27
- mission `` 0, met elder true, won false, play time 781s
- storm 0.00
- interact target: Gate Disciple Han
- foes alive: 32; nearest:
  - guard lv107 at (19.6, 2.6, 31.3), 142.1 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (22.6, 2.4, 31.0), 142.2 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (28.5, 2.4, 30.4), 142.7 m, hp 524346210669/524346210669, awake false, state `idle`
  - rogue lv106 at (64.1, 0.8, 26.7), 150.4 m, hp 325224350085/325224350085, awake false, state `idle`
  - rogue lv105 at (90.5, 5.1, 41.2), 174.1 m, hp 262235405649/262235405649, awake false, state `idle`
  - fox lv106 at (200.5, 9.1, -46.5), 208.8 m, hp 211395827555/211395827555, awake false, state `idle`
- fps 101, gpu 10.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221459

```
