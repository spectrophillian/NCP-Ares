# Bug 20261222-221440

- **Category:** Visual
- **Reported:** 2026-12-22 22:14:40
- **Status:** open

## What happened
the new trees in the sect clash heavily with the rest of the trees, we need to keep the low res but semi realistic theme up

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-47.9, 45.0, -119.4), yaw 8.51, state `move`, hp 31413565152413/31413565152413, qi 1212/1344, on floor false, velocity (0.2, 0.0, -0.1)
- terrain height here 38.00, swimming false, riding true
- camera at (-55.2, 47.7, -114.2) looking (0.8, -0.1, -0.6)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 65, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 27
- mission `` 0, met elder true, won false, play time 752s
- storm 0.00
- foes alive: 31; nearest:
  - guard lv107 at (12.4, 1.8, 26.9), 164.1 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (14.0, 1.9, 27.8), 165.4 m, hp 524346210669/524346210669, awake false, state `idle`
  - guard lv107 at (27.9, 0.0, 25.3), 169.4 m, hp 524346210669/524346210669, awake false, state `idle`
  - rogue lv106 at (63.5, 0.1, 25.1), 187.9 m, hp 325224350085/325224350085, awake false, state `idle`
  - bandit lv104 at (-88.8, 13.1, 90.1), 215.9 m, hp 179729152396/179729152396, awake false, state `idle`
  - rogue lv105 at (89.2, 5.8, 47.3), 219.3 m, hp 262235405649/262235405649, awake false, state `idle`
- fps 96, gpu 9.9 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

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
bug report saved: /home/spectro/Projects/nine-cloud-peak/bugs/20261222-221331

```
