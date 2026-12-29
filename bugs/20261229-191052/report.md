# Bug 20261229-191052

- **Category:** Visual
- **Reported:** 2026-12-29 19:10:52
- **Status:** fixed

## What happened
some training and cultivation zones have the same multiplier. apart from sect specific zones make sure no 2 zones have the same multiplier

## Game state
- mode `dialog`, screen `map`, paused: true (when F8 was pressed)
- player at (71.7, 58.2, -31.5), yaw 7.28, state `move`, hp 3097/3097, qi 68623432863/70166496394, on floor false, velocity (0.4, 0.0, 0.2)
- terrain height here 5.26, swimming false, riding true
- camera at (69.8, 60.7, -40.3) looking (0.2, -0.1, 1.0)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 93
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10636s
- storm 0.00
- foes alive: 284; nearest:
  - foxqueen lv9 at (134.0, 5.8, -20.0), 82.2 m, hp 1214/1214, awake false, state `idle`
  - banditking lv7 at (79.2, 5.0, 41.2), 90.4 m, hp 895/895, awake false, state `idle`
  - fox lv6 at (148.6, 6.7, -31.1), 92.6 m, hp 36/36, awake false, state `idle`
  - fox lv4 at (74.8, 5.5, 45.2), 93.2 m, hp 25/25, awake false, state `idle`
  - bandit lv5 at (78.2, 5.9, 48.1), 95.5 m, hp 39/39, awake false, state `idle`
  - guard lv6 at (22.0, 3.4, 34.1), 98.9 m, hp 73/73, awake false, state `idle`
- fps 165, gpu 2.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
