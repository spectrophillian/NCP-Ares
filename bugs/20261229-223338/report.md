# Bug 20261229-223338

- **Category:** Visual
- **Reported:** 2026-12-29 22:33:38
- **Status:** fixed

## What happened
water coming out of the mountain by the hanging monastery looks like its just spawning midair, make it look like its coming out of the mountain properly

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (610.8, 93.9, -458.8), yaw 2.02, state `move`, hp 3207/3207, qi 62457530875/70268155399, on floor false, velocity (0.1, -0.0, -0.1)
- terrain height here 74.38, swimming false, riding true
- camera at (603.8, 100.5, -447.2) looking (0.5, -0.4, -0.8)
- character "Mia" (save c_mia_1798337685)
- qi lvl 50 (Spirit Severing VI), cult 6.1B/24.3B, essence 0; body lvl 23 (Sinew Binding VI), -377/296; fatigue 0
- path `demonic`/`abyssal`, rep -903, core 0, blood 7, method still tier 0, dark `` 0
- stones 18.2K, merit 0, kills 37
- mission `` 0, met elder true, won false, play time 11673s
- storm 0.00
- foes alive: 300; nearest:
  - rogue lv15 at (300.3, 24.8, -393.5), 324.7 m, hp 321/321, awake false, state `idle`
  - bandit lv13 at (294.7, 27.9, -385.7), 331.1 m, hp 185/185, awake false, state `idle`
  - bandit lv13 at (290.5, 24.9, -385.7), 335.7 m, hp 185/185, awake false, state `idle`
  - bandit lv16 at (283.4, 23.3, -388.3), 342.3 m, hp 331/331, awake false, state `idle`
  - banditking lv18 at (280.9, 21.9, -378.5), 347.0 m, hp 7444/7444, awake false, state `idle`
  - fang lv23 at (727.7, 18.5, -110.0), 375.5 m, hp 2324/2324, awake false, state `idle`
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

```
