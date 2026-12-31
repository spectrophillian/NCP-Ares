# Bug 20261230-111734

- **Category:** Gameplay
- **Reported:** 2026-12-30 11:17:34
- **Status:** fixed

## What happened
when an assistant gathers it should still give gathering exp to the player at a reduced rate

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-278.6, 10.8, 113.2), yaw 21.78, state `train`, hp 55924/154570, qi 839464602520665088/839464602520665088, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 10.78, swimming false, riding false
- camera at (-274.3, 16.7, 111.0) looking (-0.7, -0.7, 0.3)
- character "Mia" (save c_mia_1798337685)
- qi lvl 88 (Tribulation Crossing VIII), cult 118Qa/272Qa, essence 0; body lvl 38 (Marrow Washing III), 5.1K/6.8K; fatigue 0
- path `demonic`/`abyssal`, rep -11.2K, core 0, blood 288, method still tier 0, dark `guards` 3
- stones 960K, merit 0, kills 102
- mission `` 0, met elder true, won false, play time 19610s
- storm 0.00
- foes alive: 301; nearest:
  - bandit lv1 at (-218.0, 14.0, 102.8), 61.6 m, hp 18/18, awake false, state `idle`
  - bandit lv4 at (-217.1, 14.0, 120.2), 62.0 m, hp 32/32, awake false, state `idle`
  - bandit lv2 at (-211.8, 14.0, 107.0), 67.2 m, hp 22/22, awake false, state `idle`
  - bandit lv2 at (-214.1, 14.0, 88.4), 69.2 m, hp 22/22, awake false, state `idle`
  - bandit lv3 at (-201.3, 14.0, 108.2), 77.5 m, hp 27/27, awake false, state `idle`
  - tiger lv7 at (-198.3, 14.0, 109.6), 80.5 m, hp 447/447, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: res://bugs/20261230-111522

```
