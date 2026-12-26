# Bug 20261226-205711

- **Category:** Visual
- **Reported:** 2026-12-26 20:57:11
- **Status:** fixed

## What happened
misty hollow springs has the puddles clipping into the ground and road

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (558.1, 25.5, -272.8), yaw 0.25, state `move`, hp 1957218/1957218, qi 157418575/176766544, on floor false, velocity (0.0, -0.0, 0.0)
- terrain height here 16.32, swimming false, riding true
- camera at (553.0, 40.3, -275.8) looking (0.4, -0.9, 0.2)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24274s
- storm 0.00
- foes alive: 157; nearest:
  - fang lv26 at (728.0, 18.8, -103.9), 239.6 m, hp 4142/4142, awake false, state `idle`
  - fang lv26 at (727.0, 18.8, -99.6), 242.0 m, hp 4142/4142, awake false, state `idle`
  - bandit lv22 at (739.9, 18.8, -93.9), 255.1 m, hp 1051/1051, awake false, state `idle`
  - bandit lv26 at (738.6, 18.8, -88.3), 258.2 m, hp 2271/2271, awake false, state `idle`
  - bandit lv26 at (738.4, 18.8, -87.9), 258.4 m, hp 2271/2271, awake false, state `idle`
  - fangelder lv28 at (732.3, 18.8, -75.4), 263.4 m, hp 88391/88391, awake false, state `idle`
- fps 165, gpu 1.7 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
