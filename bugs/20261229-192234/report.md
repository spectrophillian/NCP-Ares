# Bug 20261229-192234

- **Category:** Visual
- **Reported:** 2026-12-29 19:22:34
- **Status:** fixed

## What happened
rework every settlement to match the aesthetic of the training or cultivation zone that is nearest it. at the water one make the village in the center of a large lake

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-513.9, 18.5, -390.6), yaw 5.13, state `sit`, hp 3169/3169, qi 54675323954/70179194604, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 18.49, swimming false, riding false
- camera at (-510.1, 21.5, -385.6) looking (-0.6, -0.3, -0.8)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -403/296; fatigue 0
- path `demonic`/`abyssal`, rep -910, core 0, blood 7, method still tier 0, dark `` 0
- stones 13.0K, merit 0, kills 35
- mission `` 0, met elder true, won false, play time 10909s
- storm 0.00
- foes alive: 298; nearest:
  - fox lv16 at (-511.7, 20.3, -426.4), 36.0 m, hp 253/253, awake false, state `idle`
  - fox lv19 at (-488.0, 18.9, -425.9), 43.8 m, hp 451/451, awake false, state `idle`
  - bandit lv18 at (-472.0, 18.5, -419.0), 50.6 m, hp 486/486, awake false, state `idle`
  - bandit lv14 at (-480.5, 19.4, -442.9), 62.2 m, hp 225/225, awake false, state `idle`
  - fox lv19 at (-485.2, 21.6, -463.9), 78.8 m, hp 451/451, awake false, state `idle`
  - fox lv19 at (-467.2, 20.7, -463.6), 86.7 m, hp 451/451, awake false, state `idle`
- fps 165, gpu 1.7 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 246 ms
terrain generated in 2536 ms
terrain meshes in 356 ms
Stone Forest: 1101 spires
outlands in 3946 ms
trees: 982 in 603 ms
trees behind the sects: 450
flora done in 2219 ms
far lights: 995
world ready in 15095 ms
bug report saved: bugs/20261229-190954
bug report saved: bugs/20261229-191052
bug report saved: bugs/20261229-191312
bug report saved: bugs/20261229-191506
bug report saved: bugs/20261229-191608
bug report saved: bugs/20261229-191719
bug report saved: bugs/20261229-191757
bug report saved: bugs/20261229-191837
bug report saved: bugs/20261229-191855
bug report saved: bugs/20261229-191940
bug report saved: bugs/20261229-192120

```
