# Bug 20261227-232924

- **Category:** Visual
- **Reported:** 2026-12-27 23:29:24
- **Status:** fixed

## What happened
the alchemy cauldron needs to be redone

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-31.6, 38.2, -157.1), yaw 4.15, state `move`, hp 44/44, qi 3134/3134, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-28.9, 40.5, -157.5) looking (-0.9, -0.3, 0.1)
- character "Mia" (save c_mia_1798337685)
- qi lvl 8 (Mortal IX), cult 2.6K/2.4K, essence 0; body lvl 0 (Skin Tempering I), 0/5.3; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 0, merit 0, kills 0
- mission `` 0, met elder false, won false, play time 1627s
- storm 0.00
- interact target: Alchemist Lu
- foes alive: 156; nearest:
  - fox lv6 at (127.3, 8.9, -46.5), 195.8 m, hp 36/36, awake false, state `idle`
  - guard lv6 at (9.9, 3.9, 39.0), 203.4 m, hp 73/73, awake false, state `idle`
  - guard lv8 at (20.7, 4.2, 36.6), 203.5 m, hp 108/108, awake false, state `idle`
  - guard lv8 at (21.4, 4.3, 37.2), 204.2 m, hp 108/108, awake false, state `idle`
  - guard lv8 at (17.7, 5.4, 45.5), 211.1 m, hp 108/108, awake false, state `idle`
  - bandit lv4 at (65.5, 1.6, 27.9), 212.1 m, hp 32/32, awake false, state `idle`
- fps 144, gpu 1.9 ms, window (3440, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 243 ms
terrain generated in 1934 ms
terrain meshes in 515 ms
Stone Forest: 1101 spires
outlands in 3773 ms
trees: 982 in 606 ms
flora done in 1925 ms
far lights: 734
world ready in 13622 ms

```
