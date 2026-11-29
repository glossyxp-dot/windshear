# Authoring by hand

Everything in here is done in the Godot editor with the mouse. No code, no command line, no regeneration step. If a change needs a script, it belongs in a different document.

> **State of this page.** It describes the stage-one build. The game content
> it names — the menu, the HUD, Lancer, the camera rig, the rooms and the
> test maps — has been removed, and the project is a clean base. The page is
> kept as the record of how it worked and what it taught. `START_HERE.md`
> says where the project is now.

Read this one if the editor came up empty and you closed it.

Nothing here is a generated asset. The icon, the theme and the menu are all
files you open and edit.

The icon is **yours**. `assets/icon.svg` is your own vector of it and
`assets/icon.png` is your own picture, and those two files are the one thing
in the repository nobody regenerates. There is no script that writes them. If
you want a new icon, make a new picture and replace them yourself.

## The editor looks empty because it hasn't imported yet

`.godot/` isn't in the repository. It's a cache. Godot builds it on import, and there's nothing in there that belongs in git. A fresh clone gives you a `project.godot` with no imported assets, no class cache and no thumbnails.

Godot also doesn't open a folder. It opens a project. Until it has imported one, it has nothing to show you.

There are two ways to fix that. From the Project Manager, open Godot, click *Import*, browse to the `project.godot` inside your clone, and press *Import & Edit*. Godot imports everything and opens the editor with a populated FileSystem dock.

Or from a terminal, if you'd rather:

```bash
godot --headless --editor --quit-after 20 --path /path/to/windshear
```

That imports without opening a window. Then launch the editor normally.

Either way, the FileSystem dock eventually shows `addons/`, `assets/`, `data/`, `docs/`, `tests/`, `tools/`, `ui/` and `world/`. If it doesn't, use *Project → Reload Current Project* and give it a minute. The first import is slower than every import after it.

## Launching

```bash
godot --path /path/to/windshear --editor   # the editor
godot --path /path/to/windshear            # the game
```

**F5** runs the project, and the main scene is `world/fps/fps_view.tscn` —
the first-person view, with the mouse locked in the middle and the practice
room to look at. **F6** runs whichever scene is open in the editor, which is
the way into anything else you build. When you make a scene you want the
game to start in, set it in *Project Settings → Application → Run → Main
Scene*.

## What's where

```
world/fps/                            the first-person view, the scripts and the room
world/kit/                          the pieces a section is built from
data/sections/                      the section scenes, one folder per chapter
maps/                               the maps you draw in TrenchBroom
tools/trenchbroom/                  the converter that turns a map into a section
addons/level_tools/                 the dock that makes and checks a section
addons/windshear/core/              the tuning numbers, the autoload, the settings
addons/windshear/render/            the surface shader and the pixel density

The menu, the theme, the UI kit, the movement room and the playground are
gone. They are in `git log` if you want to see how they were put together.
assets/materials/                   the four materials the sections are made of
assets/icon.svg, assets/icon.png   the project icon. Your art. Don't touch.
addons/windshear/                   the game code
addons/level_tools/                 the editor dock that makes and exports sections
tools/trenchbroom/                  the map converter and the TrenchBroom game
data/                               sections, schedules, story, all plain JSON
tests/                              the headless suite
docs/                               everything else
```

The greybox is a test rig: one room with a floor, some platforms, a ramp, a wall on every side to kiss and a strip of blue wayfinding so the route reads without art. It isn't a level. It's there so the movement has somewhere to be measured.

## The movement room and its controls

Open `world/greybox/movement_greybox.tscn` and press **F6**.

| Action | Binding |
| --- | --- |
| Walk forward / back | `W` / `S` |
| Strafe left / right | `A` / `D` |
| Slide | `Ctrl` |
| Jump | `Space` |
| Ledge grab | `Q` |
| Interact | `E` |
| Filament | `F` |
| Primary fire | left mouse button |
| Alt fire | right mouse button |
| Camera | mouse |

The mouse does the camera and both triggers because it's already in the hand pointing at the target. Everything else is on the keyboard, and the keyboard leaves the camera alone. `W` and `S` walk forward and back, `A` and `D` strafe, and the walk follows the camera. Click into the window if the mouse is captured; Escape lets it go.

There are a few extra bindings too:

| Action | Binding |
| --- | --- |
| Reset to the spawn | `R` |
| Show splits | `Tab` |
| Mechanics reference | `F1` or `H` |
| Reload | `C` |
| Use an item | `B` |
| Cycle weapons | `V` or the mouse wheel |

The gamepad has its own layout:

| Action | Gamepad |
| --- | --- |
| Move | left stick and D-pad |
| Camera | right stick |
| Jump | A |
| Slide | B |
| Ledge grab | X |
| Interact | Y |
| Filament | right shoulder |
| Primary fire | right trigger |
| Alt fire | left trigger |

The wall-jump isn't a separate button. Slide into a wall and press jump on the contact frame. The base chain is three wall-jumps and tops out at 16.4 m/s. The shipped `wall_kiss_chain` Fracture takes the chain to five and the ceiling to 18.0 m/s.

The full control table is in `docs/CONTROLS.md`.

## The movement workbench

Open `tools/movement_workbench.tscn` and press **F6**. It is the same room
with a panel of sliders down the side, and every slider is a live movement
number. Drag one and the controller is using the new number on the next
frame.

That is the whole point: you tune the movement by feel, in the editor, without
opening a script. The panel is built out of a table in
`addons/windshear/core/ws_tweak.gd`, so adding a knob is one entry and no
scene editing.

| Button | What it does |
| --- | --- |
| reset all | every knob back to the documented number |
| save profile | writes to the user data folder, outside the repository |
| load profile | reads it back |
| copy values | puts the numbers and your notes on the clipboard |
| write to repo | writes `data/tuning_profile.json`, which you can commit |

**F2** hides and shows the panel, **F3** types in the notes box, and the
mouse turns the camera whenever it is over the room rather than over the
panel.

Nothing reaches the repository until you press **write to repo**. A tuned
number is not canon until somebody writes it into the code and the spec, and
the workbench profile is the handoff for that. `docs/BUILDING.md` has the
whole loop.

The reference panel is built from the tuning constants when the room opens, so it can't drift from what the controller actually does. It also says which verbs aren't built yet. Right now that's the filament, the ledge grab and interact.

The small readout in the corner is the speed in metres per second. It shows the current horizontal speed and the peak since the last respawn. It refreshes ten times a second rather than every frame, so it costs almost nothing.

## The first-person view

The game is played in first person: the camera is on the eye, the mouse is
captured and locked to the middle of the screen, and a dot in the middle of
the frame is the crosshair. The rig in the tree today orbits Lancer from
behind, which is the third-person framing the movement was built against.

`docs/VISUAL_WORKFLOW.md` is the whole picture: where every piece of the game is made, and which parts still need a script.

`docs/FPS_VIEW.md` is the ground plan for the view. It says where the rig, the camera,
the HUD and the settings live, which numbers to move, and what to write
down when the view is done.

## Drawing the base of a map

The base of a section — the floor, the walls, the platforms, the slopes and
the points — is drawn in **TrenchBroom**. It is the modern Hammer: a 2D grid
and a 3D view side by side, brushes you pull out of the room, point entities
you drop in, and a text `.map` file you can read in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. The
game's **textures** are made in Godot, the **menus and GUI** are Godot scenes,
and the **story** is plain JSON. Nothing about the map is textured in TrenchBroom.

It is already installed at `~/Applications/TrenchBroom.AppImage`, and there is
a menu entry for it. The WindShear game is installed beside it, so **File →
New Map** offers **WindShear** and the entities come out of a list instead of
being typed.

The game folder carries **793 generic CC0 placeholder pictures**, so the
texture browser has something in it and a material can be picked with the
mouse instead of typed. They are free to use, free to change, and they are
placeholders: the game's own surfaces are made by hand in Godot. The full
list is in `tools/trenchbroom/README.md`.

### The four steps

1. **Ask for a starter map.** Tell me the section id and I make one:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.03 --out maps/P1_03.map
   ```

   It is a room, the points the section needs, and a comment at the top that
   says what every name means.

   The base map is already here: `maps/P1_02.map` is a room with a floor and
   four walls, drawn in TrenchBroom, and it is the same file as the
   `initial_valve.map` inside the game folder. A new map in TrenchBroom
   starts from that room.

2. **Draw.** Open `maps/P1_02.map` in TrenchBroom, or start a new map from
   the WindShear game. Pull out the brushes for the floor, the walls and the
   platforms. Move the points where they belong. Save.

   The names the converter reads are in `tools/trenchbroom/README.md`. The
   short version:

   | What | Name |
   | --- | --- |
   | where the player starts | `func_checkpoint_start` |
   | where the player finishes | `func_checkpoint_end` |
   | where the split timer is | `func_split_marker` |
   | a regulation gate | `func_gate` |
   | a hazard | `func_hazard` |
   | a wind volume | `func_wind` |
   | a filament anchor | `func_filament` |
   | a parcel | `func_parcel` |
   | where something appears | `func_spawn` |
   | a floor, a wall, a platform, a ramp | `func_floor`, `func_wall`, `func_platform`, `func_ramp` |

   A brush says what it is by the material on it as well: `floor`, `wall`,
   `platform` or `ramp`, and then `surface`, `deep`, `charcoal` or `glow` for
   the material it wears. The material names are **tags**. Every one of the
   sixteen names has a generic CC0 picture in the game folder, so you can see
   what you picked, but the game reads the tag and draws its own texture.

3. **Convert.** Tell me it is saved and I run:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02 --overwrite
   ```

   It writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it, and
   prints a report of what it did.

   **A section that is already there is never written over** unless
   `--overwrite` is typed. That is the same rule the editor dock follows,
   and the test suite checks both.

4. **Play it.** Press **F5**. The first-person view loads the section and
   puts the player at its start checkpoint, so you are standing in the room
   you drew. Or open `data/sections/cP1/sP1_02.tscn` and look at it in the
   editor.

### What a slope becomes

The kit a section is built from is made of boxes, so this is the part that
matters. A box comes out as a block of exactly the same size. A wedge — one
slanted face and five square ones — comes out as a **ramp**, and the surface
of the ramp lies on the slope you drew. Anything else comes out as the box
around it, and the report says so.

### The units

The map is in map units and the game is in metres. Thirty-two units is a
metre, which is Quake's world. North in the map is the other way round in
Godot, and a yaw is ninety degrees different.

## Making a section

The **Level Tools** dock is on the right of the editor. It has four
buttons and a box to type in.

There are two ways to make a section. **Draw the base in TrenchBroom** and
let the converter turn it into a section, which is the way a whole room is
made. Or build it out of the pieces in `world/kit/` in the editor, which is
the way a single piece is placed and nudged. The dock is for the second one.

1. Type the section id, `2.01` for example.
2. Press **create section scene**. The scene appears in
   `data/sections/c2/s2_01.tscn` with a room, a section trigger, the
   checkpoints, the split marker and the gates the schedule asks for, and it
   opens in front of you.
3. Lay the room out with the pieces in `world/kit/`. Drag one in, type its
   size in the Inspector, move it. The mesh and the collision follow.
4. Place the points. Each point is named after the id it has in the data, so
   `P1.01.gate_01` is the gate the schedule calls `P1.01.gate_01`.
5. Press **export section data** in the Inspector of the section root, or
   **export sections** in the dock.

**check sections** tells you whether the data still matches the scenes. The
build does the same thing, so a forgotten export is a failed build instead of
a surprise in the game.

### Two rules that protect your work

**A scene that is already there is never written over.** Pressing **create
section scene** on a section you have already made opens it instead of
replacing it. The builder refuses to write over a file that exists, and the
test suite checks that it does. There is no undo for a file.

**Renaming a section is one button.** The name, the difficulty and the par
time live in the section root and in `data/sections/index.json`, and the two
have to agree. Change the name in the Inspector, type the id in the dock and
press **update the index**, and the index hears about it. You never open the
JSON by hand. Only the one entry in the file is rewritten; the other 299 are
left byte for byte alone.

The pieces in `world/kit/` are yours. Change `floor.tscn` and every floor in
the game changes with it.

## Playing your section

Open `world/playground/section_playground.tscn` and press **F6**. The
section id is a number in the Inspector: change it, press **F6** again, and
you are in another section.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `R` | back to the start checkpoint |
| `F1` or `H` | the controls, on screen |

You start at the **start checkpoint**, so that checkpoint is where the feet
go. Put it where you want the player to begin.

The line at the top says the section, the speed in m/s, the peak speed and
where you are.

## Playing the whole game

Press **NEW RUN** in the menu and you are in the first section. Walk to the
**end checkpoint** and the section clears, the banner says so, and the next
section you have written starts. When there is nothing left to play, the run
ends and the menu says **RUN COMPLETE**.

That is the same section you made, loaded by the same manager, with three
things added on top:

- The **objective** on the section root, in the Inspector, is what the HUD
  shows under the section name. Leave it empty and the HUD says **REACH THE
  EXIT**.
- The **regulation gates** in the room open and close on the schedule. A
  gate is a wall while it is closed and nothing at all while it is open. Its
  width and height are in the Inspector; the point is where the gate meets
  the floor. The editor draws the barrier, so you can see what you are
  placing.
- The section clock in the corner, which is the thing a speedrunner looks
  at.

`Esc` goes back to the menu. `R` puts the player back at the start
checkpoint.

## The UI kit

The look lives in `ui/theme/windshear_theme.tres`. The pieces live in
`ui/kit/`.

A control picks a style in the Inspector, under **Theme**, **Type
Variation**: `WsTitle`, `WsHeading`, `WsCaption`, `WsValue` and `WsPanel`.
That is how a screen gets the look without carrying its own colours.

Drag a piece from `ui/kit/` into your screen:

| Piece | What it is |
| --- | --- |
| `ws_heading.tscn` | A blue heading |
| `ws_button.tscn` | A button with the right height |
| `ws_row.tscn` | A label on the left, a value on the right |
| `ws_divider.tscn` | A thin rule |
| `ws_panel.tscn` | A panel with a title and a box to fill |

To add a row to a panel, right-click the instance in the scene tree and
turn on **Editable Children**, then drop your rows into the **Content** box.

The font sizes are 8, 9, 10, 11, 12 and 30. The buffer is 480 by 270, so
nothing may be wider or taller than that. The suite checks both.

A pause menu is a canvas layer with **Process Mode** set to **Always**, and
the HUD is **Pausable**. That is the whole trick to pausing.

## The pixel density

The look of the game is a **low pixel density**. The picture is drawn into a 480×270 buffer and blown up with nearest-neighbour filtering, so every pixel is a big square block.

That is the whole effect, and it is not a console emulation. There is no vertex wobble, no swimming texture, no five-bit colour and no dither — those were tried and taken out again, because the wobble bent the walls and the colour depth made the dark walls disappear into the sky.

You do not have to do anything to it. The numbers live in `addons/windshear/render/ws_pixel_density.gd`, the project settings say the same thing, and the game pins the window to the buffer when it boots — so an editor that rewrites the settings cannot change the look behind your back.

The shader is the other half: what a surface is made of. A colour, an optional texture and an optional glow. See "Making a material by hand" below.

## Decorating the GUI by hand

The menu is a normal Godot scene. Nothing about it is generated.

Colours and borders live in `ui/theme/windshear_theme.tres`. Double-click it in the FileSystem dock and the theme editor opens along the bottom of the screen.

For `Button`, edit *Normal*, *Hover* and *Pressed*. Those are `StyleBoxFlat` resources, so you can change `bg_color`, `border_color`, `border_width_*` and `corner_radius_*`. `Label` has a `font_color`. The `PanelContainer` entry called *Panel* is the settings panel's background, and `HSlider` gives you the grabber and bar.

Every control in the menu inherits from the theme, so a change there lands on all of them. When you want one control to differ, select it and use *Inspector → Theme Overrides*. The title and footer already get their own sizes that way.

Layout lives in `ui/main_menu/main_menu.tscn`. Drag nodes or edit their offsets in the Inspector. The names are readable, which helps: `Title`, `Subtitle`, `Buttons/NewRun`, `SettingsPanel/Margin/Column/PsxRow/Psx`. The PSX row is gone with the rest of the old interface — the look is now fixed at a low pixel density, so there is no dial in the menu for it.

Fonts are another manual job. There are no font files in the repo yet, so the menu uses Godot's default. Drop a `.ttf` or `.otf` into `assets/fonts/` and Godot imports it on its own. Open `ui/theme/windshear_theme.tres`, add a *Font* entry in the theme editor, and set it as the theme's default font, or assign it to `Button` and `Label` separately. Set the sizes in the same panel. The sizes in use right now are 8, 9, 10, 11 and 30 px.

The icon, `assets/icon.svg` and `assets/icon.png`, is the project icon and the menu's title art. It is your own art, in both a vector and a picture. Leave it alone, and nothing regenerates it. If you want a new one, replace those files with your new art yourself.

## Making a material by hand

The sections are made of four materials, all in `assets/materials/`:

| File | Use |
| --- | --- |
| `surface.tres` | the plain one. Start here for new surfaces |
| `charcoal.tres` | main walls and platforms |
| `deep.tres` | recesses and the floor |
| `glow.tres` | the blue wayfinding strips |

They all use `addons/windshear/render/ws_surface.gdshader`, which is a plain lit surface: a colour, an optional texture and an optional glow. Nothing more.

To dress a surface, select a `MeshInstance3D` in the greybox scene and go to *Inspector → Geometry → Material Override → Quick Load*. Pick one of the `.tres` files in `assets/materials/`. For a texture, tick *Use Albedo Texture* on the material and drop the texture into *Albedo Texture*. Set *Albedo Color* to tint it.

To make a new one, right-click `assets/materials/` in the FileSystem dock, choose *New Resource…* → *ShaderMaterial*, point its shader at `ws_surface.gdshader`, and save it in the same folder. It turns up in *Quick Load* like the others.

The important part is that a material is a **file**, not an inline block buried in the scene. A file can be reused, edited once and updated everywhere, and it survives a scene rewrite. The test suite checks that every surface in the greybox points at a file under `assets/` and uses the surface shader, so a stray inline material fails CI.

## The light of a section

You do not light a map. The first-person view lights it for you, the same way in every section.

| | |
| --- | --- |
| The sun | a `DirectionalLight3D` in `world/fps/fps_view.tscn` — the key light, and the only one that makes a shape |
| The fill light | the ambient colour of `assets/environments/section_light.tres` — what keeps a wall turned away from the sun from being black |
| The sky | the background colour of the same file |

If a surface you drew comes out black, it is not the material — it is a surface that turned away from the sun, and the fill light is what gives it its shape. Change the environment file and every section changes with it.

A room made of one material has no depth in it, so the mapper's converter gives each shape a material of its own: the floor wears the deep material, the walls wear charcoal, and the things you stand on wear the bright surface. Say the material in the brush name when you want a different one — `floor_glow` is a floor that glows.

## Resolution and scaling

In *Project Settings → Display → Window*:

| Setting | Value | Why |
| --- | --- | --- |
| Viewport Width / Height | 480 / 270 | the internal buffer. Every pixel of the game is one of these |
| Window Width / Height Override | 960 / 540 | exactly 2× the buffer |
| Stretch Mode | `canvas_items` | scales the canvas, not the 3D buffer |
| Stretch Aspect | `keep` | no stretching, letterboxed instead |

960×540 is 2× 480×270, so every internal pixel lands on a clean 2×2 block. 1440×810 (3×) and 1920×1080 (4×) behave the same way. 1280×720 doesn't: it's 2.67×, so the last row and column get squeezed unevenly. If you want a bigger window, pick a multiple.

The game pins these at boot anyway (`WsPixelDensity.apply()`), so a setting that gets rewritten by an editor does not change the look. If you want a different density on purpose, change `addons/windshear/render/ws_pixel_density.gd` **and** the settings above **and** `TECH_SPEC.md` §1 — the suite checks that all three agree.

*Project Settings → Rendering → Textures → Canvas Textures → Default Texture Filter* has to stay on **Nearest**. Linear filtering blurs the pixel grid and undoes the whole look.

## Leave these alone

`addons/windshear/core/ws_tuning.gd` holds every movement number. They're locked by `TECH_SPEC.md` §3 and asserted by `tests/test_tuning.gd`. Change one and the build fails, which is the point.

The movement workbench is how you move a number without touching that file. Open `tools/movement_workbench.tscn`, press F6, drag the slider, feel it, and press **write to repo** when you like what you found. The profile that comes out is the handoff, and the constants get written from it on purpose.

The `[input]` section of `project.godot` is generated by `tools/setup_input_map.gd`. Never hand-edit it. The generator also removes retired actions, so a renamed action can't leave an old binding behind.

Leave the tests alone too. If a test is wrong, say so and change the design first.

Everything else in `ui/`, `world/` and `assets/` is yours.
