# Bug 20261229-191312

- **Category:** Visual
- **Reported:** 2026-12-29 19:13:12
- **Status:** fixed

## What happened
the two higher floating islands look identical, move them further apart and give each their own look instead. also look at the waterfalls, the part where the small pond transitions into the actual waterfall it has a cutoff, make it flow better

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (109.0, 214.4, -68.4), yaw 2.53, state `move`, hp 3097/3097, qi 61679646970/70166496394, on floor false, velocity (0.0, -0.0, -0.0)
- terrain height here 12.43, swimming false, riding true
- camera at (102.9, 219.2, -74.1) looking (0.7, -0.4, 0.6)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 80
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10661s
- storm 0.00
- foes alive: 284; nearest:
  - ember lv91 at (202.3, 206.0, -72.6), 93.7 m, hp 16418045477/16418045477, awake false, state `idle`
  - icewraith lv87 at (204.1, 206.0, -80.3), 96.2 m, hp 354645386/354645386, awake false, state `idle`
  - blood lv85 at (204.9, 206.0, -72.8), 96.3 m, hp 252773033/252773033, awake false, state `idle`
  - blood lv84 at (212.1, 206.0, -79.8), 104.0 m, hp 208495776/208495776, awake false, state `idle`
  - icewraith lv84 at (213.1, 206.0, -75.8), 104.7 m, hp 199018695/199018695, awake false, state `idle`
  - icewraith lv81 at (215.8, 206.0, -77.9), 107.5 m, hp 111684636/111684636, awake false, state `idle`
- fps 165, gpu 2.5 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
