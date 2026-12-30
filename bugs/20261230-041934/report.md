# Bug 20261230-041934

- **Category:** Visual
- **Reported:** 2026-12-30 04:19:34
- **Status:** fixed

## What happened
the qi and body circles pulsate slowly while spinning, remove the pulsating effect

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-320.6, 18.8, 671.6), yaw -3.87, state `sit`, hp 3267/3267, qi 3259506916543541/3259938538664261, on floor true, velocity (0.0, 0.0, 0.0)
- terrain height here 18.45, swimming false, riding false
- camera at (-315.0, 24.8, 669.9) looking (-0.7, -0.6, 0.2)
- character "Mia" (save c_mia_1798337685)
- qi lvl 74 (Great Ascension III), cult 317T/1.1Qa, essence 0; body lvl 23 (Sinew Binding VI), -337/296; fatigue 0
- path `demonic`/`abyssal`, rep -860, core 0, blood 18, method still tier 0, dark `` 0
- stones 27.6K, merit 0, kills 58
- mission `` 0, met elder true, won false, play time 16292s
- storm 0.00
- foes alive: 358; nearest:
  - enforcer lv12 at (-29.5, 22.6, 738.2), 298.7 m, hp 261/261, awake false, state `idle`
  - enforcer lv15 at (5.1, 22.6, 691.7), 326.3 m, hp 465/465, awake false, state `idle`
  - enforcer lv16 at (9.3, 22.6, 684.5), 330.1 m, hp 564/564, awake false, state `idle`
  - enforcer lv15 at (14.1, 22.6, 696.8), 335.7 m, hp 465/465, awake false, state `idle`
  - rogue lv11 at (-351.9, 23.8, 336.0), 337.1 m, hp 148/148, awake false, state `idle`
  - rogue lv16 at (-372.9, 22.7, 330.8), 344.8 m, hp 389/389, awake false, state `idle`
- fps 165, gpu 1.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 243 ms
terrain generated in 2588 ms
terrain meshes in 221 ms
Stone Forest: 1097 spires
outlands in 4541 ms
trees: 982 in 733 ms
trees behind the sects: 450
flora done in 2440 ms
far lights: 1151
world ready in 17639 ms

```
