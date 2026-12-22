# Bug 20261222-215346

- **Category:** Visual
- **Reported:** 2026-12-22 21:53:46
- **Status:** open

## What happened
chinese text is cool, but i cant read chinese. top right text needs to be english. pills need names and some ui elemenets overlap in the bottom left and when a bar appears it covers the skills buttons

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-0.7, 38.3, -180.1), yaw -6.15, state `move`, hp 30175510786583/30175510786583, qi 1344/1344, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-0.7, 40.0, -182.8) looking (0.0, -0.1, 1.0)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -2.2K, core 0, blood 63, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 11
- mission `` 0, met elder true, won false, play time 316s
- storm 0.00
- foes alive: 31; nearest:
  - fox lv107 at (145.0, 12.6, -62.5), 188.9 m, hp 262173105334/262173105334, awake false, state `idle`
  - guard lv107 at (28.1, 2.8, 31.5), 216.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (13.3, 3.6, 35.2), 218.5 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (16.6, 3.7, 36.4), 219.9 m, hp 524346210669/524346210669, awake false, state `idle`
  - fox lv105 at (184.7, 9.8, -52.2), 227.0 m, hp 170453013671/170453013671, awake false, state `idle`
  - fox lv105 at (185.5, 9.4, -41.9), 233.7 m, hp 170453013671/170453013671, awake false, state `idle`
- fps 115, gpu 8.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
