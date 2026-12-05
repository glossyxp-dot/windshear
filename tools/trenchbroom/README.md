# TrenchBroom and the converter

TrenchBroom draws the **base** of a WindShear section. that is the floor, the
walls, the platforms, the slopes and the points the game reads. the converter
turns that map into a section the game can run.

everything else stays in Godot. the game's textures, the menus, the GUI, the
story and the art. TrenchBroom is a drawing tool here. it is not a level editor
for the whole game.

```
   TrenchBroom                    the converter                 Godot
 ┌──────────────┐            ┌───────────────────┐        ┌──────────────┐
 │  the map     │  .map      │  a section scene  │  .tscn │  the game    │
 │  the brushes │ ─────────► │  the kit nodes    │ ─────► │  the room    │
 │  the points  │            │  the section data │        │  the texture │
 └──────────────┘            └───────────────────┘        └──────────────┘
```

## why TrenchBroom

it is the modern Hammer. it has the 2D grid and the 3D view side by side. it
draws with brushes, it places point entities, it imports models. it writes a
**text** `.map` file, and that is the part that matters. a text file can be
read by a program. it can be checked by a test and reviewed in a diff.

the converter is mine to keep. the editor is a program that already exists and
already works.

## install TrenchBroom

either:

```bash
yay -S trenchbroom-bin      # the AUR package. No dependencies.
```

or download the AppImage from the TrenchBroom site and put it somewhere:

```bash
mkdir -p ~/Applications
cp TrenchBroom.AppImage ~/Applications/
chmod +x ~/Applications/TrenchBroom.AppImage
```

on this machine it is already installed at
`~/Applications/TrenchBroom.AppImage`. it has a menu entry in
`~/.local/share/applications/trenchbroom.desktop`.

## install the WindShear game

TrenchBroom shows a list of games. WindShear is one of them. it has to be
told where to look:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

that is the folder TrenchBroom keeps its own games in on Linux.
`~/.TrenchBroom` is the user data path, and `games` inside it is where a game
configuration lives. the folder has to be named after the game, `WindShear`.
that is where TrenchBroom looks for its pictures when it starts.

> on Windows the same folder is `%APPDATA%\TrenchBroom\games` and on macOS it
> is `~/Library/Application Support/TrenchBroom/games`. the folder button
> under the game list opens it, whichever machine it is.

that folder holds the game and its pictures:

| file | what it is |
| --- | --- |
| `GameConfig.cfg` | the game itself: the name, the map format, the entity list |
| `WindShear.fgd` | the entities, so they can be picked out of a list instead of typed |
| `initial_valve.map` | the map a new WindShear map starts from: the base room, a floor and four walls |
| `textures/` | 793 generic CC0 pictures to pick a material from |
| `licenses/` | the licence text of every pack the pictures came from |
| `CREDITS.md` | who made the pictures and what they are for |

after that, **file → new map** offers **WindShear**.

the game folder is checked into the repository. the install is one copy. it
never drifts from the converter.

## the generic CC0 textures

TrenchBroom picks a texture from a browser. without any pictures in the folder
that browser is empty. picking a material means typing its name into a text
box. so the folder carries a set of **generic CC0 placeholders**:

| pack | who | what it gives |
| --- | --- | --- |
| pattern pack | Kenney | 84 seamless black and white patterns, 256×256 |
| pattern pack pixel | Kenney | 64 small pixel patterns, 16×16 |
| RPG urban pack | Kenney | 486 small tiles for props and decals, 16×16 |
| base materials | screaming brain studios | 128 materials: cardboard, clay, cloth, concrete, marble, metal, plaster, stone, wood |
| texture pack seamless | heathal | 11 seamless textures: dirt, fabric, fire, grit, ice, metal, scratch, splatter, stone |

every one of them is **CC0**. public domain, free to use, free to change.
attribution is not needed. the licence texts are in `licenses/` and the credits
are in `CREDITS.md`.

they are **placeholders**. they are here so the mapper can see what they picked
while they draw. the game's own textures are made by hand in Godot. none of
this is used by the game.

### the sixteen tag textures

the converter reads a material name off a brush face. it says what shape the
piece is. it says which of the four materials the piece wears. those names are
four shapes times four materials, so there are sixteen of them:

```
floor_surface   floor_deep   floor_charcoal   floor_glow
wall_surface    wall_deep    wall_charcoal    wall_glow
platform_surface platform_deep platform_charcoal platform_glow
ramp_surface    ramp_deep    ramp_charcoal    ramp_glow
```

each one is a real picture. it is made out of the pattern pack by
`tools/trenchbroom/make_tag_textures.gd`. the pattern says the shape. the
colour says the material. so a charcoal wall looks like a dark panelled wall. a
glow floor looks like a bright cyan brick. the map reads at a glance.

the four plain names `floor`, `wall`, `platform` and `ramp` get a picture the
same way. the starter map says `floor` and `wall` on its faces. a face with a
name nothing answers to is a face with no picture on it.

the test suite checks that all of them are there. it checks that they open.
every picture in the folder has to be a real PNG. the licence texts have to be
with them.

### getting them again

```bash
tools/trenchbroom/fetch_textures.sh
```

it downloads the five packs. it flattens their names into something a texture
browser can show. it writes the tag textures. it keeps the licences. it copies
the whole game folder into `~/.TrenchBroom/games/`. the downloads are kept in
`tools/trenchbroom/.texture-cache/`, which is not in the repository.

the pictures are in a folder with a `.gdignore` in it. Godot does not import
them. they do not slow the editor down. they are pictures for TrenchBroom, not
for the game.

## open WindShear

1. start TrenchBroom. the welcome window opens.
2. press **new map...**.
3. the **select game** dialog opens. **WindShear** is in the list on the right.
   click it, or double click it.
4. the **map format** under the list says **Valve**. WindShear has one format,
   so there is nothing to choose.
5. press **OK**. the editor opens with a new map. it has a room. it has the
   points the section needs. the floor and walls are already textured.

if WindShear is not in the list, it is not in `~/.TrenchBroom/games`. the
folder button under the game list opens the folder TrenchBroom is using.

to open a map that is already saved, use **browse...** on the welcome window,
or drop the `.map` file on the editor. if TrenchBroom cannot tell which game a
map is for, it asks. WindShear is in that list too.

## the loop

1. make a starter map for the section:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.02 --out maps/P1_02.map
   ```

it is a room, the points the section needs and a comment. the comment says what
everything is.

2. open `maps/P1_02.map` in TrenchBroom. draw the base of the section: the
   floor, the walls, the platforms, the slopes. move the points where they
   belong. save.

3. convert it:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02
   ```

   it writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it, and
   prints a report.

4. open `data/sections/cP1/sP1_02.tscn` in Godot. or open
   `world/playground/section_playground.tscn` and press **F6** to play it.

## the names

the converter reads these classnames. they are in `WindShear.fgd`, so they
come out of a list in TrenchBroom rather than being typed.

### the points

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

the choices are words, not numbers, so the map file says `"hazkind" "blade"`
and not `"hazkind" "1"`. the values are:

| property | values |
| --- | --- |
| `hazkind` | `fall`, `blade`, `regulator` |
| `windkind` | `thermal`, `crosswind`, `dead_zone` |
| `anchortype` | `zip`, `ring`, `hold` |

the gate's `width` and `height` are in **map units**, and the converter turns
them into metres. the default is 128 by 96 units, which is four metres by
three.

the start, the end and the split have fixed ids. the section trigger points at
them. the gate takes the id the schedule gives it. the gates appear in the map
in that order. everything else is numbered in the order it appears.

### the brushes

a brush says what shape it is in two ways, and either one is enough:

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

the material name is looked for inside the whole name. `floor_surface` is a
floor. `wall_charcoal` is a wall. the second word says which of the four
materials the piece wears: `surface`, `deep`, `charcoal` or `glow`.

when the name says nothing about the material, **the shape decides**. a floor
wears the deep material. a wall wears charcoal. a platform or a ramp wears the
bright surface. a room that is all one material has no depth in it. a sunlit
floor in the bright material is white. say the material in the name when you
want a different one. `floor_glow` is a floor that glows.

the material names are **tags**. the game does not read a picture off them. it
reads the shape and the material. it draws its own textures. but every one of
the sixteen names has a generic CC0 picture in the game folder. the material
can be picked out of a browser. it can be seen on the brush while the map is
drawn. see [the generic CC0 textures](#the-generic-cc0-textures).

## units and axes

the map is in map units and the game is in metres. Quake's world is 32 units
to the metre, and that is the default. a map made for another scale says so
with `--units-per-metre`.

| | in the map | in Godot |
| --- | --- | --- |
| east | +X | +X |
| up | +z | +Y |
| north | +Y | -z |

a point at map `32 64 16` is at Godot `1, 0.5, -2`. a yaw is 90 degrees
different, because the north is the other way round.

## the shapes

the kit a section is built from is made of boxes. this is the part that has to
be honest.

| the brush | what comes out |
| --- | --- |
| a box, square to the floor | an exact block of the same size |
| a wedge: one slanted face and five square ones | a ramp along the slope, with the surface lying on the slope the mapper drew |
| anything else | the box around it, and a line in the report saying so |

the ramp is a plank, so it is thinner than the wedge at the low end. the
surface is what matters. it lies on the slope, so the player walks on the
surface that was drawn.

## what it refuses

**it never writes over a section that is already there.** the converter stops
and says so. `--overwrite` is there for when you mean it, and you have to
type it.

the same is true of the starter map. a map that is already there is never
written over.

## the commands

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

the converter prints what it did, one line per thing. the problems go on the
error stream.

## the files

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

the parser and the geometry do not decide what a map means. they read it, and
the importer decides what a floor is. that is why the tests can check what was
read without a scene tree.

## the tests

```bash
godot --headless --path . res://tests/run_all.tscn
```

`tests/test_trenchbroom.gd` reads the hand-written fixtures in
`tests/fixtures/trenchbroom/`. it checks the shape of the brushes. it turns map
units into metres. it places the points with the ids the trigger and the
schedule expect. it lays a ramp along a slope. it checks the converter never
writes over a section that is already there.

it also reads the **base map**. `maps/P1_02.map` is the room drawn in
TrenchBroom. it holds it to the same rules. it has to be read without a
problem. it has to become a section with a floor and four walls. the game
folder's `initial_valve.map` has to be the same file. a new map in TrenchBroom
starts from the same room.

## not here

- **the game's textures.** they are made in Godot, by hand. the game folder
  carries generic CC0 placeholders. a material can be picked while drawing. the
  game never uses them.
- **the menus and the GUI.** they are Godot scenes.
- **the story.** it is in `data/story/`, as plain JSON.
- **a skybox.** TrenchBroom can draw one and the map can carry it. but the sky
  of a WindShear section is a Godot environment resource. it is chosen in the
  section root.
