# Bug 20261222-221331

- **Category:** Other
- **Reported:** 2026-12-22 22:13:32
- **Status:** open

## What happened
make an inventory system instead of the purely text based menus. make it easy to use and give a small tutorial when first opening the inventory

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-140.0, 21.3, 98.4), yaw 1.87, state `move`, hp 31413565152413/31413565152413, qi 1317/1344, on floor false, velocity (6.4, 0.0, -2.0)
- terrain height here 11.94, swimming false, riding true
- camera at (-149.3, 22.6, 101.3) looking (1.0, 0.0, -0.3)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 65, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 27
- mission `` 0, met elder true, won false, play time 707s
- storm 0.00
- foes alive: 29; nearest:
  - tiger lv107 at (-178.6, 13.9, 102.7), 39.6 m, hp 2621731053347/2621731053347, awake true, state `chase`
  - bandit lv104 at (-91.8, 12.8, 97.8), 48.9 m, hp 179729152396/179729152396, awake false, state `idle`
  - bandit lv104 at (-84.7, 12.3, 81.4), 58.5 m, hp 179729152396/179729152396, awake false, state `idle`
  - bandit lv106 at (-198.8, 13.9, 107.6), 60.0 m, hp 276440697573/276440697573, awake false, state `idle`
  - guard lv107 at (17.5, 2.6, 30.9), 172.3 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (21.1, 4.0, 36.9), 173.2 m, hp 524346210669/524346210669, awake false, state `idle`
- fps 119, gpu 6.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 255 ms
terrain meshes in 163 ms
trees: 521 in 2589 ms
flora done in 3821 ms
world ready in 8030 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221243

```
