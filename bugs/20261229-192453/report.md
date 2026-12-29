# Bug 20261229-192453

- **Category:** Visual
- **Reported:** 2026-12-29 19:24:53
- **Status:** fixed

## What happened
to clarify in the last report by the water one i mean the willow moon pool

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-557.8, 43.4, -338.2), yaw 9.36, state `move`, hp 3169/3169, qi 41242078314/70183596377, on floor false, velocity (0.0, -0.0, -0.0)
- terrain height here 19.27, swimming false, riding true
- camera at (-557.8, 51.6, -332.2) looking (0.0, -0.7, -0.7)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -403/296; fatigue 0
- path `demonic`/`abyssal`, rep -910, core 0, blood 7, method still tier 0, dark `` 0
- stones 13.0K, merit 0, kills 35
- mission `` 0, met elder true, won false, play time 11018s
- storm 0.00
- foes alive: 300; nearest:
  - fox lv16 at (-508.9, 21.1, -427.7), 104.4 m, hp 253/253, awake false, state `idle`
  - bandit lv14 at (-482.5, 17.1, -418.7), 113.3 m, hp 225/225, awake false, state `idle`
  - fox lv19 at (-490.0, 18.9, -426.2), 113.8 m, hp 451/451, awake false, state `idle`
  - bandit lv18 at (-471.9, 18.5, -411.5), 115.6 m, hp 486/486, awake false, state `idle`
  - bandit lv14 at (-475.8, 19.0, -438.3), 131.6 m, hp 225/225, awake false, state `idle`
  - fox lv19 at (-490.7, 21.0, -460.3), 141.1 m, hp 451/451, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: bugs/20261229-192234

```
