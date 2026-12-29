# Bug 20261229-192120

- **Category:** Visual
- **Reported:** 2026-12-29 19:21:21
- **Status:** fixed

## What happened
it seems the guards in the long wall area dont respawn, make sure that they do respawn.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-591.9, 71.6, -170.2), yaw 0.17, state `move`, hp 3097/3097, qi 1704398234/70166496394, on floor false, velocity (0.0, -0.0, 0.1)
- terrain height here 19.61, swimming false, riding true
- camera at (-586.7, 80.5, -170.5) looking (-0.6, -0.8, 0.0)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 0
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10882s
- storm 0.00
- foes alive: 309; nearest:
  - soldier lv19 at (-600.2, 19.7, -173.4), 52.7 m, hp 937/937, awake true, state `chase`
  - soldier lv20 at (-601.9, 19.7, -173.6), 53.0 m, hp 1136/1136, awake true, state `chase`
  - soldier lv17 at (-597.4, 19.7, -181.6), 53.4 m, hp 637/637, awake true, state `chase`
  - soldier lv18 at (-597.3, 19.7, -184.0), 54.0 m, hp 773/773, awake true, state `chase`
  - soldier lv21 at (-608.6, 19.7, -175.0), 54.7 m, hp 1377/1377, awake true, state `chase`
  - soldier lv20 at (-570.2, 19.7, -160.2), 57.2 m, hp 1136/1136, awake false, state `idle`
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

```
