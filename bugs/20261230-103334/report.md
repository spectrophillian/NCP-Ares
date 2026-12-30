# Bug 20261230-103334

- **Category:** Gameplay
- **Reported:** 2026-12-30 10:33:34
- **Status:** fixed

## What happened
change bloodstones: Each bloodstone provides a 0.01x temporary boost to both your Qi/Training and your Breakthrough Speed. Using one at a time keeps a temporary 1.001x multiplier, increasing by 10 minutes each time. Using 10 bloodstones would provide a 1.01x multiplier for 10 minutes, and using 10 more bloodstones (in bulk) would provide 10 more minutes to that same multiplier. so when using 20 bloodstones at once it would be 1.02x multiplier for 10 minutes and if using 20 again it would be 1.02x for 20 minutes

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-260.1, 240.4, -209.9), yaw 1.20, state `sit`, hp 3272/3272, qi 900558012009386240/900577402093918720, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 9.61, swimming false, riding false
- camera at (-264.8, 243.1, -214.9) looking (0.7, -0.2, 0.7)
- character "Mia" (save c_mia_1798337685)
- qi lvl 88 (Tribulation Crossing VIII), cult 179Qa/272Qa, essence 0; body lvl 23 (Sinew Binding VI), -334/296; fatigue 0
- path `demonic`/`abyssal`, rep -860, core 0, blood 18, method still tier 0, dark `` 0
- stones 27.6K, merit 0, kills 58
- mission `` 0, met elder true, won false, play time 19012s
- storm 0.00
- foes alive: 284; nearest:
  - blood lv87 at (-200.2, 236.0, -202.9), 60.5 m, hp 371533262/371533262, awake false, state `idle`
  - icewraith lv85 at (-197.6, 236.0, -213.4), 62.7 m, hp 241283350/241283350, awake false, state `idle`
  - blood lv89 at (-196.5, 236.0, -205.3), 63.9 m, hp 546090550/546090550, awake false, state `idle`
  - assassin lv85 at (-196.2, 236.0, -203.1), 64.5 m, hp 172345250/172345250, awake false, state `idle`
  - assassin lv83 at (-195.2, 236.0, -212.6), 65.1 m, hp 117255266/117255266, awake false, state `idle`
  - icewraith lv86 at (-191.9, 236.0, -215.6), 68.6 m, hp 292523549/292523549, awake false, state `idle`
- fps 165, gpu 2.4 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: res://bugs/20261230-102729

```
