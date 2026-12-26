# Bug 20261226-210303

- **Category:** Visual
- **Reported:** 2026-12-26 21:03:04
- **Status:** fixed

## What happened
water at the terrace ends in a wheel against a small hill, animate the wheel to spin and make a small lake where the water comes out

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (139.2, 21.7, -738.9), yaw -4.80, state `move`, hp 1957218/1957218, qi 75756349/176766544, on floor false, velocity (0.0, 0.0, 0.0)
- terrain height here 18.50, swimming false, riding true
- camera at (147.0, 32.0, -730.3) looking (-0.5, -0.6, -0.6)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24477s
- storm 0.00
- foes alive: 165; nearest:
  - bandit lv15 at (189.4, 21.0, -628.8), 120.9 m, hp 273/273, awake false, state `idle`
  - bandit lv22 at (184.1, 18.9, -620.0), 127.1 m, hp 1051/1051, awake false, state `idle`
  - fox lv14 at (135.7, 17.0, -611.1), 127.9 m, hp 172/172, awake false, state `idle`
  - bandit lv17 at (174.9, 16.3, -613.4), 130.5 m, hp 401/401, awake false, state `idle`
  - bandit lv16 at (178.9, 17.6, -602.8), 141.8 m, hp 331/331, awake false, state `idle`
  - bandit lv20 at (200.4, 19.6, -596.4), 155.0 m, hp 715/715, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 245 ms
terrain generated in 1698 ms
terrain meshes in 511 ms
Stone Forest: 1082 spires
outlands in 2525 ms
trees: 982 in 612 ms
flora done in 1890 ms
far lights: 583
world ready in 12566 ms
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205711
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205832
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205916
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-210043
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-210130

```
