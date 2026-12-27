# Authoring by Hand

It is evident that everything in here is done in the Godot editor with the mouse — no code, no command line, no regeneration step. If a change needs a script, it belongs in a different document.

Read this one if the editor came up empty and you closed it.

Nothing here is a generated asset. The icon, the theme and the screens are all files you open and edit.

The icon is **yours**. `assets/icon.svg` is your own vector of it. `assets/icon.png` is your own picture. Those two files are the one thing in the repository nobody regenerates. There is no script that writes them. If you want a new icon, make a new picture and replace them yourself.

## The Empty Editor

`.godot/` is not in the repository. It is a cache Godot builds on import. There is nothing in there that belongs in git. A fresh clone gives you a `project.godot` with no imported assets, no class cache and no thumbnails.

Godot also does not open a folder — it opens a project. Until it has imported one, it has nothing to show you.

There are two ways to fix that. From the project manager, open Godot, click *import*, browse to the `project.godot` inside your clone, press *import & edit*. Godot imports everything and opens the editor with a populated FileSystem dock.

Or from a terminal, if you would rather:

```bash
godot --headless --editor --quit-after 20 --path /path/to/windshear
```

That imports without opening a window. Then launch the editor normally.

Either way, the FileSystem dock eventually shows `addons/`, `assets/`, `data/`, `docs/`, `maps/`, `tests/`, `tools/` and `world/`. If it does not, use *project → Reload current project* and give it a minute. The first import is slower than every import after it.

## Launching

```bash
godot --path /path/to/windshear --editor   # the editor
godot --path /path/to/windshear            # the game
```

**F5** runs the project. The main scene is `world/fps/fps_view.tscn` — the first-person view, with the mouse locked in the middle and the room to look at. **F6** runs whichever scene is open in the editor. That is the way into anything else you build. Make a scene you want the game to start in. Set it in *project settings → Application → run → main scene*.

## What Is Where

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
assets/icon.svg, assets/icon.png      the project icon. Your art. Do not touch.
addons/windshear/                     the game code
addons/level_tools/                   the editor dock that makes and exports sections
tools/trenchbroom/                    the map converter and the TrenchBroom game
data/                                 sections, schedules, story, all plain JSON
tests/                                the headless suite
docs/                                 everything else
```

The menu, the theme, the UI kit, the movement room and the playground are gone. They are in `git log` if you want to see how they were put together.

## The View and Its Controls

**F5** runs the view. The camera is on the eye. The mouse is captured, locked to the middle of the screen. A dot in the middle of the frame is the crosshair.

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

The mouse does the camera and both triggers. It is already in your hand, pointing at the target. Everything else is on the keyboard, and the keyboard leaves the camera alone. `W` and `S` walk forward and back. `A` and `D` strafe, and the walk follows the camera. Click into the window if the mouse is captured. Escape lets it go.

There are a few extra bindings too:

| action | binding |
| --- | --- |
| reset to the spawn | `R` |
| show splits | `Tab` |
| mechanics reference | `F1` or `H` |
| Reload | `C` |
| use an item | `B` |
| cycle weapons | `V` or the mouse wheel |

The gamepad has its own layout:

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

The wall-jump is not a separate button. Slide into a wall and press jump while the touch is armed. The base chain is three wall-jumps and tops out at 16.4 m/s. The shipped `wall_kiss_chain` Fracture takes the chain to five. The ceiling to 18.0 m/s.

The full control table is in `docs/CONTROLS.md`.

`docs/FPS_VIEW.md` is the ground plan for the view. It says where the camera, the head, the HUD and the settings live — which numbers to move, what to write down when the view changes.

`docs/VISUAL_WORKFLOW.md` is the whole picture — where every piece of the game is made, which parts still need a script.

## Drawing the Base of a Map

The base of a section is drawn in **TrenchBroom** — the floor, the walls, the platforms, the slopes and the points. It is the modern Hammer: a 2D grid and a 3D view side by side. Brushes you pull out of the room. Point entities you drop in. A text `.map` file you can read in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. The game's **textures** are made in Godot. The **screens** are Godot scenes. The **story** is plain JSON. Nothing about the map is textured in TrenchBroom.

It is already installed at `~/Applications/TrenchBroom.AppImage`, and there is a menu entry for it. The WindShear game is installed beside it. **File → New map** offers **WindShear**. The entities come out of a list instead of being typed.

The game folder carries **789 generic CC0 placeholder pictures**. The texture browser has something in it. A material can be picked with the mouse instead of typed. They are free to use and free to change. They are placeholders. The game's own surfaces are made by hand in Godot. The full list is in `tools/trenchbroom/README.md`.

### The Four Steps

1. **Ask for a starter map.** Tell me the section id and I make one:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.03 --out maps/P1_03.map
   ```

   It is a room — the points the section needs, with a comment at the top that says what every name means.

   The base map is already here. `maps/P1_02.map` is a room with a floor and four walls, drawn in TrenchBroom. It is the same file as the `initial_valve.map` inside the game folder. A new map in TrenchBroom starts from that room.

2. **Draw.** Open `maps/P1_02.map` in TrenchBroom, or start a new map from the WindShear game. Pull out the brushes for the floor, the walls and the platforms. Move the points where they belong. Save.

   The names the converter reads are in `tools/trenchbroom/README.md`. The short version:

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

   A brush says what it is by the material on it as well — `floor`, `wall`, `platform` or `ramp`. Then `surface`, `deep`, `charcoal` or `glow` for the material it wears. The material names are **tags**. Every one of the sixteen names has a generic CC0 picture in the game folder. You can see what you picked. The game reads the tag and draws its own texture.

3. **Convert.** Tell me it is saved and I run:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02 --overwrite
   ```

   It writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it. It prints a report of what it did.

   **A section that is already there is never written over** unless `--overwrite` is typed. That is the same rule the editor dock follows. The test suite checks both.

4. **Play it.** Press **F5**. The first-person view loads the section and puts the player at its start checkpoint. You are standing in the room you drew. Or open `data/sections/cP1/sP1_02.tscn` and look at it in the editor.

### What a Slope Becomes

The kit a section is built from is made of boxes. This is the part that matters. A box comes out as a block of exactly the same size. A wedge — one slanted face and five square ones — comes out as a **ramp**. The surface of the ramp lies on the slope you drew. Anything else comes out as the box around it, and the report says so.

### The Units

The map is in map units and the game is in metres. Thirty-two units is a metre — that is Quake's world north. In the map is the other way round in Godot. A yaw is ninety degrees different.

## Making a Section

The **level tools** panel is at the bottom of the editor, next to output and debugger. It has five buttons and a box to type in.

There are two ways to make a section. **Draw the base in TrenchBroom** and let the converter turn it into a section — that is the way a whole room is made. Or build it out of the pieces in `world/kit/` in the editor — that is the way a single piece is placed and nudged. The dock is for the second one.

1. Type the section id, `2.01` for example.
2. Press **create section scene**. The scene appears in `data/sections/c2/s2_01.tscn` — a room, a section trigger, the checkpoints, the split marker and the gates the schedule asks for them. It opens in front of you.
3. Lay the room out with the pieces in `world/kit/`. Drag one in. Type its size in the Inspector. Move it. The mesh and the collision follow.
4. Place the points. Each point is named after the id it has in the data. `P1.01.gate_01` is the gate the schedule calls `P1.01.gate_01`.
5. Press **export section data** in the Inspector of the section root, or press **export sections** in the dock.

**Check sections** tells you whether the data still matches the scenes. The build does the same thing. A forgotten export is a failed build instead of a surprise in the game.

### Two Rules That Protect Your Work

**A scene that is already there is never written over.** Pressing **create section scene** on a section you already made opens it instead of replacing it. The builder refuses to write over a file that exists. The test suite checks that it does. There is no undo for a file.

**Renaming a section is one button.** The name, the difficulty and the par time live in the section root and in `data/sections/index.json`. The two have to agree. Change the name in the Inspector. Type the id in the dock. Press **update the index**. The index hears about it. You never open the JSON by hand. Only the one entry in the file is rewritten. The other 299 are left byte-for-byte alone.

The pieces in `world/kit/` are yours. Change `floor.tscn` and every floor in the game changes with it.

## Making a Sandbox

A sandbox is a test rig — a room you build to try the movement out. It is not part of the campaign. It has its own id, its own folder and its own registry. `data/sandboxes/README.md` has the naming and the rules.

1. Type the sandbox id, `SB.01` for example. The prefix is capital letters. It may not be a campaign chapter.
2. Press **create sandbox scene**. The registry gets the entry. The scene appears in `data/sandboxes/` — it has a room, a section trigger, the two checkpoints and the split marker. It opens in front of you.
3. Lay the room out with the pieces in `world/kit/`, exactly as you would a campaign section.
4. Press **export sections** in the dock.

**Update the index** copies the name out of the scene root and into the sandbox registry — only when the id is a sandbox id.

## Playing Your Section

Open `world/fps/fps_view.tscn` and press **F6**. The section id is a string in the Inspector. Change it. Press **F6** again. You are in another section. A sandbox id works there too.

| | |
| --- | --- |
| `W` `A` `S` `D` | walk, camera-relative |
| `Ctrl` | slide |
| `Space` | jump |
| mouse | camera |
| `Esc` | give the mouse back |

You start at the **start checkpoint**, so that checkpoint is where the feet go. Put it where you want the player to begin.

The HUD is a dot in the middle of the screen. The line at the top with the section, speed and peak is not built yet.

## The UI Kit

The look lives in `ui/theme/windshear_theme.tres`. The pieces live in `ui/kit/`.

Both of those folders are gone with the interface. `docs/architecture.md` has the shape of it. `docs/VISUAL_WORKFLOW.md` has how to put it back. The way of working is the same.

A control picks a style in the Inspector, under **theme**, **type variation**: `WsTitle`, `WsHeading`, `WsCaption`, `WsValue` and `WsPanel`. That is how a screen gets the look without carrying its own colours.

Drag a piece from `ui/kit/` into your screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

To add a row to a panel, right-click the instance in the scene tree. Turn on **editable children**. Then drop your rows into the **content** box.

The font sizes are 8, 9, 10, 11, 12 and 30. The buffer is 480 by 270, so nothing may be wider or taller than that. The suite checks both.

A pause menu is a canvas layer with **process mode** set to **always**. The HUD is **Pausable**. That is the whole trick to pausing.

## The Pixel Density

The look of the game is a **low pixel density**. The picture is drawn into a 480×270 buffer and blown up with nearest-neighbour filtering. Every pixel is a big square block.

That is the whole effect, and it is not a console emulation. There is no vertex wobble, no swimming texture, no five-bit colour and no dither. Those were tried and taken out again. The wobble bent the walls. The colour depth made the dark walls disappear into the sky.

You do not have to do anything to it. The numbers live in `addons/windshear/render/ws_pixel_density.gd`. The project settings say the same thing. The game pins the window to the buffer when it boots. An editor that rewrites the settings cannot change the look behind your back.

The shader is the other half — what a surface is made of. A colour, an optional texture and an optional glow. See "making a material by hand" below.

## Decorating the GUI by Hand

A screen is a normal Godot scene. Nothing about it is generated.

Colours and borders live in `ui/theme/windshear_theme.tres`. Double-click it in the FileSystem dock. The theme editor opens along the bottom of the screen.

For `Button`, edit *normal*, *Hover* and *Pressed*. Those are `StyleBoxFlat` resources, so you can change `bg_color`, `border_color`, `border_width_*`, `corner_radius_*`. `Label` has a `font_color`. The `PanelContainer` entry called *panel* is the settings panel's background. `HSlider` gives you the grabber and bar.

Every control inherits from the theme, so a change there lands on all of them. When you want one control to differ, select it and use *Inspector → theme overrides*. The title and footer already get their own sizes that way.

Layout lives in the screen scene. Drag nodes or edit their offsets in the Inspector. The names are readable, which helps: `Title`, `Subtitle`, `Buttons/NewRun`, `SettingsPanel/Margin/Column`.

Fonts are another manual job. There are no font files in the repo yet, so the game uses Godot's default. Drop a `.ttf` or `.otf` into `assets/fonts/`. Godot imports it on its own. Open `ui/theme/windshear_theme.tres`. Add a *font* entry in the theme editor. Set it as the theme's default font, or assign it to `Button` and `Label` separately. Set the sizes in the same panel. The sizes in use right now are 8, 9, 10, 11 and 30 px.

The icon, `assets/icon.svg` and `assets/icon.png`, is the project icon and the menu's title art. It is your own art, in both a vector and a picture. Leave it alone. Nothing regenerates it. If you want a new one, replace those files with your new art yourself.

## Making a Material by Hand

The sections are made of four materials, all in `assets/materials/`:

| file | use |
| --- | --- |
| `surface.tres` | the plain one. Start here for new surfaces |
| `charcoal.tres` | main walls and platforms |
| `deep.tres` | recesses and the floor |
| `glow.tres` | the blue wayfinding strips |

They all use `addons/windshear/render/ws_surface.gdshader`. It is a plain lit surface — a colour, an optional texture and an optional glow. Nothing more.

To dress a surface, select a `MeshInstance3D` in the scene. Go to *Inspector → geometry → material override → quick load*. Pick one of the `.tres` files in `assets/materials/`. For a texture, tick *use Albedo texture* on the material. Drop the texture into *Albedo texture*. Set *Albedo Color* to tint it.

To make a new one, right-click `assets/materials/` in the FileSystem dock. Choose *new resource…* → *ShaderMaterial*. Point its shader at `ws_surface.gdshader`. Save it in the same folder. It turns up in *quick load*, like the others.

The part that matters: a material is a **file**, not an inline block buried in the scene. A file can be reused, edited once and updated everywhere, and it survives a scene rewrite. The test suite checks that every surface points at a file under `assets/` — it uses the surface shader. A stray inline material fails CI.

## The Light of a Section

You do not light a map. The first-person view lights it for you, the same way in every section.

| | |
| --- | --- |
| the sun | a `DirectionalLight3D` in `world/fps/fps_view.tscn`, the key light, and the only one that makes a shape |
| the fill light | the ambient colour of `assets/environments/section_light.tres`, what keeps a wall turned away from the sun from being black |
| the sky | the background colour of the same file |

If a surface you drew comes out black, it is not the material. It is a surface that turned away from the sun. The fill light is what gives it its shape. Change the environment file and every section changes with it.

A room made of one material has no depth in it. So the mapper's converter gives each shape a material of its own. The floor wears the deep material. The walls wear charcoal. The things you stand on wear the bright surface. Say the material in the brush name when you want a different one. `floor_glow` is a floor that glows.

## Resolution and Scaling

In *project settings → display → window*:

| setting | value | why |
| --- | --- | --- |
| viewport width / height | 480 / 270 | the internal buffer. Every pixel of the game is one of these |
| window width / height override | 960 / 540 | exactly 2× the buffer |
| stretch mode | `canvas_items` | scales the canvas, not the 3D buffer |
| stretch aspect | `keep` | no stretching, letterboxed instead |

960×540 is 2× 480×270, so every internal pixel lands on a clean 2×2 block. 1440×810 (3×) and 1920×1080 (4×) behave the same way. 1280×720 does not — it is 2.67×, so the last row and column get squeezed unevenly. If you want a bigger window, pick a multiple.

The game pins these at boot anyway (`WsPixelDensity.apply()`). A setting that gets rewritten by an editor does not change the look. If you want a different density on purpose, you change three files: `addons/windshear/render/ws_pixel_density.gd`, the settings above, and `TECH_SPEC.md` §1. The suite checks that all three agree.

*project settings → Rendering → textures → canvas textures → default texture filter* has to stay on **Nearest**. Linear filtering blurs the pixel grid. It undoes the whole look.

## Leave These Alone

`addons/windshear/core/ws_tuning.gd` holds every movement number. They are locked by `TECH_SPEC.md` §3 and asserted by `tests/test_tuning.gd`. Change one, and the build fails — which is the point.

`addons/windshear/core/ws_tweak.gd` is the table of live overrides. It sits on top of the canonical numbers. A tuned number is not canon until somebody writes it into the code and the spec.

The `[input]` section of `project.godot` is generated by `tools/setup_input_map.gd`. Never hand-edit it. The generator also removes retired actions, so a renamed action cannot leave an old binding behind.

Leave the tests alone too. If a test is wrong, say so and change the design first.

Everything else in `world/` and `assets/` is yours.
