# Bug 20261229-191719

- **Category:** Visual
- **Reported:** 2026-12-29 19:17:19
- **Status:** fixed

## What happened
waterfall in the screenshot just spawns out of nothing, make it look like it's coming out of the mountain properly

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-807.8, 64.8, -37.5), yaw -8.09, state `move`, hp 3097/3097, qi 22045606318/70166496394, on floor false, velocity (-0.0, 0.0, -0.0)
- terrain height here -2.60, swimming false, riding true
- camera at (-802.2, 69.4, -43.9) looking (-0.6, -0.3, 0.7)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 8
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10807s
- storm 0.00
- foes alive: 300; nearest:
  - riverblade lv25 at (-733.0, 19.5, 41.6), 117.9 m, hp 2535/2535, awake false, state `idle`
  - riverblade lv21 at (-748.3, 19.5, 55.4), 119.2 m, hp 1173/1173, awake false, state `idle`
  - riverblade lv26 at (-735.2, 19.5, 49.2), 121.9 m, hp 3073/3073, awake false, state `idle`
  - blood lv26 at (-744.6, 19.5, 58.9), 123.9 m, hp 2940/2940, awake false, state `idle`
  - riverblade lv40 at (-904.0, 48.5, 41.5), 125.5 m, hp 45554/45554, awake false, state `idle`
  - blood lv40 at (-916.0, 48.5, 24.5), 125.8 m, hp 43573/43573, awake false, state `idle`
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

```
