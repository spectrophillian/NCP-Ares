# Bug 20261230-102637

- **Category:** Visual
- **Reported:** 2026-12-30 10:26:37
- **Status:** fixed

## What happened
pill effect and time isnt shown anywhere, put it near the active quest and weather/time

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-260.1, 240.4, -209.9), yaw 1.20, state `sit`, hp 3272/3272, qi 763405986264478592/763425268024516352, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 9.61, swimming false, riding false
- camera at (-265.5, 242.1, -206.3) looking (0.8, -0.1, -0.6)
- character "Mia" (save c_mia_1798337685)
- qi lvl 88 (Tribulation Crossing VIII), cult 42.3Qa/272Qa, essence 0; body lvl 23 (Sinew Binding VI), -334/296; fatigue 0
- path `demonic`/`abyssal`, rep -860, core 0, blood 18, method still tier 0, dark `` 0
- stones 27.6K, merit 0, kills 58
- mission `` 0, met elder true, won false, play time 18894s
- storm 0.00
- foes alive: 284; nearest:
  - blood lv89 at (-201.8, 236.0, -205.3), 58.7 m, hp 546090550/546090550, awake false, state `idle`
  - icewraith lv85 at (-198.7, 236.0, -209.0), 61.6 m, hp 241283350/241283350, awake false, state `idle`
  - assassin lv85 at (-198.9, 236.0, -198.1), 62.5 m, hp 172345250/172345250, awake false, state `idle`
  - blood lv87 at (-192.4, 236.0, -207.2), 67.9 m, hp 371533262/371533262, awake false, state `idle`
  - blood lv85 at (-193.0, 236.0, -195.9), 68.7 m, hp 252773033/252773033, awake false, state `idle`
  - assassin lv83 at (-190.3, 236.0, -211.6), 70.0 m, hp 117255266/117255266, awake false, state `idle`
- fps 165, gpu 2.3 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
