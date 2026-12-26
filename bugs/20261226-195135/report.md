# Bug 20261226-195135

- **Category:** Visual
- **Reported:** 2026-12-26 19:51:35
- **Status:** fixed

## What happened
the stone forest needs to fill the entire width of the valley. the only way past is through

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (449.0, 121.8, 526.8), yaw -4.13, state `move`, hp 1957218/1957218, qi 85541779/176122063, on floor false, velocity (4.3, 0.0, -2.8)
- terrain height here 16.14, swimming false, riding true
- camera at (456.5, 134.2, 521.9) looking (-0.6, -0.7, 0.4)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 35 (Golden Core IX), cult 107M/284M, essence 562K; body lvl 57 (Bronze Body IV), -799K/242K; fatigue 0
- path `demonic`/`abyssal`, rep -5.5K, core 0, blood 81, method still tier 0, dark `` 0
- stones 30.2K, merit 13, kills 178
- mission `` 0, met elder true, won false, play time 23952s
- storm 0.00
- foes alive: 181; nearest:
  - tiger lv73 at (291.3, 22.2, 513.3), 187.0 m, hp 148132261/148132261, awake false, state `idle`
  - riverblade lv66 at (285.5, 22.1, 512.4), 192.1 m, hp 6807690/6807690, awake false, state `idle`
  - riverblade lv70 at (283.3, 21.6, 501.9), 195.2 m, hp 14707325/14707325, awake false, state `idle`
  - riverblade lv65 at (282.1, 21.2, 500.8), 196.6 m, hp 5615213/5615213, awake false, state `idle`
  - blood lv71 at (284.0, 19.7, 492.6), 197.1 m, hp 17055404/17055404, awake false, state `idle`
  - rogue lv68 at (279.2, 19.5, 499.3), 200.2 m, hp 8700994/8700994, awake false, state `idle`
- fps 165, gpu 2.0 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261226-195041

```
