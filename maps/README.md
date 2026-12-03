# the maps

these are the maps you draw in TrenchBroom, and the ones the converter reads.

| file | what it is |
| --- | --- |
| `P1_02.map` | the base map: a forty by twenty-four metre room with a floor and four walls, drawn in TrenchBroom. it is the same map as `initial_valve.map` in the game folder, so a new map starts from the same room |

the map is not a drawing of a section. it **is** the section: the converter
turned it into `data/sections/cP1/sP1_02.tscn`, and the first-person view
loads that section when the game starts. change the map, convert it again
with `--overwrite`, and the game shows the new room.

a map is a text file, so it can be read in a diff, and it is the **base** of
a section: the floor, the walls, the platforms, the slopes and the points. the
textures are not in here. they are made in Godot.

`tools/trenchbroom/README.md` has the names the converter reads, the units,
and the commands. `docs/AUTHORING.md` has the four steps.

to make a starter map for another section:

```bash
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --template P1.03 --out maps/P1_03.map
```

a map that is already there is never written over.
