# Bug 20261226-210350

- **Category:** Visual
- **Reported:** 2026-12-26 21:03:51
- **Status:** fixed

## What happened
expand village by the red lantern training site, use the same red lantern aesthetic for the village

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (346.4, 30.1, -566.3), yaw -10.66, state `move`, hp 1957218/1957218, qi 66103222/176766544, on floor false, velocity (0.0, -0.0, -0.0)
- terrain height here 16.61, swimming false, riding true
- camera at (337.9, 41.2, -573.1) looking (0.6, -0.7, 0.5)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 0; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 24501s
- storm 0.00
- foes alive: 165; nearest:
  - bandit lv20 at (201.9, 19.9, -599.8), 148.7 m, hp 715/715, awake false, state `idle`
  - bandit lv22 at (188.1, 20.1, -608.9), 164.2 m, hp 1051/1051, awake false, state `idle`
  - bandit lv15 at (192.8, 21.4, -626.7), 165.3 m, hp 273/273, awake false, state `idle`
  - rogue lv10 at (295.1, 24.4, -399.3), 174.8 m, hp 122/122, awake false, state `idle`
  - bandit lv16 at (174.9, 16.5, -602.4), 175.8 m, hp 331/331, awake false, state `idle`
  - banditking lv24 at (171.7, 15.3, -592.6), 177.2 m, hp 23639/23639, awake false, state `idle`
- fps 165, gpu 1.8 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-210130
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-210303

```
