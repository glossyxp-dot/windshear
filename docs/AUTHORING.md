# Authoring by hand

everything in here is done in the Godot editor with the mouse. no code, no
command line, no regeneration step. if a change needs a script, it belongs in
a different document.

> **state of this page.** it describes the stage-one build. the game content
> it names — the menu, the HUD, the rooms and the test maps — has been
> removed, and the project is a clean base. `START_HERE.md` says where the
> project is now.

read this one if the editor came up empty and you closed it.

nothing here is a generated asset. the icon, the theme and the screens are all
files you open and edit.

the icon is **yours**. `assets/icon.svg` is your own vector of it and
`assets/icon.png` is your own picture, and those two files are the one thing
in the repository nobody regenerates. there is no script that writes them. if
you want a new icon, make a new picture and replace them yourself.

## the editor looks empty because it has not imported yet

`.godot/` is not in the repository. it is a cache. Godot builds it on import,
and there is nothing in there that belongs in git. a fresh clone gives you a
`project.godot` with no imported assets, no class cache and no thumbnails.

Godot also does not open a folder. it opens a project. until it has imported
one, it has nothing to show you.

there are two ways to fix that. from the project manager, open Godot, click
*import*, browse to the `project.godot` inside your clone, and press *import &
edit*. Godot imports everything and opens the editor with a populated FileSystem
dock.

or from a terminal, if you would rather:

```bash
godot --headless --editor --quit-after 20 --path /path/to/windshear
```

that imports without opening a window. then launch the editor normally.

either way, the FileSystem dock eventually shows `addons/`, `assets/`, `data/`,
`docs/`, `maps/`, `tests/`, `tools/` and `world/`. if it does not, use
*project → Reload current project* and give it a minute. the first import is
slower than every import after it.

## launching

```bash
godot --path /path/to/windshear --editor   # the editor
godot --path /path/to/windshear            # the game
```

**F5** runs the project, and the main scene is `world/fps/fps_view.tscn`, the
first-person view, with the mouse locked in the middle and the room to look
at. **F6** runs whichever scene is open in the editor, which is the way into
anything else you build. when you make a scene you want the game to start in,
set it in *project settings → Application → run → main scene*.

## what is where

```
world/fps/                            the first-person view, the scripts and the camera
world/kit/                            the pieces a section is built from
data/sections/                        the section scenes, one folder per chapter
maps/                                 the maps you draw in TrenchBroom
tools/trenchbroom/                    the converter that turns a map into a section
addons/level_tools/                   the dock that makes and checks a section
addons/windshear/core/                the tuning numbers, the autoload, the settings
addons/windshear/movement/            the movement controller and its input
addons/windshear/render/              the surface shader and the pixel density
assets/materials/                     the four materials the sections are made of
assets/icon.svg, assets/icon.png      the project icon. Your art. Do not touch
addons/windshear/                     the game code
addons/level_tools/                   the editor dock that makes and exports sections
tools/trenchbroom/                    the map converter and the TrenchBroom game
data/                                 sections, schedules, story, all plain JSON
tests/                                the headless suite
docs/                                 everything else
```

the menu, the theme, the UI kit, the movement room and the playground are
gone. they are in `git log` if you want to see how they were put together.

## the first-person view and its controls

**F5** runs the view. the camera is on the eye, the mouse is captured and
locked to the middle of the screen, and a dot in the middle of the frame is the
crosshair.

| action | binding |
| --- | --- |
| walk forward / back | `W` / `S` |
| strafe left / right | `A` / `D` |
| slide | `Ctrl` |
| jump | `Space` |
| ledge grab | `Q` |
| interact | `E` |
| Filament | `F` |
| primary fire | left mouse button |
| alt fire | right mouse button |
| camera | mouse |

the mouse does the camera and both triggers because it is already in the hand
pointing at the target. everything else is on the keyboard, and the keyboard
leaves the camera alone. `W` and `S` walk forward and back, `A` and `D`
strafe, and the walk follows the camera. click into the window if the mouse is
captured. Escape lets it go.

there are a few extra bindings too:

| action | binding |
| --- | --- |
| reset to the spawn | `R` |
| show splits | `Tab` |
| mechanics reference | `F1` or `H` |
| Reload | `C` |
| use an item | `B` |
| cycle weapons | `V` or the mouse wheel |

the gamepad has its own layout:

| action | gamepad |
| --- | --- |
| move | left stick and d-pad |
| camera | right stick |
| jump | a |
| slide | b |
| ledge grab | X |
| interact | Y |
| Filament | right shoulder |
| primary fire | right trigger |
| alt fire | left trigger |

the wall-jump is not a separate button. slide into a wall and press jump while
the touch is armed. the base chain is three wall-jumps and tops out at
16.4 m/s. the shipped `wall_kiss_chain` Fracture takes the chain to five and
the ceiling to 18.0 m/s.

the full control table is in `docs/CONTROLS.md`.

`docs/FPS_VIEW.md` is the ground plan for the view. it says where the camera,
the head, the HUD and the settings live, which numbers to move, and what to
write down when the view changes.

`docs/VISUAL_WORKFLOW.md` is the whole picture: where every piece of the game
is made, and which parts still need a script.

## drawing the base of a map

the base of a section, the floor, the walls, the platforms, the slopes and the
points, is drawn in **TrenchBroom**. it is the modern Hammer: a 2D grid and a
3D view side by side, brushes you pull out of the room, point entities you
drop in, and a text `.map` file you can read in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. the
game's **textures** are made in Godot, the **screens** are Godot scenes, and
the **story** is plain JSON. nothing about the map is textured in TrenchBroom.

it is already installed at `~/Applications/TrenchBroom.AppImage`, and there is
a menu entry for it. the WindShear game is installed beside it, so **file →
new map** offers **WindShear** and the entities come out of a list instead of
being typed.

the game folder carries **789 generic CC0 placeholder pictures**, so the
texture browser has something in it and a material can be picked with the
mouse instead of typed. they are free to use, free to change, and they are
placeholders: the game's own surfaces are made by hand in Godot. the full list
is in `tools/trenchbroom/README.md`.

### the four steps

1. **ask for a starter map.** tell me the section id and I make one:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.03 --out maps/P1_03.map
   ```

   it is a room, the points the section needs, and a comment at the top that
   says what every name means.

   the base map is already here: `maps/P1_02.map` is a room with a floor and
   four walls, drawn in TrenchBroom, and it is the same file as the
   `initial_valve.map` inside the game folder. a new map in TrenchBroom starts
   from that room.

2. **draw.** open `maps/P1_02.map` in TrenchBroom, or start a new map from
   the WindShear game. pull out the brushes for the floor, the walls and the
   platforms. move the points where they belong. save.

   the names the converter reads are in `tools/trenchbroom/README.md`. the
   short version:

   | what | name |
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

   a brush says what it is by the material on it as well: `floor`, `wall`,
   `platform` or `ramp`, and then `surface`, `deep`, `charcoal` or `glow` for
   the material it wears. the material names are **tags**. every one of the
   sixteen names has a generic CC0 picture in the game folder, so you can see
   what you picked, but the game reads the tag and draws its own texture.

3. **convert.** tell me it is saved and I run:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02 --overwrite
   ```

   it writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it, and
   prints a report of what it did.

   **a section that is already there is never written over** unless
   `--overwrite` is typed. that is the same rule the editor dock follows, and
   the test suite checks both.

4. **play it.** press **F5**. the first-person view loads the section and puts
   the player at its start checkpoint, so you are standing in the room you
   drew. or open `data/sections/cP1/sP1_02.tscn` and look at it in the editor.

### what a slope becomes

the kit a section is built from is made of boxes, so this is the part that
matters. a box comes out as a block of exactly the same size. a wedge, one
slanted face and five square ones, comes out as a **ramp**, and the surface of
the ramp lies on the slope you drew. anything else comes out as the box around
it, and the report says so.

### the units

the map is in map units and the game is in metres. thirty-two units is a
metre, which is Quake's world. north in the map is the other way round in
Godot, and a yaw is ninety degrees different.

## making a section

the **level tools** panel is at the bottom of the editor, next to output and
debugger. it has five buttons and a box to type in.

there are two ways to make a section. **draw the base in TrenchBroom** and let
the converter turn it into a section, which is the way a whole room is made. or
build it out of the pieces in `world/kit/` in the editor, which is the way a
single piece is placed and nudged. the dock is for the second one.

1. type the section id, `2.01` for example.
2. press **create section scene**. the scene appears in
   `data/sections/c2/s2_01.tscn` with a room, a section trigger, the
   checkpoints, the split marker and the gates the schedule asks for, and it
   opens in front of you.
3. lay the room out with the pieces in `world/kit/`. drag one in, type its size
   in the Inspector, move it. the mesh and the collision follow.
4. place the points. each point is named after the id it has in the data, so
   `P1.01.gate_01` is the gate the schedule calls `P1.01.gate_01`.
5. press **export section data** in the Inspector of the section root, or
   **export sections** in the dock.

**check sections** tells you whether the data still matches the scenes. the
build does the same thing, so a forgotten export is a failed build instead of a
surprise in the game.

### two rules that protect your work

**a scene that is already there is never written over.** Pressing **create
section scene** on a section you have already made opens it instead of
replacing it. the builder refuses to write over a file that exists, and the
test suite checks that it does. there is no undo for a file.

**renaming a section is one button.** the name, the difficulty and the par time
live in the section root and in `data/sections/index.json`, and the two have to
agree. change the name in the Inspector, type the id in the dock and press
**update the index**, and the index hears about it. you never open the JSON by
hand. only the one entry in the file is rewritten. the other 299 are left byte
for byte alone.

the pieces in `world/kit/` are yours. change `floor.tscn` and every floor in
the game changes with it.

## making a sandbox

a sandbox is a test rig: a room you build to try the movement out. it is not
part of the campaign, so it has its own id, its own folder and its own
registry. `data/sandboxes/README.md` has the naming and the rules.

1. type the sandbox id, `SB.01` for example. the prefix is capital letters
   and it may not be a campaign chapter.
2. press **create sandbox scene**. the registry gets the entry, the scene
   appears in `data/sandboxes/` with a room, a section trigger, the two
   checkpoints and the split marker, and it opens in front of you.
3. lay the room out with the pieces in `world/kit/`, exactly as you would a
   campaign section.
4. press **export sections** in the dock.

**update the index** copies the name out of the scene root and into the
sandbox registry when the id is a sandbox id.

## playing your section

open `world/fps/fps_view.tscn` and press **F6**. the section id is a string
in the Inspector: change it, press **F6** again, and you are in another
section. a sandbox id works there too.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `Esc` | give the mouse back |

you start at the **start checkpoint**, so that checkpoint is where the feet go.
put it where you want the player to begin.

the HUD is a dot in the middle of the screen. the line at the top with the
section, the speed and the peak is not built yet.

## the UI kit

the look lives in `ui/theme/windshear_theme.tres`. the pieces live in
`ui/kit/`.

both of those folders are gone with the interface. `docs/architecture.md` has
the shape of it and `docs/VISUAL_WORKFLOW.md` has how to put it back. the way
of working is the same.

a control picks a style in the Inspector, under **theme**, **type variation**:
`WsTitle`, `WsHeading`, `WsCaption`, `WsValue` and `WsPanel`. that is how a
screen gets the look without carrying its own colours.

drag a piece from `ui/kit/` into your screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

to add a row to a panel, right-click the instance in the scene tree and turn on
**editable children**, then drop your rows into the **content** box.

the font sizes are 8, 9, 10, 11, 12 and 30. the buffer is 480 by 270, so
nothing may be wider or taller than that. the suite checks both.

a pause menu is a canvas layer with **process mode** set to **always**, and the
HUD is **Pausable**. that is the whole trick to pausing.

## the pixel density

the look of the game is a **low pixel density**. the picture is drawn into a
480×270 buffer and blown up with nearest-neighbour filtering, so every pixel is
a big square block.

that is the whole effect, and it is not a console emulation. there is no vertex
wobble, no swimming texture, no five-bit colour and no dither. those were tried
and taken out again, because the wobble bent the walls and the colour depth
made the dark walls disappear into the sky.

you do not have to do anything to it. the numbers live in
`addons/windshear/render/ws_pixel_density.gd`, the project settings say the
same thing, and the game pins the window to the buffer when it boots. an editor
that rewrites the settings cannot change the look behind your back.

the shader is the other half: what a surface is made of. a colour, an optional
texture and an optional glow. see "making a material by hand" below.

## decorating the GUI by hand

a screen is a normal Godot scene. nothing about it is generated.

colours and borders live in `ui/theme/windshear_theme.tres`. double-click it in
the FileSystem dock and the theme editor opens along the bottom of the screen.

for `Button`, edit *normal*, *Hover* and *Pressed*. those are `StyleBoxFlat`
resources, so you can change `bg_color`, `border_color`, `border_width_*` and
`corner_radius_*`. `Label` has a `font_color`. the `PanelContainer` entry
called *panel* is the settings panel's background, and `HSlider` gives you the
grabber and bar.

every control inherits from the theme, so a change there lands on all of them.
when you want one control to differ, select it and use *Inspector → theme
overrides*. the title and footer already get their own sizes that way.

layout lives in the screen scene. drag nodes or edit their offsets in the
Inspector. the names are readable, which helps: `Title`, `Subtitle`,
`Buttons/NewRun`, `SettingsPanel/Margin/Column`.

fonts are another manual job. there are no font files in the repo yet, so the
game uses Godot's default. drop a `.ttf` or `.otf` into `assets/fonts/` and
Godot imports it on its own. open `ui/theme/windshear_theme.tres`, add a *font*
entry in the theme editor, and set it as the theme's default font, or assign it
to `Button` and `Label` separately. set the sizes in the same panel. the sizes
in use right now are 8, 9, 10, 11 and 30 px.

the icon, `assets/icon.svg` and `assets/icon.png`, is the project icon and the
menu's title art. it is your own art, in both a vector and a picture. leave it
alone, and nothing regenerates it. if you want a new one, replace those files
with your new art yourself.

## making a material by hand

the sections are made of four materials, all in `assets/materials/`:

| file | use |
| --- | --- |
| `surface.tres` | the plain one. start here for new surfaces |
| `charcoal.tres` | main walls and platforms |
| `deep.tres` | recesses and the floor |
| `glow.tres` | the blue wayfinding strips |

they all use `addons/windshear/render/ws_surface.gdshader`, which is a plain
lit surface: a colour, an optional texture and an optional glow. nothing more.

to dress a surface, select a `MeshInstance3D` in the scene and go to *Inspector
→ geometry → material override → quick load*. pick one of the `.tres` files in
`assets/materials/`. for a texture, tick *use Albedo texture* on the material
and drop the texture into *Albedo texture*. set *Albedo Color* to tint it.

to make a new one, right-click `assets/materials/` in the FileSystem dock,
choose *new resource…* → *ShaderMaterial*, point its shader at
`ws_surface.gdshader`, and save it in the same folder. it turns up in *quick
load* like the others.

the important part is that a material is a **file**, not an inline block buried
in the scene. a file can be reused, edited once and updated everywhere, and it
survives a scene rewrite. the test suite checks that every surface points at a
file under `assets/` and uses the surface shader, so a stray inline material
fails CI.

## the light of a section

you do not light a map. the first-person view lights it for you, the same way
in every section.

| | |
| --- | --- |
| the sun | a `DirectionalLight3D` in `world/fps/fps_view.tscn`, the key light, and the only one that makes a shape |
| the fill light | the ambient colour of `assets/environments/section_light.tres`, what keeps a wall turned away from the sun from being black |
| the sky | the background colour of the same file |

if a surface you drew comes out black, it is not the material. it is a surface
that turned away from the sun, and the fill light is what gives it its shape.
change the environment file and every section changes with it.

a room made of one material has no depth in it, so the mapper's converter gives
each shape a material of its own: the floor wears the deep material, the walls
wear charcoal, and the things you stand on wear the bright surface. say the
material in the brush name when you want a different one. `floor_glow` is a
floor that glows.

## resolution and scaling

in *project settings → display → window*:

| setting | value | why |
| --- | --- | --- |
| viewport width / height | 480 / 270 | the internal buffer. every pixel of the game is one of these |
| window width / height override | 960 / 540 | exactly 2× the buffer |
| stretch mode | `canvas_items` | scales the canvas, not the 3D buffer |
| stretch aspect | `keep` | no stretching, letterboxed instead |

960×540 is 2× 480×270, so every internal pixel lands on a clean 2×2 block.
1440×810 (3×) and 1920×1080 (4×) behave the same way. 1280×720 does not: it is
2.67×, so the last row and column get squeezed unevenly. if you want a bigger
window, pick a multiple.

the game pins these at boot anyway (`WsPixelDensity.apply()`), so a setting
that gets rewritten by an editor does not change the look. if you want a
different density on purpose, change
`addons/windshear/render/ws_pixel_density.gd` **and** the settings above
**and** `TECH_SPEC.md` §1. the suite checks that all three agree.

*project settings → Rendering → textures → canvas textures → default texture
filter* has to stay on **Nearest**. linear filtering blurs the pixel grid and
undoes the whole look.

## leave these alone

`addons/windshear/core/ws_tuning.gd` holds every movement number. they are
locked by `TECH_SPEC.md` §3 and asserted by `tests/test_tuning.gd`. change one
and the build fails, which is the point.

`addons/windshear/core/ws_tweak.gd` is the table of live overrides. it sits on
top of the canonical numbers. a tuned number is not canon until somebody
writes it into the code and the spec.

the `[input]` section of `project.godot` is generated by
`tools/setup_input_map.gd`. never hand-edit it. the generator also removes
retired actions, so a renamed action cannot leave an old binding behind.

leave the tests alone too. if a test is wrong, say so and change the design
first.

everything else in `world/` and `assets/` is yours.
