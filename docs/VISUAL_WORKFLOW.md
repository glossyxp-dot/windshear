# The visual workflow

How to build WindShear without writing code, and where the code is still
needed.

The short version: maps come from TrenchBroom, sections and GUIs come from
the editor, ordinary assets come from Godot's own import dock, and the
Source-flavoured mechanics come from the **SourceKit** addon, which is a
drop-in with no project settings to fill in. The things that still need a
script are listed at the end, and they are a short list.

---

## The five minute version

| What you are making | Where you make it |
| --- | --- |
| The shape of a level | TrenchBroom, the modern Hammer |
| The section, its checkpoints, its objective | the **Level Tools** dock in the editor |
| The look of the interface | a CanvasLayer and the theme, made by hand. The UI kit went out with the interface |
| Pictures, models, sounds | Godot's own import dock |
| Triggers, doors, buttons, relays | the **SourceKit** dock |
| Source `.mdl` models and `.vtf` textures | drag them into the project |
| Hammer `.vmf` maps | **Import VMF map…** in the SourceKit dock |

---

## 1. Maps: TrenchBroom

The geometry of a level is drawn in TrenchBroom, not in Godot. It is a 2D
grid and a 3D view side by side, and it writes a `.map` file.

The game folder for it is `tools/trenchbroom/game/WindShear/`, and it is
installed into TrenchBroom's own games folder:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

That folder holds the game configuration, the texture library (793 CC0
pictures) and the entity definitions. TrenchBroom then offers **WindShear**
in its game list.

`docs/AUTHORING.md` has the four steps of drawing a map and turning it into
a section. The short version:

```bash
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/yourmap.map --section P1.02 --overwrite
```

## 2. Sections: the Level Tools dock

**Project → Tools → Level Tools** (or the dock on the left) makes a section
scene, exports the section data, and checks the scenes against each other.
The same three things run headless in CI, so a section that passes in the
editor passes on the build machine.

## 3. The interface

There is no interface in the project. It is made by hand in the editor: a
`CanvasLayer`, the controls you want inside it, and a theme resource that
they all share, so changing the look is changing one file.

`docs/AUTHORING.md` has the section on decorating the GUI by hand, written
when there was a kit to decorate with. The theme and the kit are gone; the
way of working is not.

## 4. Ordinary assets: Godot's own import dock

Drag a PNG, a glTF, a WAV or anything else into the file system panel and
Godot imports it. The import dock is the control panel: compression, mipmaps,
import presets, all of it is clicking.

## 5. Source assets and mechanics: the SourceKit addon

SourceKit is a Source-flavoured toolkit for Godot: the entities, the
triggers, the brush mapping and the Source asset importers, all behind one
dock. It is a separate project, MIT licensed, and it drops into a project
without touching the project settings.

### Installing it

1. Copy the addon folder into the game's `addons/` folder:
   ```bash
   cp -r /path/to/sourcekit/addons/sourcekit /path/to/windshear/addons/
   ```
2. **Project → Project Settings → Plugins**, tick **SourceKit**.
3. Restart the editor.

There is nothing else. The entity I/O bus is a set of static functions found
by path, not an autoload, so there is no autoload to add and no project file
to edit. The dock appears on the right, under the name **SourceKit**.

### What the dock gives you

| Control | What it does |
| --- | --- |
| Grid and brush type | the grid size, and box, ramp or cylinder brushes |
| **Add brush at view** | puts a brush where you are looking in the 3D view |
| **New map root** | a node that holds a map's brushes, entities, lights and spawns |
| **Add entity at view** | places a trigger, door, button, relay, auto or teleport point |
| **Selected entity** | the `targetname` and the output list of whatever is selected |
| **Add output** | wires an output: `OnStartTouch → door1.Open`, with a delay, a parameter and an only-once flag |
| **Import VMF map…** | opens a Hammer `.vmf` and brings in the brushes, the entities, the lights and the spawn points |
| **Import model…** | brings in a mesh |
| **Add content folder…** | points the addon at a Source `models/` or `materials/` folder |

### Source assets

- **`.mdl` models**: drag one into the project. The import plugin reads the
  `.mdl`, and the `.vvd` and `.vtx` files beside it, and gives you a mesh
  with the right skin and the right collision.
- **`.vtf` textures**: drag one in and it becomes a texture. The material
  names in a Source content folder match the texture names.
- **`.vmf` maps**: the dock's **Import VMF map…** button, or the importer on
  the file itself.

### Wiring mechanics without code

This is the part that answers "I do not want to write scripts".

1. Pick a trigger in the dock and **Add entity at view**. Put it where the
   player walks through it.
2. Select it. In the **Selected entity** panel, give it a `targetname`,
   such as `door_switch`.
3. Press **Add output**. The output says which of the trigger's events fires
   (`OnStartTouch`, `OnPressed`, `OnTrigger`), which entity receives it
   (`door1`), which input it receives (`Open`, `Toggle`, `Press`), how long
   to wait first, and whether it only ever fires once.
4. Give the door a `targetname` too.
5. Press play. It works.

That is the whole Source-style logic model: entities find each other by
name, and an output is a line from one to the other. Nothing about it needs
a script.

### The one seam

SourceKit's entities talk to each other through their own bus. A WindShear
entity that wants to receive one of those inputs needs three lines of
script: a `targetname` export, an `accept_input` method, and a call to
register with the bus. `addons/sourcekit/core/source_entity.gd` is the
shortest example of what that looks like, and
`docs/ENTITY_REFERENCE.md` in the SourceKit project lists the inputs every
entity already understands.

The other way round is easier: a WindShear entity that wants to *fire* an
output calls the bus by name, and SourceKit's entities hear it.

---

## What still needs code

The tools cover the level, the interface, the assets and the entity logic.
These are the parts they do not cover, and they are the parts that are
WindShear rather than Source:

| Thing | Why |
| --- | --- |
| Lancer's movement | frame-exact speed platforming, coyote time, the wall-jump chain. The numbers live in `ws_tuning.gd` and are pinned by `TECH_SPEC.md` §3 |
| The Fractures | each one is its own rule |
| The first-person view | the camera framing, the locked mouse and the crosshair. It is built: `world/fps/fps_view.tscn`, and `docs/FPS_VIEW.md` says how |
| The weapons and the enemies | they read the player's state and act on it |

Those are the parts where the game is the game rather than the toolkit, and
they are the parts worth your time.

---

## The suite, while you work

```bash
godot --headless --path . res://tests/run_all.tscn
```

It checks the numbers against the spec, the sections against each other and
the code against the house style. A vendored addon keeps its own licence
and its own notice, and `NOTICE` says which one it is.
