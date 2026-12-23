# Bug 20261223-110759

- **Category:** Visual
- **Reported:** 2026-12-23 11:07:59
- **Status:** open

## What happened
time and weather are overlapping with the spirit stones and renown box

## Game state
- mode `play`, screen `game`, paused: false (when F8 was pressed)
- player at (-124.2, 14.5, 58.0), yaw -0.89, state `move`, hp 357/357, qi 240/240, on floor true, velocity (-0.0, 0.0, 0.0)
- terrain height here 14.43, swimming false, riding false
- camera at (-119.0, 17.8, 53.8) looking (-0.8, -0.3, 0.6)
- character "Lin Lie" (save c_lin_lie_1798018321)
- qi lvl 5 (Mortal VI), cult 20/83, essence 0; body lvl 12 (Flesh Forging IV), 4.1/42; fatigue 0
- path ``/``, rep 0, core 0, blood 0, method still tier 0, dark `` 0
- stones 41, merit 0, kills 8
- mission `` 0, met elder false, won false, play time 2100s
- storm 0.00
- foes alive: 109; nearest:
  - bandit lv1 at (-76.7, 12.1, 74.9), 50.5 m, hp 18/18, awake false, state `idle`
  - bandit lv3 at (-74.2, 12.3, 94.3), 61.8 m, hp 27/27, awake false, state `idle`
  - bandit lv3 at (-182.8, 14.0, 118.3), 84.0 m, hp 27/27, awake false, state `idle`
  - bandit lv5 at (-197.8, 13.9, 105.1), 87.3 m, hp 39/39, awake false, state `idle`
  - bandit lv0 at (-204.4, 14.0, 96.4), 88.9 m, hp 15/15, awake false, state `idle`
  - bandit lv3 at (-205.9, 13.9, 107.0), 95.3 m, hp 27/27, awake false, state `idle`
- fps 165, gpu 3.0 ms, window (5120, 1440), NVIDIA GeForce RTX 4080 SUPER

## Log tail
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

synth baked in 248 ms
terrain generated in 1176 ms
terrain meshes in 517 ms
outlands in 35217 ms
trees: 982 in 2629 ms
flora done in 3998 ms
far lights: 241
world ready in 82978 ms
Q|1|Mortal|凡人|44|3.0K
Q|2|Qi Condensation|炼气|3.0K|145K
Q|3|Foundation Establishment|筑基|145K|7.2M
Q|4|Golden Core|金丹|7.2M|353M
Q|5|Nascent Soul|元婴|353M|17.5B
Q|6|Spirit Severing|化神|17.5B|860B
Q|7|Void Refinement|炼虚|860B|42.5T
Q|8|Body Integration|合体|42.5T|2.1Qa
Q|9|Great Ascension|大乘|2.1Qa|103Qa
Q|10|Tribulation Crossing|渡劫|103Qa|5.1Qi
Q|11|True Immortal|真仙|5.1Qi|251Qi
Q|12|Golden Immortal|金仙|251Qi|12.4Sx
Q|13|Starfall Sovereign|星尊|12.4Sx|20.9Sx
Q|14|Void Sovereign|虚尊|20.9Sx|35.4Sx
Q|15|Chaos Sovereign|混尊|35.4Sx|59.8Sx
Q|16|Primordial Sovereign|太尊|59.8Sx|100Sx
Q|17|Nine Heavens Sovereign|九尊|100Sx|170Sx
Q|18|Eternal Sovereign|永尊|170Sx|288Sx
B|1|Skin Tempering|45|342
B|2|Flesh Forging|342|1.9K
B|3|Sinew Binding|1.9K|10.9K
B|4|Bone Refining|10.9K|61.9K
B|5|Marrow Washing|61.9K|350K
B|6|Blood Renewal|350K|2.0M
B|7|Bronze Body|2.0M|11.2M
B|8|Iron Body|11.2M|63.4M
B|9|Jade Body|63.4M|358M
B|10|Diamond Body|358M|2.0B
B|11|Golden Body|2.0B|11.5B
B|12|Undying Body|11.5B|65.0B
B|13|Starsteel Body|65.0B|84.9B
B|14|Void-Iron Body|84.9B|110B
B|15|Dragonbone Body|110B|144B
B|16|Phoenix-Blood Body|144B|188B
B|17|Thunder-Forged Body|188B|245B
B|18|Mountain-Spine Body|245B|320B
N|1012|9108

```
