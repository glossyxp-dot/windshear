# the visual workflow

how to build WindShear without writing code, and where the code is still
needed.

the short version: maps come from TrenchBroom, sections and GUIs come from
the editor, ordinary assets come from Godot's own import dock, and the
Source-flavoured mechanics come from the **SourceKit** addon, which is a
drop-in with no project settings to fill in.

---

## the five minute version

| what you are making | where you make it |
| --- | --- |
| the shape of a level | TrenchBroom, the modern Hammer |
| the section, its checkpoints, its objective | the **level tools** dock in the editor |
| the look of the interface | a CanvasLayer and the theme, made by hand |
| pictures, models, sounds | Godot's own import dock |
| triggers, doors, buttons, relays | the **SourceKit** dock |
| Source `.mdl` models and `.vtf` textures | drag them into the project |
| Hammer `.vmf` maps | **import VMF map…** in the SourceKit dock |

---

## 1. maps: TrenchBroom

the geometry of a level is drawn in TrenchBroom, not in Godot. a 2D grid and a
3D view side by side, and it writes a `.map` file.

the game folder for it is `tools/trenchbroom/game/WindShear/`, and it is
installed into TrenchBroom's own games folder:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

that folder holds the game configuration, the texture library (789 CC0
pictures) and the entity definitions. TrenchBroom then offers **WindShear**
in its game list.

`docs/AUTHORING.md` has the four steps of drawing a map and turning it into a
section. the short version:

```bash
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/yourmap.map --section P1.02 --overwrite
```

## 2. sections: the level tools panel

the **level tools** panel at the bottom of the editor makes a section scene,
exports the section data, and checks the scenes against each other. the same
three things run headless in CI, so a section that passes in the editor passes
on the build machine.

a sandbox room is made the same way, with **create sandbox scene** and its own
id. `data/sandboxes/README.md` has the flow.

## 3. the interface

there is no interface in the project. it is made by hand in the editor: a
`CanvasLayer`, the controls you want inside it, and a theme resource that they
all share, so changing the look is changing one file.

`docs/AUTHORING.md` has the section on decorating the GUI by hand. the theme
and the kit are gone; the way of working is not.

## 4. ordinary assets: Godot's own import dock

drag a PNG, a glTF, a WAV or anything else into the file system panel and
Godot imports it. the import dock is the control panel: compression, mipmaps,
import presets, all of it is clicking.

## 5. Source assets and mechanics: the SourceKit addon

SourceKit is a Source-flavoured toolkit for Godot: the entities, the
triggers, the brush mapping and the Source asset importers, all behind one
dock. it is a separate project, MIT licensed, and it drops into a project
without touching the project settings.

### installing it

1. copy the addon folder into the game's `addons/` folder:
   ```bash
   cp -r /path/to/sourcekit/addons/sourcekit /path/to/windshear/addons/
   ```
2. **project → project settings → Plugins**, tick **SourceKit**.
3. restart the editor.

there is nothing else. the entity I/O bus is a set of static functions found
by path, not an autoload, so there is no autoload to add and no project file
to edit. the dock appears on the right, under the name **SourceKit**.

### what the dock gives you

| control | what it does |
| --- | --- |
| grid and brush type | the grid size, and box, ramp or cylinder brushes |
| **add brush at view** | puts a brush where you are looking in the 3D view |
| **new map root** | a node that holds a map's brushes, entities, lights and spawns |
| **add entity at view** | places a trigger, door, button, relay, auto or teleport point |
| **selected entity** | the `targetname` and the output list of whatever is selected |
| **add output** | wires an output: `OnStartTouch → door1.Open`, with a delay, a parameter and an only-once flag |
| **import VMF map…** | opens a Hammer `.vmf` and brings in the brushes, the entities, the lights and the spawn points |
| **import model…** | brings in a mesh |
| **add content folder…** | points the addon at a Source `models/` or `materials/` folder |

### Source assets

- **`.mdl` models**: drag one into the project. the import plugin reads the
  `.mdl`, and the `.vvd` and `.vtx` files beside it, and gives you a mesh
  with the right skin and the right collision.
- **`.vtf` textures**: drag one in and it becomes a texture. the material
  names in a Source content folder match the texture names.
- **`.vmf` maps**: the dock's **import VMF map…** button, or the importer on
  the file itself.

### wiring mechanics without code

this is the part that answers "I do not want to write scripts".

1. pick a trigger in the dock and **add entity at view**. put it where the
   player walks through it.
2. select it. in the **selected entity** panel, give it a `targetname`, such
   as `door_switch`.
3. press **add output**. the output says which of the trigger's events fires
   (`OnStartTouch`, `OnPressed`, `OnTrigger`), which entity receives it
   (`door1`), which input it receives (`Open`, `Toggle`, `Press`), how long to
   wait first, and whether it only ever fires once.
4. give the door a `targetname` too.
5. press play. it works.

that is the whole Source-style logic model. entities find each other by name,
and an output is a line from one to the other. nothing about it needs a
script.

### the one seam

SourceKit's entities talk to each other through their own bus. a WindShear
entity that wants to receive one of those inputs needs three lines of script:
a `targetname` export, an `accept_input` method, and a call to register with
the bus. `addons/sourcekit/core/source_entity.gd` is the shortest example of
what that looks like.

the other way round is easier: a WindShear entity that wants to *fire* an
output calls the bus by name, and SourceKit's entities hear it.

---

## what still needs code

the tools cover the level, the interface, the assets and the entity logic.
these are the parts they do not cover, and they are the parts that are
WindShear rather than Source:

| thing | why |
| --- | --- |
| Lancer's movement | frame-exact speed platforming, coyote time, the wall-jump chain. the numbers live in `ws_tuning.gd` and are pinned by `TECH_SPEC.md` §3 |
| the Fractures | each one is its own rule |
| the first-person view | the camera framing, the locked mouse and the crosshair. it is built: `world/fps/fps_view.tscn` |
| the weapons and the enemies | they read the player's state and act on it |

those are the parts where the game is the game rather than the toolkit, and
they are the parts worth your time.

---

## the suite, while you work

```bash
godot --headless --path . res://tests/run_all.tscn
```

it checks the numbers against the spec, the sections against each other and
the code against the house style. a vendored addon keeps its own licence and
its own notice, and `NOTICE` says which one it is.
