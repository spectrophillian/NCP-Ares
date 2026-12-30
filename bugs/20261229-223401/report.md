# Bug 20261229-223401

- **Category:** Visual
- **Reported:** 2026-12-29 22:34:01
- **Status:** fixed

## What happened
the same waterfall at the hanging monastery clips into the ground where it meets the cliff halfway down

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (608.3, 56.7, -444.1), yaw 2.45, state `move`, hp 3207/3207, qi 61041543164/70268155399, on floor false, velocity (-0.0, -0.0, -0.0)
- terrain height here 43.98, swimming false, riding true
- camera at (609.2, 69.4, -435.0) looking (-0.1, -0.8, -0.6)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.1B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -377/296; fatigue 0
- path `demonic`/`abyssal`, rep -903, core 0, blood 7, method still tier 0, dark `` 0
- stones 18.2K, merit 0, kills 37
- mission `` 0, met elder true, won false, play time 11678s
- storm 0.00
- foes alive: 300; nearest:
  - rogue lv15 at (300.3, 24.8, -393.5), 313.7 m, hp 321/321, awake false, state `idle`
  - bandit lv13 at (294.7, 27.9, -385.7), 320.3 m, hp 185/185, awake false, state `idle`
  - bandit lv13 at (290.5, 24.9, -385.7), 324.7 m, hp 185/185, awake false, state `idle`
  - bandit lv16 at (283.4, 23.3, -388.3), 331.4 m, hp 331/331, awake false, state `idle`
  - banditking lv18 at (280.9, 21.9, -378.5), 335.7 m, hp 7444/7444, awake false, state `idle`
  - fang lv23 at (727.7, 18.5, -110.0), 356.8 m, hp 2324/2324, awake false, state `idle`
- fps 165, gpu 1.6 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 249 ms
terrain generated in 2582 ms
terrain meshes in 357 ms
Stone Forest: 1097 spires
outlands in 4642 ms
trees: 982 in 614 ms
trees behind the sects: 450
flora done in 2258 ms
far lights: 1151
world ready in 17194 ms
bug report saved: res://bugs/20261229-223338

```
