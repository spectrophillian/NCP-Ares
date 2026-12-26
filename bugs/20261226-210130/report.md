# Bug 20261226-210130

- **Category:** Visual
- **Reported:** 2026-12-26 21:01:30
- **Status:** fixed

## What happened
ridge of the long wall needs to have an actually long wall, complete redesign in the established style, please. also add a garrison with guards here

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-610.1, 38.2, -159.8), yaw -8.48, state `move`, hp 1957218/1957218, qi 97969280/176766544, on floor false, velocity (-0.0, -0.0, -0.0)
- terrain height here 19.69, swimming false, riding true
- camera at (-598.9, 48.1, -156.1) looking (-0.8, -0.6, -0.3)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24422s
- storm 0.00
- foes alive: 165; nearest:
  - riverpatriarch lv28 at (-735.7, 19.5, 54.5), 249.1 m, hp 78570/78570, awake false, state `idle`
  - rogue lv15 at (-386.7, 20.8, -273.0), 251.1 m, hp 321/321, awake false, state `idle`
  - riverblade lv25 at (-706.1, 19.5, 72.9), 252.4 m, hp 2535/2535, awake false, state `idle`
  - rogue lv16 at (-391.3, 17.4, -289.2), 255.1 m, hp 389/389, awake false, state `idle`
  - bandit lv13 at (-385.6, 18.5, -286.9), 258.7 m, hp 185/185, awake false, state `idle`
  - riverblade lv23 at (-746.7, 19.5, 59.8), 259.3 m, hp 1724/1724, awake false, state `idle`
- fps 165, gpu 1.7 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205832
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-205916
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-210043

```
