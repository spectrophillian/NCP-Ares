# Bug 20261229-191757

- **Category:** Visual
- **Reported:** 2026-12-29 19:17:57
- **Status:** fixed

## What happened
the blood river is awesome but again the stream doesnt connect to the actual waterfall, connect it and make it look like it flows properly together

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-781.5, 54.3, 82.8), yaw 4.00, state `move`, hp 3097/3097, qi 20012393194/70166496394, on floor false, velocity (-0.1, 0.1, -0.1)
- terrain height here 44.53, swimming false, riding true
- camera at (-777.6, 63.2, 86.1) looking (-0.4, -0.8, -0.4)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.0B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -450/296; fatigue 4
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 10815s
- storm 0.00
- foes alive: 300; nearest:
  - blood lv26 at (-747.3, 19.5, 61.3), 53.3 m, hp 2940/2940, awake false, state `idle`
  - riverblade lv25 at (-738.6, 19.5, 81.0), 55.3 m, hp 2535/2535, awake false, state `idle`
  - riverblade lv21 at (-748.3, 19.5, 54.1), 56.0 m, hp 1173/1173, awake false, state `idle`
  - riverpatriarch lv28 at (-739.6, 19.5, 101.2), 57.5 m, hp 78570/78570, awake false, state `idle`
  - riverblade lv26 at (-738.4, 19.5, 53.4), 62.8 m, hp 3073/3073, awake false, state `idle`
  - riverblade lv26 at (-725.7, 19.5, 90.1), 66.2 m, hp 3073/3073, awake false, state `idle`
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

```
