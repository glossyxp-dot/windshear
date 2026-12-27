# TrenchBroom and the Converter

It is evident that TrenchBroom draws the **base** of a WindShear section — the floor, the walls, the platforms, the slopes and the points. The game reads the converter, which turns that map into a section the game can run.

Everything else stays in Godot — the game's textures, the menus, the GUI, the story and the art. TrenchBroom is a drawing tool here. It is not a level editor for the whole game.

The flow is TrenchBroom, then the converter, then Godot. TrenchBroom holds the map, the brushes and the points, and hands over a `.map`. The converter makes a section scene out of it — the kit nodes and the section data. That is saved as a `.tscn` and Godot gets the game, the room and the texture.

## Why TrenchBroom

It is the modern Hammer. It has the 2D grid and the 3D view side by side. It draws with brushes. It places point entities. It imports models. It writes a **text** `.map` file — and that is the part that matters. A text file can be read by a program. It can be checked by a test and reviewed in a diff.

The converter is mine to keep. The editor is a program that already exists. It already works.

## Install TrenchBroom

Either:

```bash
yay -S trenchbroom-bin      # the AUR package. No dependencies.
```

Or download the AppImage from the TrenchBroom site and put it somewhere:

```bash
mkdir -p ~/Applications
cp TrenchBroom.AppImage ~/Applications/
chmod +x ~/Applications/TrenchBroom.AppImage
```

On this machine it is already installed at `~/Applications/TrenchBroom.AppImage`. It has a menu entry in `~/.local/share/applications/trenchbroom.desktop`.

## Install the WindShear Game

TrenchBroom shows a list of games. WindShear is one of them. It has to be told where to look:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

That is the folder TrenchBroom keeps its own games in on Linux. `~/.TrenchBroom` is the user data path, and `games` inside it is where a game configuration lives. The folder has to be named after the game: `WindShear`. That is where TrenchBroom looks for its pictures when it starts.

> On Windows the same folder is `%APPDATA%\TrenchBroom\games` and on macOS it is `~/Library/Application Support/TrenchBroom/games`. The folder button under the game list opens it, whichever machine it is.

That folder holds the game and its pictures:

| file | what it is |
| --- | --- |
| `GameConfig.cfg` | the game itself: the name, the map format, the entity list |
| `WindShear.fgd` | the entities, so they can be picked out of a list instead of typed |
| `initial_valve.map` | the map a new WindShear map starts from: the base room, a floor and four walls |
| `textures/` | 793 generic CC0 pictures to pick a material from |
| `licenses/` | the licence text of every pack the pictures came from |
| `CREDITS.md` | who made the pictures and what they are for |

After that, **File → New map** offers **WindShear**.

The game folder is checked into the repository. The install is one copy. It never drifts from the converter.

## The Generic CC0 Textures

TrenchBroom picks a texture from a browser without any pictures in the folder. That browser is empty. Picking a material means typing its name into a text box. So the folder carries a set of **generic CC0 placeholders**:

| pack | who | what it gives |
| --- | --- | --- |
| pattern pack | Kenney | 84 seamless black and white patterns, 256×256 |
| pattern pack pixel | Kenney | 64 small pixel patterns, 16×16 |
| RPG urban pack | Kenney | 486 small tiles for props and decals, 16×16 |
| base materials | screaming brain studios | 128 materials: cardboard, clay, cloth, concrete, marble, metal, plaster, stone, wood |
| texture pack seamless | heathal | 11 seamless textures: dirt, fabric, fire, grit, ice, metal, scratch, splatter, stone |

Every one of them is **CC0** public domain — free to use, free to change. Attribution is not needed. The licence texts are in `licenses/` and the credits are in `CREDITS.md`.

They are **placeholders**. They are here so the mapper can see what they picked while they draw. The game's own textures are made by hand in Godot. None of this is used by the game.

### The Sixteen Tag Textures

The converter reads a material name off a brush face. It says what shape the piece is. It says which of the four materials the piece wears. Those names are four shapes times four materials — so there are sixteen of them:

```
floor_surface   floor_deep   floor_charcoal   floor_glow
wall_surface    wall_deep    wall_charcoal    wall_glow
platform_surface platform_deep platform_charcoal platform_glow
ramp_surface    ramp_deep    ramp_charcoal    ramp_glow
```

Each one is a real picture. It is made out of the pattern pack by `tools/trenchbroom/make_tag_textures.gd`. The pattern says the shape. The colour says the material. So a charcoal wall looks like a dark panelled wall. A glow floor looks like a bright cyan brick. The map reads at a glance.

The four plain names `floor`, `wall`, `platform` and `ramp` get a picture the same way. The starter map says `floor` and `wall` on its faces. A face with a name nothing answers to is a face with no picture on it.

The test suite checks that all of them are there. It checks that they open. Every picture in the folder has to be a real PNG. The licence texts have to be with them.

### Getting Them Again

```bash
tools/trenchbroom/fetch_textures.sh
```

It downloads the five packs. It flattens their names into something a texture browser can show. It writes the tag textures. It keeps the licences. It copies the whole game folder into `~/.TrenchBroom/games/`. The downloads are kept in `tools/trenchbroom/.texture-cache/`, which is not in the repository.

The pictures are in a folder with a `.gdignore` in it. Godot does not import them. They do not slow the editor down. They are pictures for TrenchBroom, not for the game.

## Open WindShear

1. Start TrenchBroom. The welcome window opens.
2. Press **New map...**.
3. The **Select game** dialog opens. **WindShear** is in the list on the right. Click it, or double click it.
4. The **map format** under the list says **Valve**. WindShear has one format, so there is nothing to choose.
5. Press **OK**. The editor opens with a new map. It has a room. It has the points the section needs. The floor and walls are already textured.

If WindShear is not in the list, it is not in `~/.TrenchBroom/games`. The folder button under the game list opens the folder TrenchBroom is using.

To open a map that is already saved, use **Browse...** on the welcome window, or drop the `.map` file on the editor. If TrenchBroom cannot tell which game a map is for, it asks. WindShear is in that list too.

## The Loop

1. Make a starter map for the section:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.02 --out maps/P1_02.map
   ```

   It is a room, the points the section needs, and a comment. The comment says what everything is.

2. Open `maps/P1_02.map` in TrenchBroom. Draw the base of the section: the floor, the walls, the platforms, the slopes. Move the points where they belong. Save.

3. Convert it:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02
   ```

   It writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it. It prints a report.

4. Open `data/sections/cP1/sP1_02.tscn` in Godot, or open `world/playground/section_playground.tscn` and press **F6** to play it.

## The Names

The converter reads these classnames. They are in `WindShear.fgd`, so they come out of a list in TrenchBroom rather than being typed.

### The Points

| classname | what it is | properties |
| --- | --- | --- |
| `func_checkpoint_start` | where the player starts | |
| `func_checkpoint_end` | where the player finishes | |
| `func_split_marker` | where the split timer is | |
| `func_gate` | a regulation gate | `width`, `height` |
| `func_hazard` | a hazard volume | `hazkind`, `damage` |
| `func_wind` | a wind volume | `windkind`, `strength`, `direction` |
| `func_filament` | a filament anchor | `anchortype` |
| `func_parcel` | a parcel | |
| `func_spawn` | where something appears | |
| `info_player_start` | where the player starts | |

The choices are words, not numbers. So the map file says `"hazkind" "blade"` and not `"hazkind" "1"`. The values are:

| property | values |
| --- | --- |
| `hazkind` | `fall`, `blade`, `regulator` |
| `windkind` | `thermal`, `crosswind`, `dead_zone` |
| `anchortype` | `zip`, `ring`, `hold` |

The gates' `width` and `height` are in **map units**, and the converter turns them into metres. The default is 128 by 96 units — four metres by three.

The start, the end and the split have fixed ids. The section trigger points at them. The gate takes the id the schedule gives it. The gates appear in the map in that order. Everything else is numbered in the order it appears.

### The Brushes

A brush says what shape it is in two ways, and either one is enough:

| classname | what it is |
| --- | --- |
| `func_floor` | a floor |
| `func_wall` | a wall |
| `func_platform` | a platform |
| `func_ramp` | a ramp |

| material name | what it is |
| --- | --- |
| `floor` | a floor |
| `wall` | a wall |
| `platform` | a platform |
| `ramp` | a ramp |

The material name is looked for inside the whole name. `floor_surface` is a floor. `wall_charcoal` is a wall. The second word says which of the four materials the piece wears: `surface`, `deep`, `charcoal` or `glow`.

When the name says nothing about the material, **the shape decides**. A floor wears the deep material. A wall wears charcoal. A platform or a ramp wears the bright surface. A room that is all one material has no depth in it. A sunlit floor in the bright material is white. Say the material in the name when you want a different one. `floor_glow` is a floor that glows.

The material names are **tags**. The game does not read a picture off them. It reads the shape and the material. It draws its own textures. But every one of the sixteen names has a generic CC0 picture in the game folder. The material can be picked out of a browser. It can be seen on the brush while the map is drawn. See [the generic CC0 textures](#the-generic-cc0-textures).

## Units and Axes

The map is in map units and the game is in metres. Quake's world is 32 units to the metre, and that is the default. A map made for another scale says so with `--units-per-metre`.

| | in the map | in Godot |
| --- | --- | --- |
| east | +X | +X |
| up | +z | +Y |
| north | +Y | -z |

A point at map `32 64 16` is at Godot `1, 0.5, -2`. A yaw is 90 degrees different — because the north is the other way round.

## The Shapes

The kit a section is built from is made of boxes. This is the part that has to be honest.

| the brush | what comes out |
| --- | --- |
| a box, square to the floor | an exact block of the same size |
| a wedge: one slanted face and five square ones | a ramp along the slope, with the surface lying on the slope the mapper drew |
| anything else | the box around it, and a line in the report saying so |

The ramp is a plank, so it is thinner than the wedge at the low end. The surface is what matters. It lies on the slope, so the player walks on the surface that was drawn.

## What It Refuses

**It never writes over a section that is already there.** The converter stops and says so. `--overwrite` is there for when you mean it, and you have to type it.

The same is true of the starter map. A map that is already there is never written over.

## The Commands

```bash
# make a starter map
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --template P1.02 --out maps/P1_02.map

# convert a map into a section
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/P1_02.map --section P1.02

# the same, but write over the section that is there
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/P1_02.map --section P1.02 --overwrite

# a map made for another scale
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/P1_02.map --section P1.02 --units-per-metre 16
```

The converter prints what it did, one line per thing. The problems go on the error stream.

## The Files

| file | what it is |
| --- | --- |
| `tools/trenchbroom/ws_map_parser.gd` | reads a `.map` file into plain dictionaries |
| `tools/trenchbroom/ws_map_geometry.gd` | works out the shape of the brushes |
| `tools/trenchbroom/ws_map_importer.gd` | turns the map into the nodes of a section |
| `tools/trenchbroom/ws_map_template.gd` | writes the starter map |
| `tools/trenchbroom/import_map.gd` | the command line |
| `tools/trenchbroom/make_tag_textures.gd` | makes the sixteen tag textures |
| `tools/trenchbroom/fetch_textures.sh` | fetches the generic CC0 textures |
| `tools/trenchbroom/game/WindShear/` | the game TrenchBroom offers |
| `maps/` | your maps |
| `tests/test_trenchbroom.gd` | the tests for all of it |

The parser and the geometry do not decide what a map means. They read it. The importer decides what a floor is. That is why the tests can check what was read without a scene tree.

## The Tests

```bash
godot --headless --path . res://tests/run_all.tscn
```

`tests/test_trenchbroom.gd` reads the hand-written fixtures in `tests/fixtures/trenchbroom/`. It checks the shape of the brushes. It turns map units into metres. It places the points with the ids the trigger and the schedule expect. It lays a ramp along a slope. It checks the converter never writes over a section that is already there.

It also reads the **base map**. `maps/P1_02.map` is the room drawn in TrenchBroom. It holds it to the same rules. It has to be read without a problem. It has to become a section with a floor and four walls. The game folder's `initial_valve.map` has to be the same file. A new map in TrenchBroom starts from the same room.

## Not Here

- **The game's textures.** They are made in Godot, by hand. The game folder carries generic CC0 placeholders. A material can be picked while drawing. The game never uses them.
- **The menus and the GUI.** They are Godot scenes.
- **The story.** It is in `data/story/`, as plain JSON.
- **A skybox.** TrenchBroom can draw one and the map can carry it, but the sky of a WindShear section is a Godot environment resource. It is chosen in the section root.
