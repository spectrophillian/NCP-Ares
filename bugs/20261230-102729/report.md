# Bug 20261230-102729

- **Category:** Gameplay
- **Reported:** 2026-12-30 10:27:29
- **Status:** fixed

## What happened
only one pill can be active at a time, make it so at the start you can only use 1 pill but as you break through you unlock quests that let you use more pills at the same time, up to 6 maximum

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-260.1, 240.4, -209.9), yaw 1.20, state `sit`, hp 3272/3272, qi 765006372347616640/765025654107654400, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 9.61, swimming false, riding false
- camera at (-266.5, 242.0, -208.7) looking (1.0, -0.1, -0.2)
- character "Mia" (save c_mia_1798337685)
- qi lvl 88 (Tribulation Crossing VIII), cult 43.9Qa/272Qa, essence 0; body lvl 23 (Sinew Binding VI), -334/296; fatigue 0
- path `demonic`/`abyssal`, rep -860, core 0, blood 18, method still tier 0, dark `` 0
- stones 27.6K, merit 0, kills 58
- mission `` 0, met elder true, won false, play time 18895s
- storm 0.00
- foes alive: 284; nearest:
  - blood lv89 at (-201.3, 236.0, -203.0), 59.4 m, hp 546090550/546090550, awake false, state `idle`
  - icewraith lv85 at (-197.5, 236.0, -211.1), 62.8 m, hp 241283350/241283350, awake false, state `idle`
  - assassin lv85 at (-196.6, 236.0, -197.7), 64.9 m, hp 172345250/172345250, awake false, state `idle`
  - blood lv87 at (-194.7, 236.0, -206.6), 65.6 m, hp 371533262/371533262, awake false, state `idle`
  - assassin lv83 at (-191.0, 236.0, -213.9), 69.4 m, hp 117255266/117255266, awake false, state `idle`
  - blood lv85 at (-190.6, 236.0, -195.5), 71.1 m, hp 252773033/252773033, awake false, state `idle`
- fps 165, gpu 2.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 242 ms
terrain generated in 2449 ms
terrain meshes in 311 ms
Stone Forest: 1097 spires
outlands in 4310 ms
trees: 982 in 727 ms
trees behind the sects: 450
flora done in 2407 ms
far lights: 1151
world ready in 17145 ms
bug report saved: res://bugs/20261230-102605
bug report saved: res://bugs/20261230-102637

```
