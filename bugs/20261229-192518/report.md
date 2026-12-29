# Bug 20261229-192518

- **Category:** Visual
- **Reported:** 2026-12-29 19:25:18
- **Status:** fixed

## What happened
add guards stationd on the actual long wall, archers preferably.

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-358.8, 135.7, -218.3), yaw 6.32, state `move`, hp 3169/3169, qi 38800407197/70183596377, on floor false, velocity (0.1, 0.0, 0.4)
- terrain height here 56.15, swimming false, riding true
- camera at (-354.8, 142.8, -224.1) looking (-0.5, -0.6, 0.6)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -403/296; fatigue 0
- path `demonic`/`abyssal`, rep -910, core 0, blood 7, method still tier 0, dark `` 0
- stones 13.0K, merit 0, kills 35
- mission `` 0, met elder true, won false, play time 11027s
- storm 0.00
- foes alive: 300; nearest:
  - rogue lv15 at (-363.6, 20.8, -281.8), 131.3 m, hp 321/321, awake false, state `idle`
  - banditking lv18 at (-378.3, 19.9, -284.7), 134.8 m, hp 7444/7444, awake false, state `idle`
  - bandit lv15 at (-374.7, 19.6, -290.2), 137.5 m, hp 273/273, awake false, state `idle`
  - bandit lv14 at (-394.1, 17.5, -279.2), 137.5 m, hp 225/225, awake false, state `idle`
  - bandit lv10 at (-374.7, 18.5, -309.0), 149.0 m, hp 104/104, awake false, state `idle`
  - bandit lv18 at (-477.0, 17.9, -413.8), 257.0 m, hp 486/486, awake false, state `idle`
- fps 165, gpu 2.0 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: bugs/20261229-192453

```
