# WindShear: Architecture

It is evident that the codebase and the reasons behind its shape both matter. Here is the shape.

The game code is a small addon with no dependencies outside `addons/windshear/`. Everything else is data, tooling or documentation, and a test keeps code from leaking into the data side.

```
windshear/.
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
    cast.json             # the cast: pronouns, acts, and who is allowed to speak
    arsenal.json          # weapons, usable items and map-built utilities
    enemies.json          # the Concord roster
    player.json           # health, overheal, the speed thresholds
    fractures.json.
    schedule.json.
    sections/
    sandboxes/             # the test rigs, outside the campaign grid
    story/
  editions/              # the format community Editions use
  maps/                  # the maps drawn in TrenchBroom
  tools/                 # developer tooling
    setup_input_map.gd.
    cell_budget_checker.gd.
    trenchbroom/         # the map converter and the TrenchBroom game
  tests/                 # the test suite
  docs/                  # this directory
```

Licensing is enforced, not left to memory. Runtime code under `addons/windshear/`, `world/` and `ui/` is GPL-2.0-or-later. Content in `data/` and `editions/` is CC-BY-SA 4.0, as is the shared world geometry. The code-policy test checks that every `.gd` file under `res://` carries the GPL notice.

## 1. The Modules

### `core/ws_tuning.gd`

Every number that defines how the game feels lives here, with no dependencies and no scene-tree access. The file is safe to load from a worker thread.

`TECH_SPEC.md` §3 and this file are two forms of the same document. `tests/test_tuning.gd` reads the Markdown and checks the constants against it, so if either side changes alone, the build complains.

### `movement/lancer_controller.gd`

This is the simulation. It extends `CharacterBody3D` and has one public method that matters:

```gdscript
func simulate(delta: float, input: LancerInput) -> void
```

Everything else is private. The controller does not read the clock or `Input`, does not allocate, and does not inspect the scene tree apart from the physics queries it needs.

That shape gives tests at the level the game actually cares about. When a speedrunner says the coyote time is one frame short, only a frame-accurate test can settle the argument.

The player node in `world/fps/fps_view.tscn` runs this script. It reads the camera yaw through one exported property, `camera_yaw_node`, which points at the head.

### `movement/speed_meter.gd`

Speed is measured in metres per second. The meter keeps the current horizontal speed and the peak since the last reset, and every speed number in the project uses the same unit, because an engine-local number is impossible to discuss or compare.

`tests/test_speed_meter.gd` checks the reading, the peak, the reset and the unit string.

### The Camera

There is no camera rig. The game is played in first person and the camera sits on the eye at 1.7 m. `world/fps/fps_head.gd` turns on a head pivot under the body, clamps the pitch at ±80°, and wraps the yaw. The camera is a child of the head at zero offset, so looking up tilts the view instead of swinging it around the body.

The head reads mouse motion and the right stick. The mouse is the camera by pixels, and it turns at 0.0022 rad per pixel. The right stick is the other route, by rate, at 3.0 rad/s at full deflection. Nothing on the keyboard touches the camera: a keyboard camera and a mouse camera fight over the same view, the player only ever wanted one of them, and so the keyboard route was removed rather than tuned.

The mouse owns the two triggers, since it is already in the hand doing the camera. Everything else is on the keyboard, and the gamepad follows the same split.

### The Input Map

The `[input]` section of `project.godot` is generated by `tools/setup_input_map.gd`. Never hand-edit it. A handwritten input section is a wall of `Object(InputEventKey, ...)` lines that nobody reviews, while the generator fits on one screen.

```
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

The mouse handles the camera and both triggers. It is already in your hand, pointing at the target, and the rest stays on the keyboard. WASD is a normal walk-around cluster, and movement is camera-relative, so turning the view turns the walk.

The generator also deletes retired actions, so an action that is renamed cannot let the old name linger in `project.godot`. `tests/test_input_map.gd` checks the scheme itself: it confirms the head reads the mouse and the right stick and no key at all, and that an action nobody reads does not do anything.

### `core/ws_game.gd` — The Autoload

`project.godot` registers this as `WsGame`. It owns the few values that need to survive a scene change: game mode, run clock, player settings.

It has no `class_name`, on purpose. The autoload is registered as `WsGame`, and a global class with the same name would shadow it.

Settings are read from `user://settings.cfg` on boot and written back when the player leaves the settings panel or quits. Missing keys keep their defaults, so a settings file from an older build still works.

### `core/ws_tweak.gd` — The Second Autoload

`project.godot` registers this as `WsTweak`. It holds the table of movement knobs — the live values you have moved off the documented ones — and the profile file.

The canonical numbers stay in `ws_tuning.gd` and the test suite pins them, while `WsTweak` sits on top and the controller reads its numbers through it. A slider that moves changes the simulation on the next frame.

Two rules keep it honest. Overrides are never loaded automatically; only the workbench loads them. And the headless suite always runs on the documented numbers, even if somebody left a saved profile behind. The profile lives in the user data folder, outside the repository, because a tuned number is not canon until somebody writes it into the code and the spec.

### The Level Tools

`addons/level_tools/` is the editor side of making a section, and `world/kit/` is the kit itself.

The kit pieces are `@tool` scripts. They make their mesh and their collision from the numbers in the Inspector, and the mesh and the body are **internal children**: they never appear in the scene tree and they never end up in the saved scene. The scene file stays a handful of numbers.

`world/kit/ws_kit_point.gd` is the point entity. Its `kind` decides which properties the Inspector shows, through `_validate_property`. The kind is stored in the scene as a number, so the order of the enum is a file format: a new kind goes at the end, and `tests/test_level_tools.gd` pins every number.

`world/kit/ws_section.gd` is the root of a section. It carries the section id. If it wants to repeat them, it carries the name, the difficulty and the par time, since the campaign index already says it has an `@export_tool_button`. The export is a button in the Inspector of the section root.

`addons/level_tools/ws_section_exporter.gd` reads a section scene and writes the data beside it. It is the same code behind the editor button, the dock and the headless run, so what the designer exports by hand and what CI checks cannot drift apart.

Two decisions in it are worth knowing about.

The **positions are relative to the section root**, not to the world. The section is placed in the world when it loads, and a position in world space would be applied twice. The point walks up its parents by hand because `global_transform` cannot be read on a scene that is not in the tree, and the exporter reads scenes that are not in one.

The **points are sorted by where they sit in the scene**. The order points come out of the scene tree is not a promise, and a data file that reshuffles itself every export is a file nobody reviews.

The game loads the scene, and the JSON is the mirror the tests compare against. A changed scene that has not been exported fails the build instead of shipping data nobody looked at.

### `tools/trenchbroom/` — The Map Converter

The base of a section is drawn in **TrenchBroom**, which writes a text `.map` file. `tools/trenchbroom/` turns that file into the same kit nodes the editor dock produces, so the two routes into a section meet at one place.

The converter is four scripts and a command line.

`ws_map_parser.gd` reads the `.map` file into plain dictionaries — entities, properties, brushes and faces. It reads both shapes of face: the Valve one with the two texture axes in brackets, and the standard one with five plain numbers. It reads the Quake 2 trailing numbers so the next face is read from the right place. It decides nothing about what a map means, so the tests can check what was read without a scene tree.

`ws_map_geometry.gd` works out the shape of a brush. A brush is a set of planes, and the inside is the part behind every one of them. The normal of a face is the cross product of the two vectors from the first point to the other two, taken in that order, and the winding of a face is corrected against the middle of the brush. A map file can write its faces either way round, and from the planes come the corners, the box around the brush, whether it is a plain box, the slope of a wedge, which way it climbs, how far it climbs and how long the climb is.

`ws_map_importer.gd` turns the map into the nodes of a section. It starts from the section builder, so the trigger, the checkpoints, the split marker and the scheduled gates are already there with the right ids, and the map's brushes and points are put in on top of them. The map's units are thirty-two to the metre; the floor is in z in the map and Y in Godot; north is the other way round. The place of everything is turned on the way out. A box becomes a block of exactly that size, a wedge becomes a ramp whose surface lies on the slope the mapper drew, and anything else becomes the box around it with a line in the report. The ids are the point: the start, the end and the split have fixed ids, the trigger points at them, a gate takes the id the schedule gives it, and everything else is numbered in the order it appears.

`ws_map_template.gd` writes the starter map in the same format the converter reads, because TrenchBroom writes the same format.

`import_map.gd` is the command line. `game/WindShear/` is the game TrenchBroom offers — the configuration, the entity definitions and the map. A new one starts from the entity names in the `.fgd`, and the names the importer knows are the same list; `tests/test_trenchbroom.gd` checks that they still agree.

The converter never writes over a section that is already there. It stops, says so, and the flag that makes it write anyway has to be typed.

### The Theme and the UI Kit

`ui/theme/windshear_theme.tres` is the one place the look lives. It holds the colours, the borders and the font sizes, along with five **theme type variations** that a control picks in the Inspector: `WsTitle`, `WsHeading`, `WsCaption`, `WsValue` and `WsPanel`.

A type variation without a base type is a style that does nothing, so the theme declares the base of each one, and `tests/test_ui_contract.gd` checks it.

The pieces in `ui/kit/` are scenes that carry no script and no colour of their own. They exist so the designer has something to drag in, not so the look is decided in two places.

`tests/test_ui_contract.gd` is the alarm. It checks that every style a screen asks for is a style the theme has, that every font size is one of the agreed ones, that a button has a focus style so a controller player can see what is selected, and that the kit fits inside 480 by 270.

### `world/ws_section_manager.gd` — The Third Autoload

`project.godot` registers this as `WsSections`. It is the other half of the level tools: the exporter writes the data, and the manager loads the scene the designer laid out.

It does two things. It reads `data/sections/index.json` once and knows where every section lives, and it holds the section that is running along with the three marker ids the trigger handed over — the start, the end and the speedrun split.

It reads the sandbox registry as well. A test room is loaded the same way a section is, but a sandbox is not in the campaign order and never sits between two sections of it.

The handshake is one line. `world/kit/ws_kit_point.gd` registers itself with the manager when it enters the tree, but only if it is the section trigger. The manager then checks the id is in the index and that the three markers point at points that exist in the same section. A section that loads but cannot be finished is refused, and it says which marker is the one pointing at nothing.

That check is deliberately the same one the exporter makes. The exporter refuses to write the data; the manager refuses to run it. Two doors, one rule.

The manager is a plain `Node` holding the section as a child, so the section sits in the same world as the player, the collision works, and the checkpoints are in world space.

### `world/ws_schedule.gd` and `world/ws_gate_service.gd`

`data/schedule.json` says when every regulation gate in the campaign is open and when it is closed. `ws_schedule.gd` reads it and answers one question: what state is this gate in on this frame of the global clock? The functions are pure and static, because a replay has to get the same answer on every machine.

The rules are the ones the schedule file writes down. A gate that cycles works out where it is in its cycle with `local_frame = (global_frame + phase_offset_frames) mod cycle_period_frames`, then looks that frame up in its windows. A gate that does not cycle uses its windows as they are. A window is `start_frame` inclusive and `end_frame` exclusive; a null `end_frame` is unbounded; a frame no window covers is closed.

The global clock is the run clock in `WsGame`, so a cycling gate keeps its rhythm from one section to the next.

`ws_gate_service.gd` is the part that touches the world. When a section loads, it finds every regulation gate point in it and gives each one a barrier — a mesh and a static body, as internal children of the point. The saved scene stays a handful of numbers, and the designer never has a mesh to clean up. A closed gate has its collision on and its barrier visible; an open gate has both off.

The manager owns the service and the running section, and updates the gates every physics frame against the global clock.

## 3. The Data

I keep tabular data in tables.

| file | what it holds |
| --- | --- |
| `data/cast.json` | the cast: pronouns, acts, and who is allowed to speak |
| `data/arsenal.json` | weapons, usable items and map-built utilities |
| `data/enemies.json` | the Concord roster, with health, damage and drops |
| `data/player.json` | health, overheal and the speed thresholds the sensors read |
| `data/fractures.json` | the nine Fractures, with stable ids and their legality flags |
| `data/schedule.json` | the Concord gate and regulation schedules, per section |
| `data/sections/index.json` | the 25 × 12 section index, with difficulty and par times |
| `data/sandboxes/index.json` | the sandbox rooms, with their own ids outside the campaign grid |
| `data/story/dialogue/en.json` | the dialogue |
| `data/story/beats/*.beat.json` | the story beats, AMBIENT and MAJOR |
| `data/story/endings.json` | the endings table |

JSON cannot hold comments, so each file carries a `_meta` block with its SPDX identifier and schema version. The schemas live beside the data in `data/story/README.md` and `data/sections/README.md`.

`TECH_SPEC.md` §6 describes the Fracture policy — **a shipped Fracture is never removed or altered, only added.** A route recorded against version 1 of a Fracture still has to work, because the Fracture has to keep behaving the same way.

`tests/test_world_data.gd` reads all five files and checks that they still describe the same world: 300 sections numbered P1.01 to 20.12, a gate schedule covering every one, beats and endings that point at ids which exist. It gathers the problems into one failure message instead of filling the log with near-identical lines.

The prequel chapters are keyed `P1` to `P5`, and their sections look like `P3.07`, so the grid has two kinds of chapter key: JSON uses a string for the prequel and a number for the present day. The test normalises both before comparing them.

### The Canon Layer

Four more files sit beside the world data — `data/cast.json`, `data/arsenal.json`, `data/enemies.json` and `data/player.json`. Between them they hold the characters and their pronouns, the weapons, items and map utilities, the enemy roster, and the player's health and speed thresholds.

`tests/test_canon.gd` reads those files, the dialogue file and `GAME_DESIGN.md`, then checks that they agree. Every speaker must be in the cast. Lancer is the only pronounless character, and Lancer never speaks. Ilsa Renn says nothing in the prequel. Weapons must be available in the acts where they belong. The main-game threat must never turn up in a Fracture Year chapter. The sprint speed must match `ws_tuning.gd`, along with the base wall-jump ceiling of 16.4 m/s and the Fracture ceiling of 18.0 m/s. Every weapon, enemy, item and character in the data must be named in the design document.

Canon is data, and the prose is a copy of it. When the two disagree, the build fails rather than the argument.

### Editions

An Edition is a directory containing an `edition.json`, with optional `story/` and `assets/` overrides. It is data only, no code, and the format is documented in `editions/README.md`.

The official index refuses to list an Edition unless it declares an open licence and points at its source. Locally installed Editions always load, because the index curates and the game does not block.

## 4. The Pixel Density

The look of WindShear is a **low pixel density**. The picture is drawn into a 480×270 buffer and blown up with nearest-neighbour filtering, so every pixel of the game is a big square block.

That is the whole effect. It is not an emulation of a 1990s console: there is no vertex wobble, no swimming texture, no five-bit colour and no dither. The shader is a plain lit surface, and the chunkiness comes from the buffer.

### Where the Density Lives

`addons/windshear/render/ws_pixel_density.gd` (`WsPixelDensity`) holds the numbers — 480 by 270, blown up twice into a 960 by 540 window. `TECH_SPEC.md` §1 locks them, and `tests/test_surface.gd` asserts the same values against the project's own display settings.

The class also pins the window at boot, in `WsGame._ready()`:

```gdscript
window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
window.content_scale_size = Vector2i(480, 270)
```

A project setting can be rewritten by an editor that does not know what it means, and this project has lost `stretch/aspect = keep` that way before. The density is a fact of the game, so the game says it itself.

### The Surface Shader

`addons/windshear/render/ws_surface.gdshader` says what a surface is made of: a colour, an optional texture, an optional glow, and a plain diffuse response to the light in the room. It has **no vertex stage at all** and reads no global uniform.

The shader used to emulate a PlayStation as well, and that is gone. The reasons are worth keeping:

- **The vertex snapping bent the walls.** Snapping a vertex to the 480×270 grid means dividing the clip-space position by `w`. A vertex behind the camera has a negative `w`, and dividing by it turns the position inside out. The triangle it belongs to is stretched across the screen, so the walls leaned and the sky was covered. Such a vertex is cut away by the rasteriser anyway. The snapping was also a flicker: a whole triangle moved a whole pixel every time the view moved by a hair.
- **The colour depth threw the dark away.** Five bits per channel is thirty-two steps, counted in the perceptual space. Counting them in the linear space pushed a dark material onto the first step, so a wall that faced away from the sun vanished into the sky.

Both were the fault of the emulation, not of the low resolution. With the emulation gone, neither can happen: nothing is left to snap the vertices, and nothing is left to count the steps.

### The Room Has Two Lights

The view (`world/fps/fps_view.tscn`) owns the light of a section, so every section is lit the same way without the mapper having to think about it.

The **sun** is a `DirectionalLight3D` — rotation `(-55, -30, 0)`, energy 3.5, shadows on, shadow distance 60 m. It is the key light and the only one that makes a shape.

The **fill light** is the ambient light of the `Environment` node — a colour of its own (`0.75, 0.8, 0.95`) at energy 1.5, in `assets/environments/section_light.tres`. The sun lights the faces that point at it and nothing else, so without a fill light every surface turned away from the sun is pure black against a dark sky — a missing wall.

### The Mapmaking Materials

The four materials the sections are made of — `surface`, `deep`, `charcoal`, `glow` — are `ShaderMaterial` files in `assets/materials/`, loaded through `material_override` so the Inspector can find them. They use the surface shader and nothing else.

## 5. Determinism

Three rules hold the simulation still, and the test suite enforces all of them.

Physics runs at a fixed 60 Hz, with `physics_ticks_per_second = 60` and `max_physics_steps_per_frame = 4`. We also set `physics_jitter_fix = 0.0`: Godot's default jitter fix nudges the timestep so physics lines up with the frame rate, which is helpful for a smooth game and wrong for a game whose runs get compared frame by frame.

Gameplay cannot use global random numbers. Section randomness comes from `WsGame.rng_for_section(section_id)`, which seeds a `RandomNumberGenerator` with an FNV-1a hash of the section id. The hash is written out by hand rather than using the engine's string hashing, which keeps it independent of engine internals and identical across builds and platforms.

The code-policy test scans `addons/windshear/`, `world/` and `ui/` for `randf()`, `randi()`, `randf_range()`, `randi_range()`, `randfn()` and `randomize()`, stripping comments first so a sentence in a docstring cannot trigger it.

## 6. Camera-Relative Movement

Gameplay happens on the X/z ground plane, with Y for height. The controller turns WASD into a world direction using the camera yaw: `W` walks along the camera's facing, `S` walks back, and `A`/`D` strafe across it. The input record carries the yaw, which lets `simulate()` stay a pure function and lets the replay harness avoid a scene tree.

Architecture is authored at full depth — foreground occluders, the walkable ground, mid-ground, the city shell and the skybox. Any wall can arm a wall-jump, because the player can hit one from any direction.

The movement suite checks the camera-relative directions, and the characterization suite checks that depth stays finite and no wall normal breaks the speed ceiling.

## 7. The Tools

| tool | what it does |
| --- | --- |
| `tools/setup_input_map.gd` | writes the `[input]` section of `project.godot` |
| `tools/cell_budget_checker.gd` | walks the project and reports the per-cell size against the budget |
| `tools/export_sections.gd` | writes the section data from the section scenes, or checks it |
| `addons/level_tools/` | the editor dock that does the same three things by hand |

The input map is generated, because the handwritten form is a wall of `Object(InputEventKey, ...)` lines nobody can review. That the tool preserves every other setting and comment in `project.godot` while replacing only the section it owns is the whole job.

```bash
godot --headless --path . --script res://tools/setup_input_map.gd
```

It has to call `ProjectSettings.save()` so Godot will serialise the input events. That rewrites the whole file and drops any setting equal to an engine default, so the tool reads the original text first, saves, and then splices the new `[input]` section back into the original. Run it twice and the file comes out byte-identical.

## 8. Deliberate, and It Looks Wrong

The test runner is a scene, not a script. A `--script` main loop does not register the autoload singletons as global identifiers, so `WsGame` will not compile there. See `docs/testing.md` §5.

The autoload has no `class_name`. A global class with the same name would shadow it.

Scripts `preload` their dependencies instead of using global class names. The global class cache lives in `.godot/`, which is not in the repository, so a fresh clone has no class names until the project has been imported once.

The controller's `simulate()` is called explicitly. The physics callback does not call it because the tests call it directly, and both paths need to be the same path.

The greybox materials are files in `assets/materials/`. They are `ShaderMaterial` resources using the surface shader, loaded through `material_override` so the Inspector can find them, because a material buried inline in a scene cannot be edited once and reused. The test suite rejects one.
