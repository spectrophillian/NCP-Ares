# Azure Cloud Sect

![Aerial view of the settlement](overview.png)

The redesigned settlement is the default in the full game (`godot --path .`). To play the original layout, launch with `godot --path . -- sect_classic`. Both use the same saves. The option changes world construction for that process only.

For a camera tour without gameplay or saves, open `res://scenes/previews/azure_sect.tscn` and press **F6**. The scene builds the valley at runtime. Allow a few seconds for the terrain, buildings and foliage to load. NPCs and HUD are part of the full game.

| Key | View |
| --- | --- |
| 1 | Southern approach from the air |
| 2 | Overhead plan |
| 3 | Great stair and gate |
| 4 | Censer and processional way |
| 5 | Main hall |
| 6 | Western pagoda |
| 7 | Pond bridge |
| 8 | Training yard |
| 9 | Eastern aerial view |

Drag with the left mouse button or use arrow keys to orbit. Scroll to zoom. WASD moves the camera, Q and E move down and up, and Shift speeds up movement. R switches between clear weather and heavy rain.

## Layout

The outer wall is 198 × 148 m around the original plateau centre. World builds the stairway, perimeter, watchtowers, pond, training and cultivation zones. The alternative builder in `scripts/world/azure_sect.gd` uses the [courtyard kit](../courtyard/README.md) for the upper gate, main hall, scripture hall and smaller furnishings. It adds seven covered walks, gardens, meditation platforms, sparring courts and the arched bridge. Buildings remain exterior landmarks.

The outer dormitories move four metres inward and the two rear halls move two metres south to clear the wall. The gate disciple stands 0.85 m farther east to clear the curb. The main and scripture halls retain their original platform heights. Their imported roofs and the gate roof have tile collision for sword travel.

![Top view](plan.png)
![Processional way](approach.png)
![Main hall in a downpour](rain.png)

## Verification

Run the following from the project directory after import.

```sh
godot --headless --path . --fixed-fps 60 -s tools/azure_sect_test.gd
godot --headless --path . -s tools/courtyard_test.gd
```

The settlement test builds the world using the command-line option, checks ten spawn positions, checks roof hits, and walks the player capsule along five routes. The screenshots use software OpenGL. Forward+ lighting and GPU performance still need on-device review.
