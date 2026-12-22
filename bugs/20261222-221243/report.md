# Bug 20261222-221243

- **Category:** Visual
- **Reported:** 2026-12-22 22:12:43
- **Status:** open

## What happened
enemy names still chinese, make it clearer what qi rank and body enemies are

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-206.7, 14.0, 94.8), yaw -0.19, state `move`, hp 31413565152413/31413565152413, qi 1320/1344, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 14.00, swimming false, riding false
- camera at (-208.4, 17.3, 88.8) looking (0.3, -0.3, 0.9)
- qi lvl 107 (Golden Immortal Peak), cult 0/1.0Sx, essence 0; body lvl 107 (Undying Body IX), 0/1.4Qi; fatigue 0
- path `demonic`/`abyssal`, rep -4.3K, core 0, blood 65, method still tier 4, dark `` 0
- stones 1.0Qa, merit 99999, kills 27
- mission `` 0, met elder true, won false, play time 697s
- storm 0.00
- foes alive: 28; nearest:
  - tiger lv107 at (-198.0, 14.0, 111.4), 18.7 m, hp 2621731053347/2621731053347, awake false, state `idle`
  - bandit lv104 at (-97.4, 12.3, 88.6), 109.5 m, hp 179729152396/179729152396, awake false, state `idle`
  - bandit lv104 at (-86.4, 13.0, 86.0), 120.6 m, hp 179729152396/179729152396, awake false, state `idle`
  - demon lv107 at (-213.7, 22.1, 268.3), 173.8 m, hp 403343238976/403343238976, awake false, state `idle`
  - ember lv107 at (-231.6, 30.9, 267.4), 175.2 m, hp 9075222876972/9075222876972, awake false, state `idle`
  - demon lv107 at (-240.7, 29.3, 277.1), 186.1 m, hp 403343238976/403343238976, awake false, state `idle`
- fps 165, gpu 4.2 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 255 ms
terrain meshes in 163 ms
trees: 521 in 2589 ms
flora done in 3821 ms
world ready in 8030 ms

```
