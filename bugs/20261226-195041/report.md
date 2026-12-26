# Bug 20261226-195041

- **Category:** Visual
- **Reported:** 2026-12-26 19:50:41
- **Status:** fixed

## What happened
there is 2 body zones at the stone forest, move the cherry blossom one to a more appropriate location. do not simply remove it

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (305.3, 28.2, 582.3), yaw -7.04, state `move`, hp 1957218/1957218, qi 89139884/176122063, on floor false, velocity (-0.0, -0.0, 0.0)
- terrain height here 17.70, swimming false, riding true
- camera at (311.9, 39.7, 590.5) looking (-0.5, -0.7, -0.6)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 23943s
- storm 0.00
- foes alive: 181; nearest:
  - riverblade lv66 at (290.0, 22.3, 513.1), 71.1 m, hp 6807690/6807690, awake false, state `idle`
  - tiger lv73 at (294.0, 22.2, 511.6), 71.8 m, hp 148132261/148132261, awake false, state `idle`
  - riverblade lv70 at (284.8, 21.8, 500.2), 84.8 m, hp 14707325/14707325, awake false, state `idle`
  - riverblade lv65 at (290.2, 21.2, 498.8), 85.1 m, hp 5615213/5615213, awake false, state `idle`
  - rogue lv68 at (279.1, 19.2, 498.1), 88.6 m, hp 8700994/8700994, awake false, state `idle`
  - riverblade lv65 at (277.9, 18.8, 498.3), 88.8 m, hp 5615213/5615213, awake false, state `idle`
- fps 165, gpu 2.1 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 246 ms
terrain generated in 1572 ms
terrain meshes in 510 ms
Stone Forest: 810 spires
outlands in 2477 ms
trees: 982 in 749 ms
flora done in 2481 ms
far lights: 575
world ready in 13883 ms
terrain generated in 1550 ms
terrain meshes in 523 ms
Stone Forest: 810 spires
outlands in 1958 ms
trees: 982 in 621 ms
flora done in 2275 ms
far lights: 575
world ready in 11333 ms
terrain generated in 1564 ms
terrain meshes in 519 ms
Stone Forest: 810 spires
outlands in 1925 ms
trees: 982 in 629 ms
flora done in 2290 ms
far lights: 575
world ready in 11316 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194229
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194430
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194554
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194809
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-194935

```
