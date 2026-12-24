# Mountain sect courtyard

![Hall, incense burners and meditation platform in the Godot preview](hall.png)

Open `res://scenes/previews/courtyard.tscn` in Godot 4.8 and press **F6**. Keys **1–5** select the gate, hall, censer, sword rack and aerial views. Press **R** to switch between clear skies and the game’s heavy rain preset. Orbit with the arrow keys and zoom with the wheel. The included screenshots use software OpenGL at the default 448-line setting. Forward+ adds enhanced lighting.

![The same hall in heavy rain](rain.png)

## Placement

Instance `res://scenes/prefabs/courtyard/courtyard.tscn` on level ground with its origin at the walking surface. The 24 × 24 m enclosure is centred on the origin. The entrance faces +Z, with a paved approach reaching Z = 20 m. Allow clearance for trees and roof overhangs. The preview supplies a camera, sun, weather, mountain backdrop and flat terrain shader inputs. Lanterns carry their own short-range lights.

Each piece has its own scene in the same prefab folder. Distances are in metres.

| Scene | Placement |
| --- | --- |
| gate | Columns centred at X = ±2.35. Leave room for the wide swept roof. |
| wall, pier | Repeat walls every 4 m. Place piers on seams and corners. |
| paving | 4 × 4 m slab. Set Y = −0.22 for a walking surface at zero. Use the garden soil flag for the flanks of the path. |
| terrace, steps | Place the steps 4.6 m toward +Z from the terrace centre. Both share the same ground height. |
| hall | Set Y = 0.9 on the terrace. The doors are closed and the interior is solid. |
| lantern | Origin at the hanging point. Red paper with a warm light. No collision. |
| path_light | Freestanding stone lantern, 2.14 m tall. |
| standard, censer, sword_rack, pine, meditation | Ground-centred origins. The meditation platform has a 1.6 m radius. |

The pine module is a wind-broken snag. The garden also spawns four living trees with the game’s Flora system. These use the existing baked tree meshes and are separate from the Blender file.

The censer emits wisps of smoke. The censer and rack include their contents. Collision uses simple ground-level shapes and a ramp for the steps. There is no roof collision, navigation bake or gameplay interaction. The preview is independent of the playable map.

## Editing the source

Open [courtyard.blend](courtyard.blend) in Blender 5.3. Each module is a mesh object with disconnected shells. In Edit Mode hover a shell and press **L** to select it. Keep object names, origins and material names intact. Apply rotation and scale before exporting. The exporter centres each object temporarily. The layout in the Blender file is for editing.

Save your edits and run these commands from the project root. Export-only updates existing GLBs from matching objects without saving over the Blender source.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/blender/courtyard.py -- --export-only
godot --headless --path . --import
godot --headless --path . -s tools/courtyard_test.gd
```

**Regeneration overwrites the Blender source and all 14 GLBs.** Only for rebuilding from the Python definitions, run the Blender command without `-- --export-only`. Back up hand edits first.

Godot displays the exported palette in the editor. At runtime `scripts/world/courtyard_piece.gd` maps slots to shared project materials. World projection supplies textures without UVs. If a silhouette changes, update the corresponding prefab collision and check the preview. The smoke test checks the 14 kit meshes, four living trees, material assignments, the gate opening, a post, paving, the stair ramp, terrace and meditation platform.

![Entrance seen from the approach](gate.png)
