# Bug 20261226-220345

- **Category:** Visual
- **Reported:** 2026-12-26 22:03:45
- **Status:** fixed

## What happened
cultivation circle spins really fast at max realm

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-620.2, 20.1, -172.4), yaw -11.92, state `sit`, hp -9223372036854775808/-9223372036854775808, qi -9223372036854775808/-9223372036854775808, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 19.69, swimming false, riding false
- camera at (-618.0, 33.0, -161.7) looking (-0.1, -0.7, -0.7)
- character "Ye Ming" (save c_ye_ming_1798158451)
- qi lvl 9107 (Burning Origin Lord Peak), cult 0/4.10e303, essence 517; body lvl 9107 (Eternal Immortal Body IX), 0/1.84e153; fatigue 0
- path `demonic`/`abyssal`, rep 100K, core 0, blood 111, method still tier 1, dark `` 0
- stones 352M, merit 13, kills 234
- mission `` 0, met elder true, won true, play time 25004s
- storm 0.00
- foes alive: 172; nearest:
  - tiger lv9107 at (-575.8, 19.7, -132.9), 59.4 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
  - demon lv9100 at (-565.5, 19.7, -139.9), 63.7 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
  - demon lv9100 at (-556.2, 19.7, -174.8), 64.1 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
  - icewraith lv9107 at (-571.6, 19.7, -130.2), 64.4 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
  - demon lv9102 at (-568.9, 19.7, -123.6), 70.8 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
  - demon lv9104 at (-556.5, 19.1, -140.7), 71.2 m, hp -9223372036854775808/-9223372036854775808, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 249 ms
terrain generated in 1930 ms
terrain meshes in 525 ms
Stone Forest: 1101 spires
outlands in 3933 ms
trees: 982 in 628 ms
flora done in 1953 ms
far lights: 734
world ready in 14376 ms
bug report saved: ~/Projects/nine-cloud-peak/bugs/20261226-215757

```
