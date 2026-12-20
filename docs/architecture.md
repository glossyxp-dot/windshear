# WindShear: architecture

the codebase, n the reasons behind its shape

> it describes the stage-one build teh game content it names has been removed
 it names the menu, the HUD, the rooms n the test maps the project is a
 clean base `START_HERE.md` says where the project is now :D

the game code is a small addon with no dependencies outside
`addons/windshear/` everything else is data, tooling or documentation a test
keeps code from leaking into the data side


## 1. the shape

```
windshear/
  project.godot          # engine settings and the input map
  addons/windshear/      # the game code — GPL-2.0-or-later
    core/
      ws_tuning.gd       # every movement number, in one file
      ws_game.gd         # the autoload: mode, run clock, settings
      ws_tweak.gd        # the live movement overrides
    movement/
      lancer_controller.gd # the movement simulation
      lancer_input.gd     # one frame of input
      speed_meter.gd      # the horizontal speed in m/s
    world/
      ws_section_manager.gd # loads the section that is running
      ws_sandbox_index.gd   # the rooms that are not in the campaign
    render/
      ws_pixel_density.gd # the low-resolution buffer, in one file
      ws_surface.gd       # the surface shader and the materials built on it
      ws_surface.gdshader # what a surface is made of: colour, texture, glow
  world/                 # shared world geometry — CC-BY-SA 4.0
    kit/                 # the pieces a section is built from
    fps/                 # the first-person view: the camera, the head, the body
  data/                  # the content that Editions may swap
    cast.json             # the cast, their pronouns and their acts
    arsenal.json          # weapons, usable items, map utilities
    enemies.json          # the Concord roster
    player.json           # health, overheal, the speed thresholds
    fractures.json
    schedule.json
    sections/
    sandboxes/             # the test rigs, outside the campaign grid
    story/
  editions/              # the format community Editions use
  maps/                  # the maps drawn in TrenchBroom
  tools/                 # developer tooling
    setup_input_map.gd
    cell_budget_checker.gd
    trenchbroom/         # the map converter and the TrenchBroom game
  tests/                 # the test suite
  docs/                  # this directory
```

licensing is enforced, not left to memory runtime code under
`addons/windshear/`, `world/` n `ui/` is GPL-2.0-or-later content in
`data/` n `editions/` is CC-BY-SA 4.0, as is the shared world geometry the
code-policy test checks that every `.gd` file under `res://` carries the GPL
notice


## 2. the modules

### `core/ws_tuning.gd`

every number that defines how the game feels lives here no dependencies no
scene-tree access the file is safe to load from a worker thread :)

`TECH_SPEC.md` §3 n this file are two forms of the same document
`tests/test_tuning.gd` reads the Markdown n checks the constants against it
if either side changes alone, the build complains

### `movement/lancer_controller.gd`

this is the simulation it extends `CharacterBody3D` n has one public method
that matters:

```gdscript
func simulate(delta: float, input: LancerInput) -> void
```

everything else is private the controller does not read the clock or `Input`
it does not allocate it does not inspect the scene tree apart from the physics
queries it needs :)

that shape gives tests at teh level the game actually cares about when a
speedrunner says the coyote time is one frame short only a frame-accurate test
can settle the argument

the player node in `world/fps/fps_view.tscn` runs this script it reads the
camera yaw through one exported property, `camera_yaw_node`, which points at
teh head

### `movement/speed_meter.gd`

speed is measured in metres per second the meter keeps the current horizontal
speed n the peak since the last reset every speed number in the project uses
the same unit an engine-local number is impossible to discuss or compare :)

`tests/test_speed_meter.gd` checks the reading, the peak, the reset n the
unit string

### the camera

there is no camera rig the game is played in first person n the camera sits
on the eye at 1.7 m `world/fps/fps_head.gd` turns on a head pivot under the
body, clamps the pitch at ±80°, n wraps the yaw the camera is a child of the
head at zero offset looking up tilts the view instead of swinging it around
the body

the head reads mouse motion n the right stick the mouse is the camera, by
pixels, n it turns at 0.0022 rad per pixel the right stick is the other
route, by rate, at 3.0 rad/s at full deflection nothing on the keyboard
touches the camera a keyboard camera n a mouse camera fight over the same
view the player only ever wanted one of them the keyboard route was removed
rather than tuned :D

the mouse owns the two triggers, since it is already in the hand doing the
camera everything else is on the keyboard the gamepad follows the same split

### the input map

the `[input]` section of `project.godot` is generated by
`tools/setup_input_map.gd` never hand-edit it a handwritten input section is
a wall of `Object(InputEventKey, ...)` lines that nobody reviews the
generator fits on one screen

```text
W / S    walk forward, walk back
A / D    strafe left, strafe right
Ctrl     slide
Space    jump
Q        ledge grab
E        interact
F        filament
mouse    camera
LMB      primary fire
RMB      alt fire
```

the mouse handles the camera n both triggers it is already in the hand
pointing at the target the rest stays on the keyboard WASD is a normal
walk-around cluster movement is camera-relative, so turning the view turns the
walk :)

the generator also deletes retired actions an action that is renamed cannot
let the old name linger in `project.godot` `tests/test_input_map.gd` checks
the scheme itself it confirms the head reads the mouse n the right stick,
n no key at all an action nobody reads does not do anything

### `core/ws_game.gd` — the autoload

`project.godot` registers this as `WsGame` it owns the few values that need to
survive a scene change game mode run clock player settings

it has no `class_name`, on purpose the autoload is registered as `WsGame`,
n a global class with the same name would shadow it :)

settings are read from `user://settings.cfg` on boot they are written back
when the player leaves the settings panel or quits missing keys keep their
defaults, so a settings file from an older build still works

### `core/ws_tweak.gd` — the second autoload

`project.godot` registers this as `WsTweak` it holds the table of movement
knobs the live values u have moved off the documented ones the profile
file

the canonical numbers stay in `ws_tuning.gd`, n the test suite pins them
`WsTweak` sits on top the controller reads its numbers through it a slider
that moves changes the simulation on the next frame :D

two rules keep it honest overrides are never loaded automatically only the
workbench loads them the headless suite always runs on the documented numbers
even if somebody left a saved profile behind teh profile lives in the user
data folder, outside the repository a tuned number is not canon until somebody
writes it into teh code n the spec

### the level tools

`addons/level_tools/` is the editor side of making a section, n
`world/kit/` is teh kit itself

the kit pieces are `@tool` scripts they make their mesh n their collision
from the numbers in the Inspector the mesh n the body are **internal
children** they never appear in the scene tree they never end up in the saved
scene the scene file stays a handful of numbers :)

`world/kit/ws_kit_point.gd` is the point entity its `kind` decides which
properties the Inspector shows, through `_validate_property` the kind is
stored in the scene as a number the order of the enum is a file format a new
kind goes at the end `tests/test_level_tools.gd` pins every number

`world/kit/ws_section.gd` is the root of a section it carries the section id
if it wants to repeat them, it carries the name it carries the difficulty n
the par time the campaign index already says it has an `@export_tool_button`
the export is a button in the Inspector of the section root

`addons/level_tools/ws_section_exporter.gd` reads a section scene n writes
the data beside it it is the same code behind the editor button, the dock n
the headless run what the designer exports by hand n what CI checks cannot
drift apart :)

two decisions in it are worth knowing about

the **positions are relative to the section root**, not to the world the
section is placed in the world when it loads a position in world space would
be applied twice the point walks up its parents by hand `global_transform`
cannot be read on a scene that is not in the tree the exporter reads scenes
that are not in one

the **points are sorted by where they sit in the scene** the order the points
come out of the scene tree is not a promise a data file that reshuffles itself
every export is a file nobody reviews :)

the game loads the scene the JSON is the mirror the tests compare against a
changed scene, not exported, fails the build instead of shipping data nobody
looked at

### `tools/trenchbroom/` — the map converter

the base of a section is drawn in **TrenchBroom** it writes a text `.map`
file `tools/trenchbroom/` turns that file into the same kit nodes the editor
dock produces the two routes into a section meet at one place

the converter is four scripts n a command line :D

`ws_map_parser.gd` reads the `.map` file into plain dictionaries entities,
properties, brushes n faces it reads both shapes of face the Valve one,
with the two texture axes in brackets the standard one, with five plain
numbers it reads the Quake 2 trailing numbers so the next face is read from
the right place it decides nothing about what a map means the tests can check
what was read without a scene tree

`ws_map_geometry.gd` works out the shape of a brush a brush is a set of
planes the inside is the part behind every one of them the normal of a face
is the cross product of the two vectors they go from the first point to the
other two, taken in that order the winding of a face is corrected against the
middle of the brush a map file can write its faces either way round from the
planes come the corners the box around the brush whether it is a plain box
teh slope of a wedge which way it climbs how far it climbs how long the
climb is

`ws_map_importer.gd` turns the map into the nodes of a section it starts from
the section builder the trigger, teh checkpoints, the split marker n the
scheduled gates are already there they have the right ids the map's brushes
n points are put in on top of them the map's units are thirty-two to the
metre the floor is in z in the map n Y in Godot north is the other way
round the place of everything is turned on the way out a box becomes a block
of exactly that size a wedge becomes a ramp whose surface lies on the slope
the mapper drew anything else becomes teh box around it with a line in the
report the ids are the point the start, the end n the split have fixed ids
the trigger points at them a gate takes the id the schedule gives it
everything else is numbered in the order it appears :)

`ws_map_template.gd` writes teh starter map it is the same format the
converter reads, because TrenchBroom writes the same format

`import_map.gd` is the command line `game/WindShear/` is the game TrenchBroom
offers the configuration, the entity definitions n the map a new one starts
from the entity names in the `.fgd` n the names the importer knows are the
same list `tests/test_trenchbroom.gd` checks that they still agree

the converter never writes over a section that is already there it stops n
says so the flag that makes it write anyway has to be typed :)

### the theme and the UI kit

`ui/theme/windshear_theme.tres` is the one place the look lives it holds the
colours, the borders n the font sizes it also holds five **theme type
variations** that a control picks in the Inspector: `WsTitle`, `WsHeading`,
`WsCaption`, `WsValue` n `WsPanel`

a type variation without a base type is a style that does nothing the theme
declares the base of each one `tests/test_ui_contract.gd` checks it

the pieces in `ui/kit/` are scenes that carry no script n no colour of their
own they are there so the designer has something to drag not so the look is
decided in two places :D

`tests/test_ui_contract.gd` is the alarm it checks that every style a screen
asks for is a style the theme has every font size is one of the agreed ones a
button has a focus style, so a controller player can see what is selected the
kit fits inside 480 by 270.

### `world/ws_section_manager.gd` — the third autoload

`project.godot` registers this as `WsSections` it is the other half of the
level tools the exporter writes teh data the manager loads the scene the
designer laid out

it does two things it reads `data/sections/index.json` once n knows where
every section lives it holds the section that is running it also holds the
three marker ids the trigger handed over, together where the player starts,
where the player ends n where the speedrun split goes :)

it reads the sandbox registry as well a test room is loaded teh same way a
section is a sandbox is not in the campaign order it never sits between two
sections of it

teh handshake is one line `world/kit/ws_kit_point.gd` registers itself with
the manager when it enters the tree it does that only if it is the section
trigger the manager then checks the id is in the index the three markers have
to point at points that exist in the same section a section that loads but
cannot be finished is refused it says which marker is the one that points at
nothing

the check is deliberately the same one the exporter makes the exporter
refuses to write the data the manager refuses to run it two doors, one rule :)

the manager is a plain `Node` n it holds the section as a child the section
is therefore in the same world as the player the collision works n the
checkpoints are in world space

### `world/ws_schedule.gd` and `world/ws_gate_service.gd`

`data/schedule.json` says when every regulation gate in the campaign is open
n when it is closed `ws_schedule.gd` reads it n answers one question what
state is this gate in on this frame of the global clock the functions are pure
n static a replay has to get the same answer on every machine

the rules are the ones the schedule file writes down a gate that cycles works
out where it is in its cycle `local_frame = (global_frame +
phase_offset_frames) mod cycle_period_frames` then it looks taht frame up in
its windows a gate that does not cycle uses its windows as they are a window
is `start_frame` inclusive n `end_frame` exclusive a null `end_frame` is
unbounded a frame no window covers is closed :)

the global clock is teh run clock in `WsGame` a cycling gate keeps its rhythm
from one section to the next

`ws_gate_service.gd` is the part that touches the world when a section loads,
it finds every regulation gate point in it it gives each one a barrier a mesh
n a static body, as internal children of the point the saved scene stays a
handful of numbers the designer never has a mesh to clean up a closed gate
has its collision on n its barrier visible an open gate has both off

teh manager owns the service the manager owns the running section it updates
the gates every physics frame against the global clock :D


## 3. the data

I keep tabular data in tables

| file | what it holds |
| --- | --- |
| `data/cast.json` | the cast: pronouns, acts, and who is allowed to speak |
| `data/arsenal.json` | weapons, usable items and map-built utilities |
| `data/enemies.json` | the Concord roster, with health, damage and drops |
| `data/player.json` | health, overheal and the speed thresholds the sensors read |
| `data/fractures.json` | the twelve Fractures, with stable ids and their legality flags |
| `data/schedule.json` | the Concord gate and regulation schedules, per section |
| `data/sections/index.json` | the 25 × 12 section index, with difficulty and par times |
| `data/sandboxes/index.json` | the sandbox rooms, with their own ids outside the campaign grid |
| `data/story/dialogue/en.json` | the dialogue |
| `data/story/beats/*.beat.json` | the story beats, AMBIENT and MAJOR |
| `data/story/endings.json` | the endings table |

JSON cannot hold comments each file carries a `_meta` block wiht its SPDX
identifier n schema version the schemas live beside the data in
`data/story/README.md` n `data/sections/README.md`

`TECH_SPEC.md` §6 describes the Fracture policy **a shipped Fracture is never
removed or altered, only added.** a route recorded against version 1 of a
Fracture still has to work the Fracture has to keep behaving the same way :)

`tests/test_world_data.gd` reads all five files n checks that they still
describe the same world 300 sections numbered P1.01 to 20.12. a gate schedule
covering every one twelve Fractures beats n endings that point at ids which
exist it gathers the problems into one failure message instead of filling the
log with near-identical lines

the prequel chapters are keyed `P1` to `P5` their sections look like `P3.07`
the grid therefore has two kinds of chapter key JSON uses a string for the
prequel n a number for the present day the test normalises both before
comparing them

### the canon layer

four more files sit beside the world data `data/cast.json`,
`data/arsenal.json`, `data/enemies.json` n `data/player.json` between them
they hold the characters n their pronouns the weapons, items n map
utilities the enemy roster the player's health n speed thresholds :)

`tests/test_canon.gd` reads those files, the dialogue file n
`GAME_DESIGN.md`, then checks that they agree every speaker must be in the
cast Lancer is teh only pronounless character, n Lancer never speaks Ilsa
Renn says nothing in teh prequel weapons must be available in the acts where
they belong the main-game threat must never turn up in a Fracture Year
chapter the sprint speed must match `ws_tuning.gd` the base wall-jump ceiling
of 16.4 m/s must match it too so must the Fracture ceiling of 18.0 m/s every
weapon, enemy, item n character in the data must be named in the design
document

canon is data, n the prose is a copy of it when the two disagree, the build
fails rather than the argument

### Editions

an Edition is a directory containing an `edition.json`, with optional `story/`
n `assets/` overrides it is data only no code teh format is documented in
`editions/README.md`

the official index refuses to list an Edition unless it declares an open
licence it points at its source locally installed Editions always load the
index curates the game does not block


## 4. the pixel density

the look of WindShear is a **low pixel density** the picture is drawn into a
480×270 buffer n blown up with nearest-neighbour filtering every pixel of
the game is a big square block

that is the whole effect it is not an emulation of a 1990s console there is
no vertex wobble, no swimming texture, no five-bit colour n no dither the
shader is a plain lit surface, n the chunkiness comes from the buffer :)

### where the density lives

`addons/windshear/render/ws_pixel_density.gd` (`WsPixelDensity`) holds the
numbers: 480 by 270, blown up twice into a 960 by 540 window `TECH_SPEC.md`
§1 locks them, n `tests/test_surface.gd` asserts the same values against the
project's own display settings

the class also pins the window at boot, in `WsGame._ready()`:

```gdscript
window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
window.content_scale_size = Vector2i(480, 270)
```

a project setting can be rewritten by an editor that does not know what it
means this project has lost `stretch/aspect = keep` that way before the
density is a fact of the game, so the game says it itself :)

### the surface shader

`addons/windshear/render/ws_surface.gdshader` says what a surface is made of a
colour an optional texture an optional glow a plain diffuse response to the
light in the room it has **no vertex stage at all** n reads no global
uniform

the shader used to emulate a PlayStation as well that is gone the reasons
are worth keeping:

- **the vertex snapping bent the walls.** snapping a vertex to the 480×270 grid
 means dividing the clip-space position by `w` a vertex behind the camera has
 a negative `w` dividing by it turns the position inside out the triangle it
 belongs to is stretched across the screen the walls leaned n the sky was
 covered such a vertex is cut away by the rasteriser anyway the snapping was
 also a flicker a whole triangle moved a whole pixel every time the view
 moved by a hair
- **the colour depth threw the dark away.** five bits per channel is thirty-two
 steps, counted in the perceptual space counting them in the linear space
 pushed a dark material onto the first step a wall that faced away from the
 sun vanished into the sky

both were the fault of the emulation, not of the low resolution with the
emulation gone, neither can happen nothing is left to snap the vertices
nothing is left to count the steps

### the room has two lights

the view (`world/fps/fps_view.tscn`) owns the light of a section every section
is lit the same way, without the mapper having to think about it

the **sun** is a `DirectionalLight3D` — rotation `(-55, -30, 0)`, energy 3.5,
shadows on, shadow distance 60 m it is the key light, n the only one that
makes a shape :D

the **fill light** is teh ambient light of the `Environment` node a colour of
its own (`0.75, 0.8, 0.95`) at energy 1.5, in
`assets/environments/section_light.tres` the sun lights the faces that point
at it n nothing else without a fill light every surface turned away from the
sun is pure black against a dark sky, that is a missing wall

### the mapmaking materials

the four materials the sections are made of — `surface`, `deep`, `charcoal` n
`glow` — are `ShaderMaterial` files in `assets/materials/` they are loaded
through `material_override` so the Inspector can find them they use the
surface shader n nothing else


## 5. determinism

three rules hold the simulation still, n the test suite enforces all of them :)

physics runs at a fixed 60 Hz, with `physics_ticks_per_second = 60` n
`max_physics_steps_per_frame = 4` we also set `physics_jitter_fix = 0.0`
Godot's default jitter fix nudges the timestep so physics lines up with the
frame rate that is helpful for a smooth game it is wrong for a game whose
runs get compared frame by frame

gameplay cannot use global random numbers section randomness comes from
`WsGame.rng_for_section(section_id)` it seeds a `RandomNumberGenerator` with
an FNV-1a hash of the section id the hash is written out by hand rather than
using the engine's string hashing that keeps it independent of engine
internals n identical across builds n platforms

the code-policy test scans `addons/windshear/`, `world/` n `ui/` for `randf()`,
`randi()`, `randf_range()`, `randi_range()`, `randfn()` n `randomize()` it
strips comments first, so a sentence in a docstring cannot trigger it :)


## 6. camera-relative movement

gameplay happens on teh X/z ground plane, with Y for height the controller
turns WASD into a world direction using the camera yaw `W` walks along the
camera's facing, `S` walks back, n `A` / `D` strafe across it the input
record carries the yaw `simulate()` stays a pure function n the replay
harness does not need a scene tree

architecture is authored at full depth foreground occluders, the walkable
ground, mid-ground, the city shell n the skybox any wall can arm a
wall-jump the player can hit one from any direction

the movement suite checks the camera-relative directions the characterization
suite checks that depth stays finite no wall normal breaks the speed ceiling :D


## 7. the tools

| tool | what it does |
| --- | --- |
| `tools/setup_input_map.gd` | writes the `[input]` section of `project.godot` |
| `tools/cell_budget_checker.gd` | walks the project and reports the per-cell size against the budget |
| `tools/export_sections.gd` | writes the section data from the section scenes, or checks it |
| `addons/level_tools/` | the editor dock that does the same three things by hand |

the input map is generated the handwritten form is a wall of
`Object(InputEventKey, ...)` lines nobody can review that the tool preserves
every other setting n comment in `project.godot` it replaces only the
section it owns

```bash
godot --headless --path . --script res://tools/setup_input_map.gd
```

it has to call `ProjectSettings.save()` so Godot will serialise the input
events that rewrites the whole file n drops any setting equal to an engine
default so the tool reads the original text first it saves then it splices
the new `[input]` section back into the original run it twice n the file
comes out byte-identical


## 8. deliberate, and it looks wrong

the test runner is a scene, not a script a `--script` main loop does not
register the autoload singletons as global identifiers `WsGame` will not
compile there see `docs/testing.md` §5.

the autoload has no `class_name` a global class with the same name would
shadow it

scripts `preload` their dependencies instead of using global class names the
global class cache lives in `.godot/`, which is not in the repository a fresh
clone has no class names until the project has been imported once

the controller's `simulate()` is called explicitly the physics callback does
not call it because the tests call it directly both paths need to be the same
path :)

the greybox materials are files in `assets/materials/` they are
`ShaderMaterial` resources using the surface shader they are loaded through
`material_override` so the Inspector can find them a material buried inline in
a scene cannot be edited once n reused the test suite rejects one
