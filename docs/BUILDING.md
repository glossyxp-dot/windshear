# Building WindShear

It is evident that the split is simple: you build the game, and I keep the documents and the plumbing. Here is how the work divides — what you do and what I do.

| you | I |
| --- | --- |
| movement feel: drag a slider and feel it change | the code that makes the slider live, and the constants underneath it |
| maps: draw the base in TrenchBroom, place the points | the kit of reusable pieces, the converter, the exporter, the data checks |
| UI: place and style the controls | the theme, the screens, the wiring behind them |
| art, by hand | the documents that describe it |
| deciding what a number should be | writing that number into the code and into the spec |

The point of the split is that the asking should be about taste, not about plumbing. If you have to ask me how to move a slider, the plumbing is wrong, and I fix it.

## The Loop

1. Open the editor.
2. Make one change.
3. Run it and look at it.
4. Keep it, undo it, or write down what you want instead.
5. Tell me what you did in one sentence. I write it into the documents and update everything that has to agree with it.

## Phase One: Movement

The movement is back, and it is wired to the first-person view. Press **F5**.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `Esc` | give the mouse back |

The mouse turns the camera when it is over the room, and it does not turn the camera when it is over a panel, because the panel takes the clicks.

### The Knobs

The canonical numbers live in `addons/windshear/core/ws_tuning.gd`, and `addons/windshear/core/ws_tweak.gd` is the table of live overrides on top of them.

| group | knobs |
| --- | --- |
| ground | run speed, ground accel, ground decel |
| air | air accel, air cap, gravity |
| jump | jump velocity, jump cut, coyote, jump buffer |
| slide | slide time, slide friction, slide needs |
| wall-jump | wall window, wall boost, wall chain, wall chain life, speed ceiling |

### What the Jump Feels Like

The jump hangs for 0.8 s and reaches about 3.45 m at the run speed. It clears about 11.2 m of ground, and holding a direction in the air moves the line about 2.5 m across.

To see those numbers again after a change:

```bash
godot --headless --path . --script res://tools/measure_jump.gd
```

### Two Knobs

The **speed ceiling** is the top of the wall-jump chain — the run speed plus the boosts, which is 16.4 m/s with the shipped numbers. The controller enforces a real limit: the higher of that ceiling and the run speed plus a full chain. Raise the run speed and the chain still means something; the technique still cannot be farmed. If you want a wall-jump chain that goes faster than the ceiling, move both knobs.

### Saving What You Found

The override profile lives in the user data folder, outside the repository:

```text
~/.local/share/godot/app_userdata/WindShear/movement_workbench.json
```

It is outside on purpose. The headless test suite always runs on the documented numbers, even if you have a saved profile, and only the workbench loads it.

A tuned number is not canon until it is written down. Somebody writes it into the code and the spec, because that is a decision instead of a side effect.

## Phase Two: The Map Kit

This is built — a section is made in the editor without touching a script.

### Drawing the Base in TrenchBroom

The base of a section is drawn in **TrenchBroom** — the floor, the walls, the platforms, the slopes and the points. That is the modern Hammer: a 2D grid and a 3D view side by side, writing a text `.map` file that a program can read, a test can check, and a reviewer can read in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. The textures, the screens, the GUI and the story all stay in Godot.

It is installed at `~/Applications/TrenchBroom.AppImage`, and the WindShear game is installed beside it:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

`~/.TrenchBroom` is TrenchBroom's user data folder on Linux, and `games` inside it is where it keeps the user's own games.

After that, **File → New map** offers **WindShear**, and the entities come out of a list instead of being typed.

The loop is four steps:

```bash
# 1. make a starter map for the section
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --template P1.03 --out maps/P1_03.map

# 2. draw the base in TrenchBroom and save

# 3. convert it into a section
godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
    --map maps/P1_03.map --section P1.03

# 4. press F5: the first-person view loads the section and stands in it
```

The base map is already drawn. `maps/P1_02.map` is a room with a floor and four walls, and it is the same file as the `initial_valve.map` inside the game folder, so **File → New map** in TrenchBroom starts from that room.

The converter never writes over a section that is already there. It stops, says so, and `--overwrite` has to be typed to make it do it.

`tools/trenchbroom/README.md` has the whole thing: the names the converter reads, the units, what happens to a box, what happens to a slope, and the commands.

### The Pieces

`world/kit/` holds the pieces you drag into a room. They are scenes, so editing one edits it everywhere it is used.

| piece | what it is |
| --- | --- |
| `floor.tscn` | a flat slab. Its size is the number you type. |
| `wall.tscn` | a wall. Same. |
| `platform.tscn` | a thin slab to jump on. |
| `ramp.tscn` | a slab tilted into a slope, with a rise you type. |
| `room_shell.tscn` | a floor, four walls and optionally a ceiling, all from one size. |
| `section_point.tscn` | a point in the room: a gate, a checkpoint, a wind volume, a hazard, a filament anchor, a parcel, a spawn, a split marker. |

The geometry is made from the numbers when the piece loads, both in the editor and in the game. Change the size in the Inspector and the mesh and collision follow. There is no mesh file to open and no modelling tool in the loop.

### The Points

A point is a thing the designer places and names, and its **kind** decides which properties the Inspector shows; a gate never asks you about the wind strength.

The kinds are: section trigger, regulation gate, checkpoint wind volume, hazard volume, filament anchor, parcel, spawn and split marker.

The **section trigger** is the one that matters. Every section has exactly one, named `SectionTrigger`, and it carries the section id and the three markers — where the player starts, where the player ends, where the speedrun split goes.

### Making a Section

1. Open the editor. The **level tools** panel is at the bottom, next to output.
2. Type the section id, `2.01` for example.
3. Press **create section scene**. The scene is made in the right folder with the right ids — a room, a trigger, the checkpoints, the split marker and the gates the schedule asks for it — and it opens in front of you.
4. Lay the room out: drag the pieces in, type their sizes, move them.
5. Place the points, naming each one after the id it has in the data.
6. Press **export section data** in the Inspector of the section root, or press **export sections** in the dock.

The example section `data/sections/cP1/sP1_02.tscn` is laid out like this.

### Two Rules That Protect Your Work

**A scene that is already there is never written over.** Pressing **create section scene** on a section you have already made opens it instead of replacing it. The builder refuses to write over a file that exists, and the test suite checks that it does.

**Renaming a section is one button.** The name, the difficulty and the par time live in the section root, and the campaign index has them too, so the two have to agree. Change the name in the Inspector, press **update the index** in the dock, and the index hears about it. You never open the JSON by hand.

### What the JSON Is For

The game loads the scene. The JSON beside it, `sP1_02.json`, is the mirror — the same points and the same gate timings, written down. The tests and the outside tools read them without opening Godot.

The build checks the mirror against the scene. If you move a gate and forget to export, the build fails and says so. That is the whole point of it.

### The Commands

```bash
godot --headless --path . --script res://tools/export_sections.gd -- --export
godot --headless --path . --script res://tools/export_sections.gd -- --check
```

CI runs the check, and you do not have to remember either command, because the dock does the same thing.

### What the Exporter Complains About

- A point with no name.
- Two points with the same name.
- A point that says it belongs to another section.
- A section with no trigger, or with two.
- A trigger that is not called `SectionTrigger`.
- A start, an end or a split that points at nothing in the section.
- A gate the schedule does not know about.
- A gate in the schedule that is not in the scene.
- A scene that calls itself something the campaign index does not agree with.

## Phase Three: The UI Kit

The look lives in one file and the pieces are scenes you drag in. Both went out with the interface. `docs/architecture.md` has the shape of it, and `docs/VISUAL_WORKFLOW.md` has how to put it back.

### The Styles

`ui/theme/windshear_theme.tres` is where every colour, border and font size lives. A control picks a style in the Inspector, under **theme**, **type variation**:

| style | what it is for |
| --- | --- |
| `WsTitle` | the big name of a screen |
| `WsHeading` | the blue heading of a panel |
| `WsCaption` | the small grey text |
| `WsValue` | the number on the right of a row |
| `WsPanel` | a panel with a brighter edge |

A control that carries its own colour instead of a style puts the look in two places, and changing it means opening every screen.

### The Pieces

`ui/kit/` holds the pieces you drag into a screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

To add a row to a panel, right-click the instance in the scene tree, turn on **editable children**, and drop your rows into the **content** box.

### The Rules That Keep It Sharp

- The buffer is 480 by 270. Nothing may be wider or taller than that.
- The font sizes are 8, 9, 10, 11, 12 and 30. A new one is a decision, and the suite checks.
- A button has a focus style, so a controller player can see what is selected. That is why `focus` is in the theme.
- A pause menu is a `PROCESS_MODE_ALWAYS` canvas layer, and the HUD is `PROCESS_MODE_PAUSABLE`. That is the whole trick to pausing.
- The theme is yours. Change a colour there and every screen follows.

## Phase Four: Playing Your Own Section

This is built too. The section you made in the editor is a scene the game loads, so you can stand in it without anybody writing a line of code.

Open `data/sections/cP1/sP1_02.tscn` and press **F6**. The section id is a number in the Inspector: change it, press **F6** again, and you are in another section. It is the same loop as the movement — change one thing, run it, look at it.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `R` | back to the start checkpoint |
| `F1` or `H` | the controls, on screen |

The player starts at the **start checkpoint** of the section, so that checkpoint is where the feet go. Put it where you want the player to begin; if it is in the wrong place, you see it immediately.

The HUD is a dot in the middle of the screen. The line at the top with the section, speed and peak is not built yet.

### How the Section Gets There

`WsSections` is an autoload. It reads `data/sections/index.json`, finds the scene the id belongs to, loads it and holds it. The **section trigger** in the scene registers itself with the manager when it enters the tree, and the manager checks that the three markers point at points that exist. If one of them does not, the manager says so in the output.

That check is the same one the exporter makes, because a section that cannot be finished should never reach the screen.

### Not Here Yet

The hazards are volumes. The filament throws. The story beats play. The sections are made and loaded, the player stands in them, and the gates open and close on the schedule. The run clock does not start yet, and the HUD is a dot, so the objective is not on screen. The rest is the next phase.

## Phase Five: Playing the Game

This is the part where the thing you made becomes a game.

There is no menu yet. **F5** goes into the first-person view, which loads the section named in the view's `section_id`, drops the player at that section's start checkpoint, and waits. The end checkpoint is a marker for now, so nothing notices the player reaching it, and the run clock never starts. Those two are the next pieces of work.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `R` | back to the start checkpoint |
| `Esc` | give the mouse back |

### The Objective

The section root has an **objective** box in the Inspector. Whatever you write there is what the HUD will show in capitals under the section name when the HUD is built. Leave it empty and it says **REACH THE EXIT**.

It is your own words. The objective is not in the campaign index, and nobody edits it but you.

### The Gates

A regulation gate is a point in the room with a width and a height. When the section loads, the gate grows a barrier — a glowing slab four metres wide, three tall by default — standing on the point.

The schedule says when it opens. A gate that does not cycle is open or closed for the whole run, while a gate that cycles moves through its windows on the run clock, so it keeps its rhythm from one section to the next.

The gate is a wall while it is closed, and nothing at all while it is open.

Two things to know:

- The point says where the gate **meets the floor**, and the barrier grows upwards from there.
- The gate turns on its point's rotation. The width runs along the local X axis, so a gate across a corridor running north to south is turned a quarter turn.

The editor draws the barrier, so you can see the gate you are placing and size it. The drawing is the editor's copy only; the game makes its own when the section loads, and neither is ever saved into the scene file.

If you add a gate by hand, the schedule has to have an entry for it, or the build fails and says so. The gates the builder makes for you are already in the schedule.

### The Next Section

The campaign is three hundred sections long, and the run walks into the next one. You have written the game so it keeps playing as you build. When there is nothing left, the run ends.

## Yours and Mine

**Yours:** everything in `world/` and `assets/` — the movement feel, the layout of the maps, the look of the UI and the art.

**Mine:** the code under `addons/windshear/`, the generators under `tools/`, the tests, and every document in `docs/`.

**Neither, without asking:** `addons/windshear/core/ws_tuning.gd` holds every documented movement number, and `tests/test_tuning.gd` pins them against `TECH_SPEC.md` §3. The overrides are how you move a number; I am how a number becomes canon.

The kit scenes under `world/kit/` are yours. Change a default size in `floor.tscn` and every floor in the game changes with it, because nothing in the build overwrites them.

The maps under `maps/` are yours. The converter reads them and never writes over a section that is already there.

`assets/icon.svg` and `assets/icon.png` are your own art and they are finished. Nothing regenerates them.

## If Something Breaks

Tell me what you did and what you saw. I will not touch your scenes, or any scene you have not opened. If a change of mine breaks your work, that is my bug: I fix it, not you.
