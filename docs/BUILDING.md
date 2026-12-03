# building WindShear

you build the game. I keep the documents and the plumbing. this is how the
split works, what you do, and what I do.

> **state of this page.** it describes the stage-one build. the game content
> it names — the menu, the HUD, the rooms and the test maps — has been
> removed, and the project is a clean base. `START_HERE.md` says where the
> project is now.

## the split

| you | I |
| --- | --- |
| movement feel: drag a slider and feel it change | the code that makes the slider live, and the constants underneath it |
| maps: draw the base in TrenchBroom, place the points | the kit of reusable pieces, the converter, the exporter, the data checks |
| UI: place and style the controls | the theme, the screens, the wiring behind them |
| art, by hand | the documents that describe it |
| deciding what a number should be | writing that number into the code and into the spec |

the point of the split is that the asking should be about taste and not about
plumbing. if you have to ask me how to move a slider, the plumbing is wrong
and I fix the plumbing.

## the loop

1. open the editor.
2. make one change.
3. run it and look at it.
4. keep it, undo it, or write down what you want instead.
5. tell me what you did in one sentence. I write it into the documents and
   update everything that has to agree with it.

## phase one: the movement

the movement is back and it is wired to the first-person view. press **F5**.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `Esc` | give the mouse back |

the mouse still turns the camera when it is over the room. it does not turn the
camera when it is over a panel, because the panel takes the clicks.

### the knobs

the canonical numbers live in `addons/windshear/core/ws_tuning.gd`, and
`addons/windshear/core/ws_tweak.gd` is the table of live overrides on top of
them.

| group | knobs |
| --- | --- |
| ground | run speed, ground accel, ground decel |
| air | air accel, air cap, gravity |
| jump | jump velocity, jump cut, coyote, jump buffer |
| slide | slide time, slide friction, slide needs |
| wall-jump | wall window, wall boost, wall chain, wall chain life, speed ceiling |

### what the jump feels like

the jump hangs for 0.8 s and reaches about 3.45 m. at the run speed it clears
about 11.2 m of ground, and holding a direction in the air moves the line about
2.5 m across.

to see those numbers again after a change:

```bash
godot --headless --path . --script res://tools/measure_jump.gd
```

### two of them talk to each other

the **speed ceiling** is the top of the wall-jump chain: the run speed plus the
boosts, and 16.4 m/s with the shipped numbers. the limit the controller
actually enforces is the higher of that ceiling and the run speed plus a full
chain, so if you raise the run speed the chain still means something and the
technique still cannot be farmed. if you want a wall-jump chain that goes faster
than the ceiling, move both knobs.

### saving what you found

the override profile lives in the user data folder, outside the repository:

```text
~/.local/share/godot/app_userdata/WindShear/movement_workbench.json
```

it is outside on purpose. the headless test suite always runs on the documented
numbers, even if you have a saved profile, because only the workbench loads it.

a tuned number is not canon until somebody writes it into the code and the
spec, and that is a decision instead of a side effect.

## phase two: the map kit

this is built. a section is made in the editor, without touching a script.

### drawing the base in TrenchBroom

the base of a section, the floor, the walls, the platforms, the slopes and the
points, is drawn in **TrenchBroom**, which is the modern Hammer. it has the 2D
grid and the 3D view side by side, and it writes a text `.map` file, so the map
can be read by a program, checked by a test and reviewed in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. the
textures, the screens, the GUI and the story all stay in Godot.

it is installed at `~/Applications/TrenchBroom.AppImage`, and the WindShear
game is installed beside it:

```bash
mkdir -p ~/.TrenchBroom/games
cp -r tools/trenchbroom/game/WindShear ~/.TrenchBroom/games/
```

`~/.TrenchBroom` is TrenchBroom's user data folder on Linux, and `games` inside
it is where it keeps the user's own games.

after that, **file → new map** offers **WindShear**, and the entities come out
of a list instead of being typed.

the loop is four steps:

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

the base map is already drawn: `maps/P1_02.map` is a room with a floor and four
walls, and it is the same file as the `initial_valve.map` inside the game
folder, so **file → new map** in TrenchBroom starts from that room.

the converter never writes over a section that is already there. it stops and
says so, and `--overwrite` has to be typed to make it do it.

`tools/trenchbroom/README.md` has the whole thing: the names the converter
reads, the units, what happens to a box and what happens to a slope, and the
commands.

### the pieces

`world/kit/` holds the pieces you drag into a room. they are scenes, so editing
one edits it everywhere it is used.

| piece | what it is |
| --- | --- |
| `floor.tscn` | a flat slab. its size is the number you type. |
| `wall.tscn` | a wall. same. |
| `platform.tscn` | a thin slab to jump on. |
| `ramp.tscn` | a slab tilted into a slope, with a rise you type. |
| `room_shell.tscn` | a floor, four walls and optionally a ceiling, all from one size. |
| `section_point.tscn` | a point in the room: a gate, a checkpoint, a wind volume, a hazard, a filament anchor, a parcel, a spawn, a split marker. |

the geometry is made from the numbers when the piece loads, in the editor and
in the game. change the size in the Inspector and the mesh and the collision
follow. there is no mesh file to open and no modelling tool in the loop.

### the points

a point is a thing the designer places and names. its **kind** decides which
properties the Inspector shows, so a gate never asks you about the wind
strength.

the kinds are: section trigger, regulation gate, checkpoint, wind volume,
hazard volume, filament anchor, parcel, spawn and split marker.

the **section trigger** is the one that matters. every section has exactly one,
named `SectionTrigger`, and it carries the section id and the three markers:
where the player starts, where the player ends and where the speedrun split
goes.

### making a section

1. open the editor. the **level tools** panel is at the bottom, next to output.
2. type the section id, `2.01` for example.
3. press **create section scene**. the scene is made in the right folder with
   the right ids, a room, a trigger, the checkpoints, the split marker and the
   gates the schedule asks for, and it opens in front of you.
4. lay the room out. drag the pieces in, type their sizes, move them.
5. place the points. name each one after the id it has in the data.
6. press **export section data** in the Inspector of the section root, or press
   **export sections** in the dock.

the example section `data/sections/cP1/sP1_02.tscn` is laid out like this.

### two rules that protect your work

**a scene that is already there is never written over.** Pressing **create
section scene** on a section you have already made opens it instead of
replacing it. the builder refuses to write over a file that exists, and the
test suite checks that it does.

**renaming a section is one button.** the name, the difficulty and the par time
live in the section root and in the campaign index, and the two have to agree.
change the name in the Inspector, press **update the index** in the dock, and
the index hears about it. you never open the JSON by hand.

### what the JSON is for

the game loads the scene. the JSON beside it, `sP1_02.json`, is the mirror:
the same points and the same gate timings, written down so the tests and the
outside tools can read them without opening Godot.

the build checks the mirror against the scene. if you move a gate and forget to
export, the build fails and says so. that is the whole point of it.

### the commands

```bash
godot --headless --path . --script res://tools/export_sections.gd -- --export
godot --headless --path . --script res://tools/export_sections.gd -- --check
```

CI runs the check. you do not have to remember either command, because the dock
does the same thing.

### what the exporter complains about

- a point with no name
- two points with the same name
- a point that says it belongs to another section
- a section with no trigger, or with two
- a trigger that is not called `SectionTrigger`
- a start, an end or a split that points at nothing in the section
- a gate the schedule does not know about
- a gate in the schedule that is not in the scene
- a scene that calls itself something the campaign index does not agree with

## phase three: the UI kit

the look lives in one file and the pieces are scenes you drag in. both went out
with the interface. `docs/architecture.md` has the shape of it and
`docs/VISUAL_WORKFLOW.md` has how to put it back.

### the styles

`ui/theme/windshear_theme.tres` is where every colour, border and font size
lives. a control picks a style in the Inspector, under **theme**, **type
variation**:

| style | what it is for |
| --- | --- |
| `WsTitle` | the big name of a screen |
| `WsHeading` | the blue heading of a panel |
| `WsCaption` | the small grey text |
| `WsValue` | the number on the right of a row |
| `WsPanel` | a panel with a brighter edge |

if a control carries its own colour instead of a style, the look is in two
places and changing it means opening every screen.

### the pieces

`ui/kit/` holds the pieces you drag into a screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

to add a row to a panel, right-click the instance in the scene tree and turn on
**editable children**, then drop your rows into the **content** box.

### the rules that keep it sharp

- the buffer is 480 by 270. nothing may be wider or taller than that.
- the font sizes are 8, 9, 10, 11, 12 and 30. a new one is a decision, and the
  suite checks.
- a button has a focus style, so a controller player can see what is selected.
  that is why `focus` is in the theme.
- a pause menu is a `PROCESS_MODE_ALWAYS` canvas layer, and the HUD is
  `PROCESS_MODE_PAUSABLE`. that is the whole trick to pausing.
- the theme is yours. change a colour there and every screen follows.

## phase four: playing your own section

this is built too. the section you made in the editor is a scene the game
loads, so you can stand in it without anybody writing a line of code.

open `data/sections/cP1/sP1_02.tscn` and press **F6**. the section id is a
number in the Inspector. change it, press **F6** again, and you are in another
section. it is the same loop as the movement: change one thing, run it, look at
it.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `R` | back to the start checkpoint |
| `F1` or `H` | the controls, on screen |

the player starts at the **start checkpoint** of the section. that checkpoint
is where the feet go, so put it where you want the player to begin. if it is in
the wrong place, you see it immediately.

the HUD is a dot in the middle of the screen. the line at the top with the
section, the speed and the peak is not built yet.

### how the section gets there

`WsSections` is an autoload. it reads `data/sections/index.json`, finds the
scene the id belongs to, loads it and holds it. the **section trigger** in the
scene registers itself with the manager when it enters the tree, and the
manager checks that the three markers point at points that exist. if one of
them does not, the manager says so in the output.

that check is the same one the exporter makes. a section that cannot be
finished never reaches the screen.

### what is not here yet

the hazards are volumes, the filament throws, and the story beats play. the
sections are made and loaded and the player stands in them, the gates open and
close on the schedule. the run clock does not start yet and the HUD is a dot,
so the objective is not on screen. the rest is the next phase.

## phase five: playing the game

this is the part where the thing you made becomes a game.

there is no menu yet. **F5** goes into the first-person view, it loads the
section named in the view's `section_id`, it drops the player at that section's
start checkpoint, and it waits. the end checkpoint is a marker for now: there
is nothing that notices the player reaching it, and the run clock never starts.
those two are the next pieces of work.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `R` | back to the start checkpoint |
| `Esc` | give the mouse back |

### the objective

the section root has an **objective** box in the Inspector. whatever you write
there is what the HUD will show, in capitals, under the section name, when the
HUD is built. leave it empty and it says **REACH THE EXIT**.

it is your own words. the objective is not in the campaign index and nobody
edits it but you.

### the gates

a regulation gate is a point in the room with a width and a height. when the
section loads, the gate grows a barrier: a glowing slab, four metres wide and
three tall by default, standing on the point.

the schedule says when it opens. a gate that does not cycle is open or closed
for the whole run. a gate that cycles moves through its windows, and the run
clock is what it moves on, so a gate keeps its rhythm from one section to the
next.

the gate is a wall while it is closed and nothing at all while it is open.

two things to know:

- the point says where the gate **meets the floor**, and the barrier grows
  upwards from there.
- the gate turns on its point's rotation. the width runs along the local X
  axis, so a gate across a corridor running north to south is turned a quarter
  turn.

the editor draws the barrier, so you can see the gate you are placing and size
it. the drawing is the editor's copy only. the game makes its own when the
section loads, and neither is ever saved into the scene file.

if you add a gate by hand, the schedule has to have an entry for it or the build
fails and says so. the gates the builder makes for you are already in the
schedule.

### the next section

the campaign is three hundred sections long. the run walks into the next one
**you have written**, so the game keeps playing as you build. when there is
nothing left, the run ends.

## what is yours and what is mine

**yours:** everything in `world/` and `assets/`, the movement feel, the layout
of the maps, the look of the UI, and the art.

**mine:** the code under `addons/windshear/`, the generators under `tools/`, the
tests, and every document in `docs/`.

**neither, without asking:** `addons/windshear/core/ws_tuning.gd` holds every
documented movement number and `tests/test_tuning.gd` pins them against
`TECH_SPEC.md` §3. the overrides are how you move a number. I am how a number
becomes canon.

the kit scenes under `world/kit/` are yours. change a default size in
`floor.tscn` and every floor in the game changes with it. nothing in the build
overwrites them.

the maps under `maps/` are yours. the converter reads them and never writes over
a section that is already there.

`assets/icon.svg` and `assets/icon.png` are your own art and they are finished.
nothing regenerates them.

## if something breaks

tell me what you did and what you saw. I will not touch your scenes and scenes
you have not opened. if a change of mine breaks your work, that is my bug and I
fix it, not you.
