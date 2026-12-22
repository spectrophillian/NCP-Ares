# Bug 20261222-222924

- **Category:** Other
- **Reported:** 2026-12-22 22:29:24
- **Status:** open

## What happened
make a debug menu that lets me freely control realm, game states, stats

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (23.4, 82.9, -4.3), yaw 9.64, state `move`, hp 31413565152413/31413565152413, qi 1249/1344, on floor false, velocity (-1.0, 0.0, -4.4)
- terrain height here -2.00, swimming false, riding true
- camera at (25.1, 89.4, 3.4) looking (-0.2, -0.6, -0.8)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 53, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 30
- mission `` 0, met elder true, won true, play time 881s
- storm 0.00
- foes alive: 31; nearest:
  - guard lv107 at (20.7, 1.6, 28.6), 87.7 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (23.2, 3.6, 34.5), 88.3 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (12.6, 3.6, 35.7), 89.4 m, hp 524346210669/524346210669, awake false, state `idle`
  - rogue lv106 at (98.7, 6.1, 44.5), 118.1 m, hp 325224350085/325224350085, awake false, state `idle`
  - bandit lv105 at (102.8, 6.7, 45.1), 120.7 m, hp 222900094801/222900094801, awake false, state `idle`
  - rogue lv107 at (-79.9, 13.7, 98.3), 161.1 m, hp 403343238976/403343238976, awake false, state `idle`
- fps 104, gpu 10.4 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 260 ms
terrain meshes in 166 ms
trees: 521 in 2601 ms
flora done in 3840 ms
world ready in 8198 ms
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-222809
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-222829

```
