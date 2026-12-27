# The Visual Workflow

It is evident that how to build WindShear without writing code, and where the code is still needed, both matter.

The short version: maps come from TrenchBroom. Sections and GUIs come from the editor. Ordinary assets come from Godot's own import dock. The Source-flavoured mechanics come from the **SourceKit** addon — it is a drop-in with no project settings to fill in.

## The Short Version

| what you are making | where you make it |
| --- | --- |
| the shape of a level | TrenchBroom, the modern Hammer |
| the section, its checkpoints, its objective | the **level tools** dock in the editor |
| the look of the interface | a CanvasLayer and the theme, made by hand |
| pictures, models, sounds | Godot's own import dock |
| triggers, doors, buttons, relays | the **SourceKit** dock |
| Source `.mdl` models and `.vtf` textures | drag them into the project |
| Hammer `.vmf` maps | **import VMF map…** in the SourceKit dock |

## 1. Maps: TrenchBroom

The geometry of a level is drawn in TrenchBroom, not in Godot. A 2D grid and a 3D view side by side, and it writes a `.map` file.

The game folder for it is `tools/trenchbroom/game/WindShear/`, and it is installed into TrenchBroom's own games folder:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

That folder holds the game configuration, the texture library (789 CC0 pictures) and the entity definitions. TrenchBroom then offers **WindShear** in its game list.

`docs/AUTHORING.md` has the four steps of drawing a map and turning it into a section. The short version:

```bash
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/yourmap.map --section P1.02 --overwrite
```

## 2. Sections: The Level Tools Panel

The **level tools** panel at the bottom of the editor makes a section scene. It exports the section data. It checks the scenes against each other. The same three things run headless in CI. A section that passes in the editor passes on the build machine.

A sandbox room is made the same way, with **create sandbox scene** and its own id. `data/sandboxes/README.md` has the flow.

## 3. The Interface

There is no interface in the project. It is made by hand in the editor — a `CanvasLayer`, the controls you want inside it, and a theme resource they all share. Changing the look is changing one file.

`docs/AUTHORING.md` has the section on decorating the GUI by hand. The theme and the kit are gone — the way of working is not.

## 4. Ordinary Assets: Godot's Own Import Dock

Drag a PNG, a glTF, a WAV or anything else into the file system panel. Godot imports it. The import dock is the control panel — compression, mipmaps, import presets, all of it is clicking.

## 5. Source Assets and Mechanics: The SourceKit Addon

SourceKit is a Source-flavoured toolkit for Godot. The entities, the triggers, the brush mapping and the Source asset importers — all behind one dock. It is a separate project, MIT licensed. It drops into a project without touching the project settings.

### Installing It

1. Copy the addon folder into the game's `addons/` folder:

   ```bash
   cp -r /path/to/sourcekit/addons/sourcekit /path/to/windshear/addons/
   ```

2. **Project → Project Settings → Plugins**. Tick **SourceKit**.
3. Restart the editor.

There is nothing else. The entity I/O bus is a set of static functions found by path. It is not an autoload. There is no autoload to add and no project file to edit. The dock appears on the right, under the name **SourceKit**.

### What the Dock Gives You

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

### Source Assets

- **`.mdl` models**: drag one into the project. The import plugin reads the `.mdl`, and the `.vvd` and `.vtx` files beside it. It gives you a mesh with the right skin and the right collision.
- **`.vtf` textures**: drag one in and it becomes a texture. The material names in a Source content folder match the texture names.
- **`.vmf` maps**: the dock's **import VMF map…** button, or the importer on the file itself.

### Wiring Mechanics Without Code

This is the part that answers "I do not want to write scripts".

1. Pick a trigger in the dock and **add entity at view**. Put it where the player walks through it.
2. Select it in the **selected entity** panel. Give it a `targetname`, such as `door_switch`.
3. Press **add output**. The output says which of the trigger's events fires (`OnStartTouch`, `OnPressed`, `OnTrigger`). It says which entity receives it (`door1`). It says which input it receives (`Open`, `Toggle`, `Press`). It says how long to wait first, and whether it only ever fires once.
4. Give the door a `targetname` too.
5. Press play. It works.

That is the whole Source-style logic model. Entities find each other by name. An output is a line from one to the other. Nothing about it needs a script.

### The One Seam

SourceKit's entities talk to each other through their own bus. A WindShear entity that wants to receive one of those inputs needs three lines of script — a `targetname` export, an `accept_input` method, and a call to register with the bus. `addons/sourcekit/core/source_entity.gd` is the shortest example of what that looks like.

The other way round is easier. A WindShear entity that wants to *fire* an output calls the bus by name. SourceKit's entities hear it.

## What Still Needs Code

The tools cover the level, the interface, the assets and the entity logic. These are the parts they do not cover — they are the parts that are WindShear rather than Source:

| thing | why |
| --- | --- |
| Lancer's movement | frame-exact speed platforming, coyote time, the wall-jump chain. The numbers live in `ws_tuning.gd` and are pinned by `TECH_SPEC.md` §3 |
| the Fractures | each one is its own rule |
| the first-person view | the camera framing, the locked mouse and the crosshair. It is built: `world/fps/fps_view.tscn` |
| the weapons and the enemies | they read the player's state and act on it |

Those are the parts where the game is the game rather than the toolkit. They are the parts worth your time.

## The Suite, While You Work

```bash
godot --headless --path . res://tests/run_all.tscn
```

It checks the numbers against the spec. The sections against each other. The code against the house style. A vendored addon keeps its own licence and its own notice. `NOTICE` says which one it is.
