# Bug 20261226-205832

- **Category:** Visual
- **Reported:** 2026-12-26 20:58:33
- **Status:** fixed

## What happened
random tree in the stone forest does not match the regular visual style

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (346.7, 38.2, 511.3), yaw -4.11, state `move`, hp 1957218/1957218, qi 129754783/176766544, on floor false, velocity (0.0, -0.0, -0.0)
- terrain height here 21.54, swimming false, riding true
- camera at (345.0, 48.3, 522.9) looking (0.1, -0.6, -0.8)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24343s
- storm 0.00
- foes alive: 165; nearest:
  - rogue lv68 at (294.8, 21.3, 504.9), 54.9 m, hp 8700994/8700994, awake false, state `idle`
  - rogue lv71 at (289.5, 21.8, 515.1), 59.6 m, hp 15504913/15504913, awake false, state `idle`
  - blood lv67 at (291.3, 21.0, 492.4), 61.0 m, hp 7894563/7894563, awake false, state `idle`
  - rogue lv70 at (282.5, 20.8, 498.2), 67.8 m, hp 12788978/12788978, awake false, state `idle`
  - blood lv63 at (279.3, 20.0, 517.5), 70.0 m, hp 3654215/3654215, awake false, state `idle`
  - rogue lv67 at (271.9, 19.3, 511.4), 77.1 m, hp 7176875/7176875, awake false, state `idle`
- fps 165, gpu 2.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 245 ms
terrain generated in 1698 ms
terrain meshes in 511 ms
Stone Forest: 1082 spires
outlands in 2525 ms
trees: 982 in 612 ms
flora done in 1890 ms
far lights: 583
world ready in 12566 ms
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205711

```
