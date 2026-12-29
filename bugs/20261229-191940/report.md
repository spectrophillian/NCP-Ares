# Bug 20261229-191940

- **Category:** Visual
- **Reported:** 2026-12-29 19:19:40
- **Status:** fixed

## What happened
there is a boss called shrine demon lord, outside of the demonic sect no enemies or npc can be called anything with demon

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-1094.2, 102.5, -13.8), yaw -2.77, state `move`, hp 3097/3097, qi 8561954105/70166496394, on floor false, velocity (-0.4, 0.0, -0.6)
- terrain height here 56.11, swimming false, riding true
- camera at (-1092.0, 109.5, -6.9) looking (-0.2, -0.6, -0.8)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 0
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10857s
- storm 0.00
- foes alive: 300; nearest:
  - blood lv111 at (-1132.4, 59.9, 29.5), 71.7 m, hp 37774717214/37774717214, awake false, state `idle`
  - assassin lv149 at (-1073.9, 64.5, -75.7), 75.4 m, hp 38809856865598/38809856865598, awake false, state `idle`
  - assassin lv144 at (-1078.7, 64.9, -81.6), 79.0 m, hp 14817489934647/14817489934647, awake false, state `idle`
  - riverpatriarch lv116 at (-1151.8, 60.0, 29.1), 83.4 m, hp 1798895487930/1798895487930, awake false, state `idle`
  - blood lv109 at (-1163.4, 60.0, 16.2), 86.5 m, hp 25700067370/25700067370, awake false, state `idle`
  - riverblade lv112 at (-1156.9, 60.0, 34.0), 89.5 m, hp 47878425173/47878425173, awake false, state `idle`
- fps 165, gpu 2.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
