# Authoring by Hand

It is evident that everything in here is done in the Godot editor with the mouse: no code, no command line, no regeneration step. If a change needs a script, it belongs in a different document.

Read this one if the editor came up empty and you closed it.

Nothing here is a generated asset. The icon, the theme and the screens are all files you open and edit.

The icon is **yours**. `assets/icon.svg` is your own vector of it, and `assets/icon.png` is your own picture. Those two files are the one thing in the repository nobody regenerates: there is no script that writes them. If you want a new icon, make a new picture and replace them yourself.

## The Empty Editor

`.godot/` is not in the repository. It is a cache Godot builds on import, and there is nothing in there that belongs in git. A fresh clone gives you a `project.godot` with no imported assets, no class cache and no thumbnails.

Godot also does not open a folder; it opens a project. Until it has imported one, it has nothing to show you.

There are two ways to fix that. From the project manager, open Godot, click *import*, browse to the `project.godot` inside your clone, and press *import & edit*. Godot imports everything and opens the editor with a populated FileSystem dock.

Or from a terminal, if you would rather:

```bash
godot --headless --editor --quit-after 20 --path /path/to/windshear
```

That imports without opening a window, and then you can launch the editor normally.

Either way, the FileSystem dock eventually shows `addons/`, `assets/`, `data/`, `docs/`, `maps/`, `tests/`, `tools/` and `world/`. If it does not, use *project → Reload current project* and give it a minute. The first import is slower than every import after it.

## Launching

```bash
godot --path /path/to/windshear --editor   # the editor
godot --path /path/to/windshear            # the game
```

**F5** runs the project. The main scene is `world/fps/fps_view.tscn` — the first-person view, with the mouse locked in the middle and the room to look at. **F6** runs whichever scene is open in the editor, which is the way into anything else you build. Make a scene you want the game to start in and set it in *project settings → Application → run → main scene*.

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

**F5** runs the view. The camera is on the eye, the mouse is captured and locked to the middle of the screen, and a dot in the middle of the frame is the crosshair.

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

The mouse does the camera and both triggers. It is already in your hand, pointing at the target. Everything else is on the keyboard, and the keyboard leaves the camera alone. `W` and `S` walk forward and back, `A` and `D` strafe, and the walk follows the camera. Click into the window if the mouse is captured; Escape lets it go.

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

The wall-jump is not a separate button: slide into a wall and press jump while the touch is armed. The base chain is three wall-jumps and tops out at 16.4 m/s, and the shipped `wall_kiss_chain` Fracture takes the chain to five and the ceiling to 18.0 m/s.

The full control table is in `docs/CONTROLS.md`.

`docs/FPS_VIEW.md` is the ground plan for the view. It says where the camera, the head, the HUD and the settings live, which numbers to move, and what to write down when the view changes.

`docs/VISUAL_WORKFLOW.md` is the whole picture: where every piece of the game is made, and which parts still need a script.

## Drawing the Base of a Map

The base of a section is drawn in **TrenchBroom** — the floor, the walls, the platforms, the slopes and the points. It is the modern Hammer: a 2D grid and a 3D view side by side, brushes you pull out of the room, point entities you drop in, and a text `.map` file you can read in a diff.

TrenchBroom is a drawing tool here, not a level editor for the whole game. The game's **textures** are made in Godot, the **screens** are Godot scenes, and the **story** is plain JSON. Nothing about the map is textured in TrenchBroom.

It is already installed at `~/Applications/TrenchBroom.AppImage`, and there is a menu entry for it. The WindShear game is installed beside it, and **File → New map** offers **WindShear**, so the entities come out of a list instead of being typed.

The game folder carries **789 generic CC0 placeholder pictures**, so the texture browser has something in it and a material can be picked with the mouse instead of typed. They are free to use and free to change, and they are placeholders: the game's own surfaces are made by hand in Godot. The full list is in `tools/trenchbroom/README.md`.

### The Four Steps

1. **Ask for a starter map.** Tell me the section id and I make one:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --template P1.03 --out maps/P1_03.map
   ```

   It is a room with the points the section needs, plus a comment at the top that says what every name means.

   The base map is already here. `maps/P1_02.map` is a room with a floor and four walls, drawn in TrenchBroom. It is the same file as the `initial_valve.map` inside the game folder, so a new map in TrenchBroom starts from that room.

2. **Draw.** Open `maps/P1_02.map` in TrenchBroom, or start a new map from the WindShear game. Pull out the brushes for the floor, the walls and the platforms, and move the points where they belong. Save.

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

   A brush also says what it is by the material on it — `floor`, `wall`, `platform` or `ramp` — followed by `surface`, `deep`, `charcoal` or `glow` for the material it wears. The material names are **tags**: every one of the sixteen names has a generic CC0 picture in the game folder, so you can see what you picked, and the game reads the tag and draws its own texture.

3. **Convert.** Tell me it is saved and I run:

   ```bash
   godot --headless --path . --script res://tools/trenchbroom/import_map.gd -- \
       --map maps/P1_02.map --section P1.02 --overwrite
   ```

   It writes `data/sections/cP1/sP1_02.tscn` and the JSON beside it, and prints a report of what it did.

   **A section that is already there is never written over** unless `--overwrite` is typed. That is the same rule the editor dock follows, and the test suite checks both.

4. **Play it.** Press **F5**. The first-person view loads the section and puts the player at its start checkpoint, so you are standing in the room you drew. Or open `data/sections/cP1/sP1_02.tscn` and look at it in the editor.

### What a Slope Becomes

The kit a section is built from is made of boxes, and this is the part that matters. A box comes out as a block of exactly the same size. A wedge — one slanted face and five square ones — comes out as a **ramp**, with the surface of the ramp lying on the slope you drew. Anything else comes out as the box around it, and the report says so.

### The Units

The map is in map units and the game is in metres. Thirty-two units is a metre, which is Quake's world north. In the map the other direction is up, so the axes land differently in Godot and a yaw is ninety degrees different.

## Making a Section

The **level tools** panel sits at the bottom of the editor, next to output and debugger. It has five buttons and a box to type in.

There are two ways to make a section. **Draw the base in TrenchBroom** and let the converter turn it into a section — that is how a whole room is made. Or build it out of the pieces in `world/kit/` in the editor — that is how a single piece is placed and nudged. The dock is for the second one.

1. Type the section id, `2.01` for example.
2. Press **create section scene**. The scene appears in `data/sections/c2/s2_01.tscn` — a room, a section trigger, the checkpoints, the split marker and the gates the schedule asks for — and it opens in front of you.
3. Lay the room out with the pieces in `world/kit/`. Drag one in, type its size in the Inspector, and move it. The mesh and the collision follow.
4. Place the points. Each point is named after the id it has in the data: `P1.01.gate_01` is the gate the schedule calls `P1.01.gate_01`.
5. Press **export section data** in the Inspector of the section root, or press **export sections** in the dock.

**Check sections** tells you whether the data still matches the scenes, and the build does the same thing. A forgotten export becomes a failed build instead of a surprise in the game.

### Two Rules That Protect Your Work

**A scene that is already there is never written over.** Pressing **create section scene** on a section you already made opens it instead of replacing it. The builder refuses to write over a file that exists, and the test suite checks that it does. There is no undo for a file.

**Renaming a section is one button.** The name, the difficulty and the par time live in the section root and in `data/sections/index.json`, and the two have to agree. Change the name in the Inspector, type the id in the dock, and press **update the index**. The index hears about it, so you never open the JSON by hand. Only the one entry in the file is rewritten; the other 299 are left byte-for-byte alone.

The pieces in `world/kit/` are yours. Change `floor.tscn` and every floor in the game changes with it.

## Making a Sandbox

A sandbox is a test rig — a room you build to try the movement out. It is not part of the campaign: it has its own id, its own folder and its own registry. `data/sandboxes/README.md` has the naming and the rules.

1. Type the sandbox id, `SB.01` for example. The prefix is capital letters, and it may not be a campaign chapter.
2. Press **create sandbox scene**. The registry gets the entry, the scene appears in `data/sandboxes/` — a room, a section trigger, the two checkpoints and the split marker — and it opens in front of you.
3. Lay the room out with the pieces in `world/kit/`, exactly as you would a campaign section.
4. Press **export sections** in the dock.

**Update the index** copies the name out of the scene root and into the sandbox registry, but only when the id is a sandbox id.

## Playing Your Section

Open `world/fps/fps_view.tscn` and press **F6**. The section id is a string in the Inspector: change it, press **F6** again, and you are in another section. A sandbox id works there too.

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

The look lives in `ui/theme/windshear_theme.tres`, and the pieces live in `ui/kit/`.

Both of those folders are gone with the interface. `docs/architecture.md` has the shape of it, and `docs/VISUAL_WORKFLOW.md` has how to put it back. The way of working is the same.

A control picks a style in the Inspector, under **theme**, **type variation**: `WsTitle`, `WsHeading`, `WsCaption`, `WsValue` and `WsPanel`. That is how a screen gets the look without carrying its own colours.

Drag a piece from `ui/kit/` into your screen:

| piece | what it is |
| --- | --- |
| `ws_heading.tscn` | a blue heading |
| `ws_button.tscn` | a button with the right height |
| `ws_row.tscn` | a label on the left, a value on the right |
| `ws_divider.tscn` | a thin rule |
| `ws_panel.tscn` | a panel with a title and a box to fill |

To add a row to a panel, right-click the instance in the scene tree, turn on **editable children**, and drop your rows into the **content** box.

The font sizes are 8, 9, 10, 11, 12 and 30. The buffer is 480 by 270, so nothing may be wider or taller than that, and the suite checks both.

A pause menu is a canvas layer with **process mode** set to **always**, and the HUD is **Pausable**. That is the whole trick to pausing.

## The Pixel Density

The look of the game is a **low pixel density**. The picture is drawn into a 480×270 buffer and blown up with nearest-neighbour filtering, so every pixel is a big square block.

That is the whole effect, and it is not a console emulation. There is no vertex wobble, no swimming texture, no five-bit colour and no dither. Those were tried and taken out again: the wobble bent the walls, and the colour depth made the dark walls disappear into the sky.

You do not have to do anything to it. The numbers live in `addons/windshear/render/ws_pixel_density.gd`, the project settings say the same thing, and the game pins the window to the buffer when it boots. An editor that rewrites the settings cannot change the look behind your back.

The shader is the other half — what a surface is made of: a colour, an optional texture and an optional glow. See "making a material by hand" below.

## Decorating the GUI by Hand

A screen is a normal Godot scene. Nothing about it is generated.

Colours and borders live in `ui/theme/windshear_theme.tres`. Double-click it in the FileSystem dock and the theme editor opens along the bottom of the screen.

For `Button`, edit *normal*, *Hover* and *Pressed*. Those are `StyleBoxFlat` resources, so you can change `bg_color`, `border_color`, `border_width_*`, `corner_radius_*`. `Label` has a `font_color`. The `PanelContainer` entry called *panel* is the settings panel's background, and `HSlider` gives you the grabber and bar.

Every control inherits from the theme, so a change there lands on all of them. When you want one control to differ, select it and use *Inspector → theme overrides*; the title and footer already get their own sizes that way.

Layout lives in the screen scene: drag nodes or edit their offsets in the Inspector. The names are readable, which helps: `Title`, `Subtitle`, `Buttons/NewRun`, `SettingsPanel/Margin/Column`.

Fonts are another manual job. There are no font files in the repo yet, so the game uses Godot's default. Drop a `.ttf` or `.otf` into `assets/fonts/`; Godot imports it on its own. Open `ui/theme/windshear_theme.tres`, add a *font* entry in the theme editor, and set it as the theme's default font or assign it to `Button` and `Label` separately. Set the sizes in the same panel. The sizes in use right now are 8, 9, 10, 11 and 30 px.

The icon, `assets/icon.svg` and `assets/icon.png`, is the project icon and the menu's title art. It is your own art in both a vector and a picture. Leave it alone — nothing regenerates it. If you want a new one, replace those files with your new art yourself.

## Making a Material by Hand

The sections are made of four materials, all in `assets/materials/`:

| file | use |
| --- | --- |
| `surface.tres` | the plain one. Start here for new surfaces |
| `charcoal.tres` | main walls and platforms |
| `deep.tres` | recesses and the floor |
| `glow.tres` | the blue wayfinding strips |

They all use `addons/windshear/render/ws_surface.gdshader`, which is a plain lit surface — a colour, an optional texture and an optional glow. Nothing more.

To dress a surface, select a `MeshInstance3D` in the scene, go to *Inspector → geometry → material override → quick load*, and pick one of the `.tres` files in `assets/materials/`. For a texture, tick *use Albedo texture* on the material, drop the texture into *Albedo texture*, and set *Albedo Color* to tint it.

To make a new one, right-click `assets/materials/` in the FileSystem dock, choose *new resource…* → *ShaderMaterial*, point its shader at `ws_surface.gdshader`, and save it in the same folder. It turns up in *quick load*, like the others.

The part that matters: a material is a **file**, not an inline block buried in the scene. A file can be reused, edited once and updated everywhere, and it survives a scene rewrite. The test suite checks that every surface points at a file under `assets/` using the surface shader. A stray inline material fails CI.

## The Light of a Section

You do not light a map. The first-person view lights it for you, the same way in every section.

| | |
| --- | --- |
| the sun | a `DirectionalLight3D` in `world/fps/fps_view.tscn`, the key light, and the only one that makes a shape |
| the fill light | the ambient colour of `assets/environments/section_light.tres`, what keeps a wall turned away from the sun from being black |
| the sky | the background colour of the same file |

If a surface you drew comes out black, it is not the material: it is a surface that turned away from the sun, and the fill light is what gives it its shape. Change the environment file and every section changes with it.

A room made of one material has no depth in it, so the mapper's converter gives each shape a material of its own: the floor wears the deep material, the walls wear charcoal, and the things you stand on wear the bright surface. Say the material in the brush name when you want a different one — `floor_glow` is a floor that glows.

## Resolution and Scaling

In *project settings → display → window*:

| setting | value | why |
| --- | --- | --- |
| viewport width / height | 480 / 270 | the internal buffer. Every pixel of the game is one of these |
| window width / height override | 960 / 540 | exactly 2× the buffer |
| stretch mode | `canvas_items` | scales the canvas, not the 3D buffer |
| stretch aspect | `keep` | no stretching, letterboxed instead |

960×540 is 2× 480×270, so every internal pixel lands on a clean 2×2 block. 1440×810 (3×) and 1920×1080 (4×) behave the same way. 1280×720 does not — it is 2.67×, so the last row and column get squeezed unevenly. If you want a bigger window, pick a multiple.

The game pins these at boot anyway (`WsPixelDensity.apply()`), so a setting rewritten by an editor does not change the look. If you want a different density on purpose, change three files: `addons/windshear/render/ws_pixel_density.gd`, the settings above, and `TECH_SPEC.md` §1. The suite checks that all three agree.

*project settings → Rendering → textures → canvas textures → default texture filter* has to stay on **Nearest**. Linear filtering blurs the pixel grid and undoes the whole look.

## Leave These Alone

`addons/windshear/core/ws_tuning.gd` holds every movement number. They are locked by `TECH_SPEC.md` §3 and asserted by `tests/test_tuning.gd`, so change one and the build fails — which is the point.

`addons/windshear/core/ws_tweak.gd` is the table of live overrides. It sits on top of the canonical numbers, and a tuned number is not canon until somebody writes it into the code and the spec.

The `[input]` section of `project.godot` is generated by `tools/setup_input_map.gd`. Never hand-edit it. The generator also removes retired actions, so a renamed action cannot leave an old binding behind.

Leave the tests alone too. If a test is wrong, say so and change the design first.

Everything else in `world/` and `assets/` is yours.
