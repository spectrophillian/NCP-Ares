# Nine Cloud Peak 九霄峰

A cultivation action game with the look of an early-2000s console game. You start as a young disciple of the Azure Cloud Sect. Gather qi, temper your body, choose a path, learn to fly on your sword, and one day face the Crimson Elder on the Summit of Severed Clouds.

Made entirely with AI, in Godot 4.8.

| | |
|---|---|
| ![The Azure Cloud Sect](docs/images/sect.jpg) | ![The tea house](docs/images/tea-house.jpg) |
| ![The Abyssal Lotus Pavilion](docs/images/abyssal-lotus.jpg) | ![The Hall of Radiant Virtue](docs/images/radiant-virtue.jpg) |

## Download

Everything is on the [releases page](https://github.com/spectrophillian/NCP-Ares/releases).

| | File | How to start |
|---|---|---|
| **Windows** | `NineCloudPeak-windows.zip` | Unzip the whole folder and open `NineCloudPeak.exe`. If Windows warns you, choose *More info*, then *Run anyway*: the game isn't signed. |
| **Mac** | `NineCloudPeak-mac.zip` | Unzip it and move the app to *Applications*. The game isn't signed by Apple, so macOS stops it the first time: open *System Settings → Privacy & Security* and choose *Open Anyway*. |
| **Android** | the newest `APK-BUILD` release | Open the `.apk` on your phone and allow installing unknown apps. A newer build installs over the old one and keeps your saves. |

**You need:** on a PC, a graphics card with Vulkan or DirectX 12 (most from the last 8 years). On a Mac, macOS 11 or newer with Metal. On Android, a 64-bit phone with Vulkan; the layout is made for the Galaxy S24 Ultra.

What changed lately is in the [patch notes](PATCH_NOTES.md).

## Your first half hour

1. **Speak with Elder Wen** in the main hall. His missions pay spirit stones and sect merit.
2. **Meditate** in the spirit array to raise your Max Qi. When the bar is full, **break through**.
3. **Train your body** in the yard by the gate. Fighting trains it too.
4. **Gather glowing herbs** and brew pills at Alchemist Lu's cauldron.
5. Lost? The **guidebook** (H, or *More* on a phone) explains every system.

The game saves by itself every 20 seconds and when you quit.

## Controls

### Keyboard and gamepad

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Sticks |
| Attack | Left mouse | X |
| Guard (just before a hit: parry) | Right mouse | LB or LT |
| Dodge (tap) / sprint (hold) | Shift | B |
| Jump (three times, from Foundation on: step onto your flying sword) | Space | A |
| Flying: rise / sink | Space / Ctrl | A / RB |
| Walk slowly | Left Alt | Tilt the stick lightly |
| Speak, open, gather | F | Y |
| Lock on to a foe | F or middle mouse | Right stick |
| Qi Palm / Mountain Fall / Flying Swords | Q / E / R | D-pad left / up / right |
| Meditate / train / break through | C / T / B (Shift+B: body) | Back / left stick / D-pad down |
| Pill slots | 1 to 5 | |
| Techniques, once learnt | Z / X / V / G | |
| Qi Sense on or off, once learnt | K | |
| Sheathe or draw your blade | Y | |
| Inventory / record / map / quests | I / Tab / M / L | |
| Guidebook / pause | H / Esc | Start: pause |
| Movement pace down / up | - / = | |
| Dance / flip | N / J | |

### Touch

- **Left thumb:** move. Push further to run, all the way to sprint.
- **Right side:** drag to look, pinch to zoom, and use the round buttons to fight.
- **Bottom:** sit, train, break through and your pills.
- **Top right:** quests, bag, map, menu, and *More* for everything else. The back gesture closes a menu.

## How it works

### Growing stronger
- **Two ladders:** Qi gives strike and arts, Body gives health. Each has 300 realms of nine stages: from Mortal to True Ascendance, and from Skin Tempering to True Divine Body.
- **Breakthroughs** need a set Max Qi or Max Health, and never fail once you have it. Pills that raise those count.
- **Skipping stages:** a great surplus skips up to three stages at once, but never a realm.
- **Tribulation:** the last qi stage of a realm calls down lightning. Keep moving, and don't fly away from it.
- **Where you practise matters.** Better grounds multiply your gains but ask for a higher realm. The map marks them 气 (qi) and 练 (body).

Grounds come in 45 steps for each ladder. In the first eight steps the open grounds follow each other within a step, so no two are alike:

| Step | Qi grounds | Body grounds |
|---|---|---|
| 1 | Sect Spirit Array ×2 (from the start), tea house ×3 (stage V) | Sect Training Yard ×1.5 (from the start) |
| 2 | Pine Glade ×4 (2nd realm), Listening Well ×5.5 (IV), Willow Ford ×7.5 (VII) | Cold Torrent Ford ×2 (2nd realm), Pine Crossing ×2.5 (V) |
| 3 | Sunken Ley Font ×10 (3rd), Fangroot ×16 (V) | Ember Spring ×3 (3rd), Black Ridge pit ×3.5 (4th) |
| 4 | Misty Hollow ×25 (4th), Summit ×40 (5th) | Red Lantern Market ×4.5 (5th), Ashen Hamlet ×5.5 (6th) |
| 5 | Floating isle ×60 (6th), Blood River Basin ×80 (VII), Dragon-Spine Terraces ×110 (7th, IV) | Floating isle ×7 (7th), Long Wall ×8 (VII), Scorched Ridge ×9 (8th, IV) |
| 6 | Stone Forest ×150 (8th), Moonlit Pagoda Lake ×250 (9th) | Stone Forest ×10 (9th), Hanging Cloud Monastery ×11 (VII), Iron Fang beast pit ×13 (10th, IV) |
| 7 | Floating isle ×400 (10th), Cloud Sea Terrace ×650 (11th) | Floating isle ×15 (11th), Frost Pass ×17 (12th) |
| 8 | Dragon-Spine Terraces ×1,000 (12th), Palm of the Carved Sage ×1,600 (13th) | Dragon-Spine Terraces ×20 (13th), Plum Blossom Poles ×25 (14th) |

Each path has grounds of its own for steps 2 to 8, each as strong as its step begins. From the 5th step on, floating isles and the great landmarks hold grounds too, and after the 8th only they do, up to the last realm.

### Paths
Open from Qi Condensation, the second realm. Each has its own hall and clothes, a land of its own behind that hall with seven stops to cultivate at and three hunting grounds, and forks again at Foundation.

- **Righteous:** patient, unbroken cultivation and a good name make you grow faster.
- **Beast:** eats raw herbs and refines beast cores.
- **Demonic:** more health and damage, blood stones, and an evil reputation.

### Fighting
- **Two blades:** the jian, six fast cuts and thrusts that flow like a sword dance, and the dao, five slow and heavy ones. Keep attacking (or hold the button) and the form runs round and round. 
- **Bare hands:** sheathe your blade and fight with a Shaolin form of eight moves: punches from deep stances, a high kick, an elbow, a ground sweep and a double palm strike.
- **Every hunting ground has fixed foe levels**, shown on the map. Red names are above you.
- **Bosses** guard the hunting grounds. The Crimson Elder is far beyond all of them.
- **Technique manuals** drop from particular foes or lie in chests.

### Herbs, pills and gear
- **Pills:** each has a recipe of four herbs. Older herbs make a better grade; rarer herbs and alchemy mastery make the pill stronger.
- **Gear:** sword, robe, pendant, ring and weights, in six tiers. Better finds are equipped by themselves.
- **Helpers:** Herb-mistress Yun's tasks earn you up to three assistants. Tell each of them which herb to gather; they get faster as your own gathering mastery grows, and their work teaches you a little too.

### The world
- **The valley:** the sect, the tea house, the Sunken Shrine, the Frost Pass and the summit.
- **The outer lands:** six settlements, each built after the ground beside it (Red Lantern Market is the biggest, with shops, an inn and a gambling table; Willow Ford lies on islands in a lake), five other sects and six great landmarks. The Long Wall can be walked from one mountain range to the other, and its garrison takes up arms against demonic cultivators. One road network reaches them all: a ring road, and a road through each of the four passes.
- **The lands behind the sects:** the Vale of Clear Light (Righteous, south), the Drowned Garden (Demonic, north), the Roaring Wilds (Beast, east), and the hunting lands of the two rival sects, the Crimson Headwaters (west) and the Iron Marches (east). Each has a gate, a settlement in the style of its sect, and people on its roads. In the rival lands the guards attack; the villagers do not.
- **Waystones** take you between places you have already touched.
- Day, night and weather change as you play.

## Settings that help

- **Text too small?** Options, *UI scale* and *Bold text*.
- **Too slow or too hot?** Options, *Graphics*: lower the shadows, the view distance or the frame limit.
- **Want a cleaner picture?** Turn off the *Retro PS2 filter* and raise the render resolution.

## Found a bug?

Press **F8**, or choose *Report a bug* in the pause menu, and type what happened. The game saves your note with a screenshot:

- **Windows:** `%APPDATA%\Godot\app_userdata\Nine Cloud Peak\bugs`
- **Android:** `Documents/NineCloudPeak`

Send that folder along. **F9** opens a debug menu for testers.

## Credits

Everyone whose work is used here is in [CREDITS.md](CREDITS.md). Motion capture: Open Motion Project by ACCAD / The Ohio State University (CC BY 3.0, adapted). Other motion data was obtained from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217.

Working on the game itself? See the [developer notes](docs/DEVELOPMENT.md).
