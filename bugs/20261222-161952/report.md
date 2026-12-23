# Bug 20261222-161952

- **Category:** Gameplay
- **Reported:** 2026-12-22 16:19:52
- **Status:** open

## What happened
add new types of dash movement, character flying without sword, bonus movement speed based on body realm, higher = faster, add alchemy mastery gathering speed based on level, structure the technique page better, add header categories for the different categories

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (0.5, 38.5, -142.8), yaw -3.27, state `sit`, hp 590/590, qi 264/264, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 38.00, swimming false, riding false
- camera at (-4.3, 44.3, -146.4) looking (0.6, -0.6, 0.5)
- character "Xu Ying" (save c_xu_ying_1797980180)
- qi lvl 17 (Qi Condensation IX), cult 18.6K/18.6K, essence 0; body lvl 5 (Skin Tempering VI), 0/223; fatigue 0
- path ``/``, rep -180, core 0, blood 0, method still tier 0, dark `` 0
- stones 13, merit 0, kills 4
- mission `demons` 0, met elder true, won false, play time 4363s
- storm 1.00
- foes alive: 32; nearest:
  - guard lv15 at (24.1, 1.8, 29.4), 177.6 m, hp 1313/1313, awake false, state `idle`
  - guard lv14 at (18.5, 2.3, 30.3), 177.7 m, hp 1058/1058, awake false, state `idle`
  - fox lv9 at (144.0, 7.3, -34.5), 182.4 m, hp 180/180, awake false, state `idle`
  - guard lv14 at (20.5, 5.4, 47.9), 194.5 m, hp 1058/1058, awake false, state `idle`
  - bandit lv9 at (62.8, 5.6, 46.5), 201.9 m, hp 235/235, awake false, state `idle`
  - rogue lv10 at (81.5, 4.9, 39.4), 202.2 m, hp 344/344, awake false, state `idle`
- fps 178, gpu 4.6 ms, window (2560, 1440), AMD Radeon RX 9070 XT

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.367 - Forward+ - Using Device #0: AMD - AMD Radeon RX 9070 XT

synth baked in 330 ms
terrain meshes in 179 ms
trees: 521 in 2946 ms
flora done in 4446 ms
world ready in 15565 ms
ERROR: Condition "!is_inside_tree()" is true.
   at: _push_unhandled_input_internal (scene/main/viewport.cpp:3664)

```
