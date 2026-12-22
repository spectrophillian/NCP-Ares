# Bug 20261222-220033

- **Category:** Visual
- **Reported:** 2026-12-22 22:00:33
- **Status:** open

## What happened
the trees in the plaza aint got no branches

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (14.9, 43.9, -149.6), yaw 5.35, state `move`, hp 31413565152413/31413565152413, qi 1298/1344, on floor false, velocity (-0.0, -0.0, 0.0)
- terrain height here 38.00, swimming false, riding true
- camera at (18.1, 45.8, -145.4) looking (-0.6, -0.1, -0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 64, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 20
- mission `` 0, met elder true, won false, play time 630s
- storm 0.00
- foes alive: 33; nearest:
  - fox lv107 at (141.8, 11.2, -56.3), 160.8 m, hp 262173105334/262173105334, awake false, state `idle`
  - guard lv107 at (11.6, 3.3, 31.7), 185.8 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (19.8, 3.4, 34.3), 188.4 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (18.3, 3.8, 36.6), 190.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - fox lv107 at (84.8, 4.5, 35.1), 201.4 m, hp 262173105334/262173105334, awake false, state `idle`
  - fox lv105 at (183.5, 9.5, -43.6), 202.1 m, hp 170453013671/170453013671, awake false, state `idle`
- fps 165, gpu 4.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-215657

```
