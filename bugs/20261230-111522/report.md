# Bug 20261230-111522

- **Category:** Gameplay
- **Reported:** 2026-12-30 11:15:23
- **Status:** fixed

## What happened
herbs come in too fast. let's add a menu to manage assistants, each assistant can be assigned a specific herb they gather, max speed per assistant now one gather per 5s

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-91.1, 69.9, -45.8), yaw 18.20, state `move`, hp 10170/29094, qi 831804950240329472/839464602520665088, on floor false, velocity (-0.1, -0.0, 0.2)
- terrain height here -1.03, swimming false, riding true
- camera at (-85.8, 73.4, -52.8) looking (-0.6, -0.2, 0.8)
- character "Mia" (save c_mia_1798337685)
- qi lvl 88 (Tribulation Crossing VIII), cult 118Qa/272Qa, essence 0; body lvl 34 (Bone Refining VIII), -6.0K/2.1K; fatigue 0
- path `demonic`/`abyssal`, rep -11.2K, core 0, blood 288, method still tier 0, dark `guards` 3
- stones 960K, merit 0, kills 102
- mission `` 0, met elder true, won false, play time 19516s
- storm 0.00
- foes alive: 301; nearest:
  - bandit lv3 at (-80.3, 12.7, 80.3), 138.9 m, hp 27/27, awake false, state `idle`
  - assassin lv6 at (-75.8, 13.4, 84.3), 142.7 m, hp 42/42, awake false, state `idle`
  - bandit lv1 at (-74.6, 13.1, 89.5), 147.7 m, hp 18/18, awake false, state `idle`
  - guard lv8 at (11.8, 3.9, 39.7), 149.2 m, hp 108/108, awake false, state `idle`
  - guard lv9 at (15.7, 3.7, 35.9), 149.9 m, hp 131/131, awake false, state `idle`
  - guard lv9 at (19.0, 3.9, 37.3), 152.9 m, hp 131/131, awake false, state `idle`
- fps 165, gpu 2.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 253 ms
terrain generated in 2500 ms
terrain meshes in 315 ms
Stone Forest: 1097 spires
outlands in 4427 ms
trees: 982 in 609 ms
trees behind the sects: 450
flora done in 2232 ms
far lights: 1151
world ready in 16564 ms

```
