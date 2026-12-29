# Bug 20261229-191855

- **Category:** Visual
- **Reported:** 2026-12-29 19:18:55
- **Status:** fixed

## What happened
the circle in the screenshot is clipping through the ground

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-1143.3, 67.4, 8.9), yaw 3.75, state `move`, hp 3097/3097, qi 14225904951/70166496394, on floor false, velocity (-0.0, -0.0, -0.0)
- terrain height here 60.38, swimming false, riding true
- camera at (-1144.9, 76.4, 4.1) looking (0.2, -0.8, 0.5)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 0
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10836s
- storm 0.00
- foes alive: 300; nearest:
  - riverpatriarch lv116 at (-1151.2, 60.0, 31.3), 24.8 m, hp 1798895487930/1798895487930, awake false, state `idle`
  - blood lv109 at (-1166.4, 60.0, 16.9), 25.5 m, hp 25700067370/25700067370, awake false, state `idle`
  - blood lv114 at (-1158.4, 60.0, 29.8), 26.8 m, hp 67313420861/67313420861, awake false, state `idle`
  - blood lv111 at (-1137.1, 59.8, 34.8), 27.7 m, hp 37774717214/37774717214, awake false, state `idle`
  - riverblade lv112 at (-1153.2, 60.0, 38.0), 31.6 m, hp 47878425173/47878425173, awake false, state `idle`
  - riverblade lv113 at (-1163.6, 60.0, 44.8), 41.9 m, hp 58046138947/58046138947, awake false, state `idle`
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

```
