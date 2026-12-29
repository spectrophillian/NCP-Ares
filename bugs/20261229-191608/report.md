# Bug 20261229-191608

- **Category:** Visual
- **Reported:** 2026-12-29 19:16:08
- **Status:** fixed

## What happened
the light on top of the righteous sect tower is super bright from far away but no illumination close up, either reduce the light from afar or make it glow more from close up

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (15.8, 64.3, 761.3), yaw -7.63, state `move`, hp 3097/3097, qi 35633642241/70166496394, on floor false, velocity (-0.0, -0.0, 0.0)
- terrain height here 22.34, swimming false, riding true
- camera at (22.0, 67.7, 754.9) looking (-0.7, -0.2, 0.7)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 33
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10757s
- storm 0.00
- foes alive: 300; nearest:
  - enforcer lv13 at (25.9, 22.4, 750.6), 44.4 m, hp 317/317, awake true, state `chase`
  - enforcer lv10 at (15.7, 22.4, 699.0), 75.0 m, hp 177/177, awake false, state `idle`
  - enforcer lv16 at (22.1, 22.4, 698.3), 75.9 m, hp 564/564, awake false, state `idle`
  - enforcer lv14 at (-1.1, 22.4, 691.7), 82.9 m, hp 384/384, awake false, state `idle`
  - enforcer lv15 at (-1.9, 22.4, 689.8), 84.7 m, hp 465/465, awake false, state `idle`
  - bandit lv18 at (61.6, 15.2, 655.7), 125.1 m, hp 486/486, awake false, state `idle`
- fps 165, gpu 1.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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

```
