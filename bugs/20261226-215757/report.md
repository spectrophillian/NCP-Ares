# Bug 20261226-215757

- **Category:** Visual
- **Reported:** 2026-12-26 21:57:57
- **Status:** fixed

## What happened
waterwheel spins in the wrong direction

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (140.3, 21.5, -742.2), yaw 17.40, state `move`, hp 1957218/1957218, qi 149812232/177350877, on floor false, velocity (-0.0, -0.0, -0.0)
- terrain height here 17.42, swimming false, riding true
- camera at (146.7, 29.2, -741.0) looking (-0.7, -0.7, -0.1)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 108M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24682s
- storm 0.00
- foes alive: 181; nearest:
  - fox lv15 at (196.0, 21.4, -632.4), 123.1 m, hp 208/208, awake false, state `idle`
  - bandit lv17 at (192.3, 21.4, -620.2), 132.6 m, hp 401/401, awake false, state `idle`
  - fox lv15 at (165.9, 16.8, -610.7), 134.1 m, hp 208/208, awake false, state `idle`
  - banditking lv24 at (162.1, 17.2, -606.1), 137.9 m, hp 23639/23639, awake false, state `idle`
  - bandit lv14 at (190.1, 20.5, -611.1), 140.3 m, hp 225/225, awake false, state `idle`
  - fox lv19 at (207.8, 20.6, -618.0), 141.4 m, hp 451/451, awake false, state `idle`
- fps 165, gpu 1.5 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 249 ms
terrain generated in 1930 ms
terrain meshes in 525 ms
Stone Forest: 1101 spires
outlands in 3933 ms
trees: 982 in 628 ms
flora done in 1953 ms
far lights: 734
world ready in 14376 ms

```
