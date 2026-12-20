# Authoring by hand

everything in here is done in the Godot editor with the mouse no code, no
command line, no regeneration step if a change needs a script, it belongs in
a different document

> it describes the stage-one build teh game content it names has been removed
 it names the menu, the HUD, the rooms n the test maps the project is a
 clean base `START_HERE.md` says where the project is now :D

read this one if the editor came up empty n u closed it

nothing here is a generated asset the icon, the theme n the screens are all
files u open n edit

the icon is **yours** `assets/icon.svg` is your own vector of it
`assets/icon.png` is your own picture those two files are the one thing in the
repository nobody regenerates there is no script that writes them if u want
a new icon, make a new picture n replace them yourself :)

## the empty editor

`.godot/` is not in the repository it is a cache Godot builds it on import,
n there is nothing in there that belongs in git a fresh clone gives u a
`project.godot` with no imported assets, no class cache n no thumbnails

Godot also does not open a folder it opens a project until it has imported
one, it has nothing to show u

there are two ways to fix that from the project manager, open Godot click
*import* browse to the `project.godot` inside your clone press *import &
edit* Godot imports everything n opens the editor with a populated
FileSystem dock :)

or from a terminal, if u would rather:

```bash
godot --headless --editor --quit-after 20 --path /path/to/windshear
```

that imports without opening a window then launch the editor normally

either way, teh FileSystem dock eventually shows `addons/`, `assets/`, `data/`,
`docs/`, `maps/`, `tests/`, `tools/` n `world/` if it does not, use
*project → Reload current project* n give it a minute the first import is
slower than every import after it :)

## launching

```bash
godot --path /path/to/windshear --editor   # the editor
godot --path /path/to/windshear            # the game
```

**F5** runs the project the main scene is `world/fps/fps_view.tscn` the
first-person view, with the mouse locked in the middle n the room to look at
**F6** runs whichever scene is open in the editor that is teh way into
anything else u build make a scene u want the game to start in set it in
*project settings → Application → run → main scene*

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

the menu, the theme, the UI kit, the movement room n the playground are
gone they are in `git log` if u want to see how they were put together

## the view and its controls

**F5** runs the view the camera is on the eye the mouse is captured n
locked to the middle of the screen a dot in the middle of the frame is the
crosshair :D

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

the mouse does the camera n both triggers it is already in the hand pointing
at the target everything else is on the keyboard, n the keyboard leaves the
camera alone `W` n `S` walk forward n back, `A` n `D` strafe, n the
walk follows the camera click into the window if the mouse is captured Escape
lets it go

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

the wall-jump is not a separate button slide into a wall n press jump while
the touch is armed the base chain is three wall-jumps n tops out at
16.4 m/s the shipped `wall_kiss_chain` Fracture takes the chain to five n
the ceiling to 18.0 m/s

the full control table is in `docs/CONTROLS.md`

`docs/FPS_VIEW.md` is the ground plan for the view it says where the camera,
the head, the HUD n the settings live which numbers to move what to write
down when the view changes :)

`docs/VISUAL_WORKFLOW.md` is the whole picture where every piece of the game
is made which parts still need a script

## drawing the base of a map

the base of a section is drawn in **TrenchBroom** the floor, the walls, the
platforms, the slopes n the points it is the modern Hammer a 2D grid n a
3D view side by side brushes u pull out of teh room point entities u drop
in a text `.map` file u can read in a diff

TrenchBroom is a drawing tool here, not a level editor for the whole game the
game's **textures** are made in Godot the **screens** are Godot scenes the
**story** is plain JSON nothing about the map is textured in TrenchBroom :D

it is already installed at `~/Applications/TrenchBroom.AppImage`, n there is
a menu entry for it the WindShear game is installed beside it **file → new
map** offers **WindShear** the entities come out of a list instead of being
typed

the game folder carries **789 generic CC0 placeholder pictures** the texture
browser has something in it a material can be picked with the mouse instead of
typed they are free to use n free to change they are placeholders the
game's own surfaces are made by hand in Godot the full list is in
`tools/trenchbroom/README.md`

### the four steps

1. **ask for a starter map.** tell me the section id n I make one:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.03 --out maps/P1_03.map
   ```

it is a room the points the section needs a comment at the top that says what
every name means

teh base map is already here `maps/P1_02.map` is a room with a floor n four
walls, drawn in TrenchBroom it is the same file as the `initial_valve.map`
inside the game folder a new map in TrenchBroom starts from that room

2. **draw.** open `maps/P1_02.map` in TrenchBroom, or start a new map from
 the WindShear game pull out the brushes for the floor, the walls n the
 platforms move the points where they belong save

 the names the converter reads are in `tools/trenchbroom/README.md` the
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

a brush says what it is by the material on it as well `floor`, `wall`,
`platform` or `ramp` then `surface`, `deep`, `charcoal` or `glow` for the
material it wears the material names are **tags** every one of the sixteen
names has a generic CC0 picture in the game folder u can see what u
picked the game reads the tag n draws its own texture

3. **convert.** tell me it is saved n I run:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02 --overwrite
   ```

 it writes `data/sections/cP1/sP1_02.tscn` n the JSON beside it, n
 prints a report of what it did

 **a section that is already there is never written over** unless
 `--overwrite` is typed that is the same rule the editor dock follows, n
 the test suite checks both

4. **play it.** press **F5** the first-person view loads the section n puts
 the player at its start checkpoint u are standing in the room u drew
 or open `data/sections/cP1/sP1_02.tscn` n look at it in the editor

### what a slope becomes

the kit a section is built from is made of boxes this is the part that
matters a box comes out as a block of exactly the same size a wedge, one
slanted face n five square ones, comes out as a **ramp** the surface of the
ramp lies on the slope u drew anything else comes out as the box around it,
n the report says so

### the units

the map is in map units n the game is in metres thirty-two units is a metre,
which is Quake's world north in the map is the other way round in Godot a yaw
is ninety degrees different

## making a section

the **level tools** panel is at the bottom of the editor, next to output n
debugger it has five buttons n a box to type in :)

there are two ways to make a section **draw the base in TrenchBroom** n let
the converter turn it into a section taht is the way a whole room is made or
build it out of the pieces in `world/kit/` in the editor that is the way a
single piece is placed n nudged the dock is for the second one

1. type the section id, `2.01` for example
2. press **create section scene** the scene appears in
 `data/sections/c2/s2_01.tscn` a room, a section trigger, the checkpoints,
 the split marker n the gates teh schedule asks for them it opens in
 front of u
3. lay the room out with the pieces in `world/kit/` drag one in, type its size
 in the Inspector, move it teh mesh n the collision follow
4. place the points each point is named after the id it has in the data
 `P1.01.gate_01` is the gate the schedule calls `P1.01.gate_01`
5. press **export section data** in the Inspector of the section root or
 **export sections** in the dock

**check sections** tells u whether the data still matches the scenes the
build does the same thing a forgotten export is a failed build instead of a
surprise in the game :)

### two rules that protect your work

**a scene that is already there is never written over.** pressing
**create section scene** on a section u already made opens it instead of
replacing it the builder refuses to write over a file that exists the test
suite checks that it does there is no undo for a file

**renaming a section is one button.** the name, the difficulty n the par time
live in the section root n in `data/sections/index.json` the two have to
agree change the name in the Inspector type the id in the dock n press
**update the index** the index hears about it u never open the JSON by
hand only the one entry in the file is rewritten the other 299 are left byte
for byte alone

the pieces in `world/kit/` are yours change `floor.tscn` n every floor in
the game changes with it :D

## making a sandbox

a sandbox is a test rig: a room u build to try the movement out it is not
part of the campaign it has its own id, its own folder n its own registry
`data/sandboxes/README.md` has the naming n the rules

1. type the sandbox id, `SB.01` for example the prefix is capital letters n
 it may not be a campaign chapter
2. press **create sandbox scene** the registry gets the entry the scene
 appears in `data/sandboxes/` it has a room, a section trigger, the two
 checkpoints n the split marker it opens in front of u
3. lay the room out wiht the pieces in `world/kit/`, exactly as u would a
 campaign section
4. press **export sections** in the dock

**update the index** copies the name out of the scene root n into the sandbox
registry only when the id is a sandbox id :)

## playing your section

open `world/fps/fps_view.tscn` n press **F6** the section id is a string in
the Inspector change it, press **F6** again u are in another section a
sandbox id works there too

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `Esc` | give the mouse back |

u start at the **start checkpoint**, so that checkpoint is where the feet go
put it where u want the player to begin

the HUD is a dot in the middle of the screen the line at the top with the
section, speed n peak is not built yet :)

## the UI kit

the look lives in `ui/theme/windshear_theme.tres` the pieces live in
`ui/kit/`

both of those folders are gone with the interface `docs/architecture.md` has
the shape of it n `docs/VISUAL_WORKFLOW.md` has how to put it back the way
of working is the same

a control picks a style in the Inspector, under **theme**, **type variation**:
`WsTitle`, `WsHeading`, `WsCaption`, `WsValue` n `WsPanel` that is how a
screen gets the look without carrying its own colours :)

drag a piece from `ui/kit/` into your screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

to add a row to a panel, right-click the instance in the scene tree turn on
**editable children** then drop your rows into the **content** box

the font sizes are 8, 9, 10, 11, 12 n 30. the buffer is 480 by 270, so
nothing may be wider or taller than that the suite checks both :D

a pause menu is a canvas layer with **process mode** set to **always** the HUD
is **Pausable** that is the whole trick to pausing

## the pixel density

the look of the game is a **low pixel density** the picture is drawn into a
480×270 buffer n blown up with nearest-neighbour filtering every pixel is a
big square block

that is the whole effect, n it is not a console emulation there is no vertex
wobble, no swimming texture, no five-bit colour n no dither those were tried
n taken out again the wobble bent teh walls the colour depth made the dark
walls disappear into the sky :)

u do not have to do anything to it the numbers live in
`addons/windshear/render/ws_pixel_density.gd` the project settings say the
same thing the game pins the window to the buffer when it boots an editor
that rewrites the settings cannot change the look behind your back

the shader is the other half: what a surface is made of a colour, an optional
texture n an optional glow see "making a material by hand" below

## decorating the GUI by hand

a screen is a normal Godot scene nothing about it is generated :)

colours n borders live in `ui/theme/windshear_theme.tres` double-click it in
the FileSystem dock the theme editor opens along the bottom of the screen

for `Button`, edit *normal*, *Hover* n *Pressed* those are `StyleBoxFlat`
resources, so u can change `bg_color`, `border_color`, `border_width_*` n
`corner_radius_*` `Label` has a `font_color` the `PanelContainer` entry
called *panel* is the settings panel's background, n `HSlider` gives u the
grabber n bar

every control inherits from teh theme, so a change there lands on all of them
when u want one control to differ, select it n use *Inspector → theme
overrides* the title n footer already get their own sizes that way :D

layout lives in the screen scene drag nodes or edit their offsets in teh
Inspector the names are readable, which helps: `Title`, `Subtitle`,
`Buttons/NewRun`, `SettingsPanel/Margin/Column`

fonts are another manual job there are no font files in the repo yet, so the
game uses Godot's default drop a `.ttf` or `.otf` into `assets/fonts/` n
Godot imports it on its own open `ui/theme/windshear_theme.tres` add a *font*
entry in the theme editor set it as teh theme's default font, or assign it to
`Button` n `Label` separately set the sizes in the same panel the sizes in
use right now are 8, 9, 10, 11 n 30 px

the icon, `assets/icon.svg` n `assets/icon.png`, is the project icon n the
menu's title art it is your own art, in both a vector n a picture leave it
alone, n nothing regenerates it if u want a new one, replace those files
with your new art yourself :)

## making a material by hand

the sections are made of four materials, all in `assets/materials/`:

| file | use |
| --- | --- |
| `surface.tres` | the plain one. start here for new surfaces |
| `charcoal.tres` | main walls and platforms |
| `deep.tres` | recesses and the floor |
| `glow.tres` | the blue wayfinding strips |

they all use `addons/windshear/render/ws_surface.gdshader` it is a plain lit
surface a colour, an optional texture n an optional glow nothing more

to dress a surface, select a `MeshInstance3D` in the scene go to *Inspector →
geometry → material override → quick load* pick one of the `.tres` files in
`assets/materials/` for a texture, tick *use Albedo texture* on the material
drop the texture into *Albedo texture* set *Albedo Color* to tint it :)

to make a new one, right-click `assets/materials/` in the FileSystem dock
choose *new resource…* → *ShaderMaterial* point its shader at
`ws_surface.gdshader` save it in the same folder it turns up in *quick load*
like the others

the part that matters: a material is a **file** not an inline block buried in
the scene a file can be reused, edited once n updated everywhere, n it
survives a scene rewrite the test suite checks taht every surface points at a
file under `assets/` it uses teh surface shader a stray inline material fails
CI

## the light of a section

u do not light a map the first-person view lights it for u, the same way
in every section :)

| | |
| --- | --- |
| the sun | a `DirectionalLight3D` in `world/fps/fps_view.tscn`, the key light, and the only one that makes a shape |
| the fill light | the ambient colour of `assets/environments/section_light.tres`, what keeps a wall turned away from the sun from being black |
| the sky | the background colour of the same file |

if a surface u drew comes out black, it is not the material it is a surface
that turned away from the sun the fill light is what gives it its shape
change the environment file n every section changes with it

a room made of one material has no depth in it so the mapper's converter gives
each shape a material of its own teh floor wears the deep material the walls
wear charcoal the things u stand on wear the bright surface say the
material in the brush name when u want a different one `floor_glow` is a
floor that glows

## resolution and scaling

in *project settings → display → window*:

| setting | value | why |
| --- | --- | --- |
| viewport width / height | 480 / 270 | the internal buffer. every pixel of the game is one of these |
| window width / height override | 960 / 540 | exactly 2× the buffer |
| stretch mode | `canvas_items` | scales the canvas, not the 3D buffer |
| stretch aspect | `keep` | no stretching, letterboxed instead |

960×540 is 2× 480×270, so every internal pixel lands on a clean 2×2 block
1440×810 (3×) n 1920×1080 (4×) behave the same way 1280×720 does not: it is
2.67×, so the last row n column get squeezed unevenly if u want a bigger
window, pick a multiple

the game pins these at boot anyway (`WsPixelDensity.apply()`) a setting that
gets rewritten by an editor does not change the look if u want a different
density on purpose, u change three files
`addons/windshear/render/ws_pixel_density.gd` **n** the settings above
**n** `TECH_SPEC.md` §1. the suite checks that all three agree

*project settings → Rendering → textures → canvas textures → default texture
filter* has to stay on **Nearest** linear filtering blurs the pixel grid n
undoes the whole look :)

## leave these alone

`addons/windshear/core/ws_tuning.gd` holds every movement number they are
locked by `TECH_SPEC.md` §3 n asserted by `tests/test_tuning.gd` change one
n teh build fails, which is the point

`addons/windshear/core/ws_tweak.gd` is the table of live overrides it sits on
top of the canonical numbers a tuned number is not canon until somebody
writes it into the code n the spec

the `[input]` section of `project.godot` is generated by
`tools/setup_input_map.gd` never hand-edit it the generator also removes
retired actions, so a renamed action cannot leave an old binding behind :)

leave the tests alone too if a test is wrong, say so n change the design
first

everything else in `world/` n `assets/` is yours
