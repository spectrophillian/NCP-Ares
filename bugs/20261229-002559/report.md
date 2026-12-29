# Bug 20261229-002559

- **Category:** Visual
- **Reported:** 2026-12-29 00:26:00
- **Status:** fixed

## What happened
the waterfall looks very unnatural and the textures at the top are glitchy

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (133.6, 96.0, -150.9), yaw -4.51, state `move`, hp 3084/3084, qi 24668136812/24668136812, on floor true, velocity (0.0, 0.0, -0.0)
- terrain height here 8.86, swimming false, riding false
- camera at (137.4, 102.0, -153.8) looking (-0.6, -0.7, 0.4)
- character "Mia" (save c_mia_1798337685)
- qi lvl 46 (Spirit Severing II), cult 6.9B/6.7B, essence 0; body lvl 23 (Sinew Binding VI), -459/296; fatigue 0
- path `demonic`/`abyssal`, rep -923, core 0, blood 5, method still tier 0, dark `` 0
- stones 11.6K, merit 0, kills 30
- mission `` 0, met elder true, won false, play time 9673s
- storm 0.00
- foes alive: 189; nearest:
  - fox lv4 at (206.9, 10.0, -81.8), 132.4 m, hp 25/25, awake false, state `idle`
  - fox lv7 at (186.7, 9.8, -53.8), 140.3 m, hp 44/44, awake false, state `idle`
  - bandit lv74 at (201.2, 206.0, -84.5), 145.2 m, hp 23484899/23484899, awake false, state `idle`
  - bandit lv75 at (208.9, 206.0, -84.0), 149.1 m, hp 28472275/28472275, awake false, state `idle`
  - bandit lv80 at (209.7, 206.0, -81.6), 150.7 m, hp 74574368/74574368, awake false, state `idle`
  - fox lv4 at (199.3, 8.7, -45.1), 152.1 m, hp 25/25, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 243 ms
terrain generated in 1849 ms
terrain meshes in 511 ms
Stone Forest: 1101 spires
outlands in 3919 ms
trees: 982 in 734 ms
flora done in 2136 ms
far lights: 734
world ready in 14613 ms

```
