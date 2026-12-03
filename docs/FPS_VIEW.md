# the first-person view

what the view is, how it is put together, and how to debug it.

the game is played in first person: the camera is on the eye, the mouse is
locked in the middle of the screen, and a dot sits in the middle of the frame
where the mouse is.

the view is built. it lives in `world/fps/fps_view.tscn` and it is the main
scene, so **F5** goes straight into it.

---

## what the view is

| | |
| --- | --- |
| camera | on the eye, at 1.7 m above the feet |
| look | the mouse, and the right stick on a pad. nothing on the keyboard turns the camera |
| mouse | captured while the game is on, so it cannot leave the window |
| crosshair | a dot in the middle of the frame |
| field of view | 110° across the picture, and it stays there |

the numbers live in `addons/windshear/core/ws_tuning.gd` and are pinned by
`TECH_SPEC.md` §3. read them from there rather than writing them into a
script, so the spec stays true.

---

## the node tree

```
FPSView (Node3D)          the scene root
├── Player (CharacterBody3D)   the movement controller
│   ├── Collision (CollisionShape3D)   a capsule, radius 0.4, height 1.8
│   └── Head (Node3D)                  the pivot, at the eye
│       └── Camera3D                   the camera, at the pivot
├── HUD (CanvasLayer)
│   └── Crosshair (ColorRect)          the dot in the middle
├── Sun (DirectionalLight3D)           the key light
└── Environment (WorldEnvironment)     the fill light and the sky
```

the room is not in this scene. the view loads a **section**, `P1.02`, the room
the mapper drew in TrenchBroom, through the section manager, and puts the
player at that section's start checkpoint. the section is the room, so the map
and the game are the same thing.

### the section

the view loads its section in `_ready()`:

```gdscript
manager.call("load_section", section_id)
```

and then puts the player at the section's start checkpoint, half a capsule
above it, so the feet are on the floor. the section id is a property on the
view, so a different section is one number in the Inspector.

### the body

`Player` is a `CharacterBody3D` with a capsule collision shape, and it runs
the **movement controller**
(`addons/windshear/movement/lancer_controller.gd`). the origin of the body is
the middle of the capsule, so the feet are 0.9 m below it. a spawn point is a
place for the feet, so the body is put 0.9 m above it.

the body carries the whole movement system: run, strafe, slide, jump, coyote
time, the jump buffer, the air-strafe mini-accel and the wall-kiss chain. the
numbers are in `ws_tuning.gd` and `TECH_SPEC.md` §3, and the suite holds them
there. `docs/movement_reference.md` is the research behind them.

the walk is camera-relative. the controller asks the head where it is looking
and walks along that direction, so `W` walks away from the camera and `A` and
`D` strafe across it. the controller is told which node to ask with one
property on `Player`:

| property | value |
| --- | --- |
| `camera_yaw_node` | `NodePath("Head")` |

the head keeps the heading the walk reads:

```gdscript
head.look_yaw()    # where the camera is looking, in radians
head.look_basis()  # the horizontal direction, as a basis
```

### the head

`Head` is the pivot. it is at `(0, 0.8, 0)` under the body, which is 1.7 m
above the feet: 1.7 − 0.9.

`Camera3D` is a child of `Head` at `(0, 0, 0)`.

this is the part that decides whether the view is first person or an orbit.
**the thing that rotates is the head, and the camera sits on it.** if the
camera is offset from the node that rotates, looking up swings the camera
around the body, and that is the orbit this view must not have.

### the crosshair

`Crosshair` is a `ColorRect` three pixels across:

- anchors 0.5 on both axes, `grow_horizontal = 2`, `grow_vertical = 2`
- offsets from `-1.5` to `1.5`, which is three pixels
- `mouse_filter = 2`, so it never eats a click
- white

the internal resolution is 480×270, so the dot is six by six on the screen.

### the light

two lights, and both of them are needed.

| | |
| --- | --- |
| `Sun` | a `DirectionalLight3D`, rotation `(-55, -30, 0)`, energy 3.5, shadows on, shadow distance 60 m |
| `Environment` | a `WorldEnvironment` on `assets/environments/section_light.tres` |

the **sun** is the key light. it is the only light that makes a shape: the
difference between the face of a wall that points at it and the face that
turns away.

the **fill light** is the ambient light of the environment, a colour of its own
(`0.75, 0.8, 0.95`) at energy 1.5. without it a face turned away from the sun
is pure black, and a black wall against a dark sky is a wall that is not there.
see "the walls that were not there" below.

the sky is the background colour of the same environment, a dark cold
`0.043, 0.051, 0.078`, so the walls read against it.

---

## the three scripts

| file | what it does |
| --- | --- |
| `world/fps/fps_view.gd` | captures the mouse, owns the lens, gives the mouse back on Escape |
| `world/fps/fps_head.gd` | the look: the mouse and the right stick, with the pitch clamped |
| `addons/windshear/movement/lancer_controller.gd` | the body: the whole movement system, from the run to the wall-kiss chain |

there is no `world/fps/fps_player.gd` any more. the body is the controller.

### looking around

`Head` turns with the mouse and the right stick:

- `InputEventMouseMotion.relative` gives the movement. multiply by the mouse
  sensitivity from `ws_tuning.gd` (0.0022 radians per pixel) and turn the head.
- the right stick is the same thing over time: `input.get_axis("look_left",
  "look_right")` and `look_up`/`look_down`, multiplied by the controller
  sensitivity (3.0 radians per second).
- the pitch is clamped to ±80°, so the view never flips over the top.
- a stick pushed down is a positive number, and pushing it down has to tilt the
  camera down, so the vertical axis is negated.

the sensitivity comes from `WsGame` (`addons/windshear/core/ws_game.gd`), which
holds the player's own setting and saves it to the user config. the head asks
the game for the number, and falls back to the tuning table when there is no
game.

### locking the mouse

```gdscript
func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
```

the view captures the mouse when it comes up, gives it back on **Escape**, and
takes it again on a click. a captured mouse still sends relative movement, so
the look code does not change.

while a menu is open the look should be off, so the room does not spin behind
the panel:

```gdscript
view.set_look_enabled(false)
```

### the lens

the lens is 110° and it does not move. the camera keeps the width of the
picture, so 110° is 110° across, the way the old games counted it. Godot
counts down the side by default, and a tall lens bends the walls in towards
the edges of the frame.

the lens is a number in the Inspector on the view, or in
`addons/windshear/core/ws_tuning.gd`. the speed does not touch it.

---

## the settings that already exist

`WsGame` (`addons/windshear/core/ws_game.gd`) holds three numbers and saves
them to the user config:

| | |
| --- | --- |
| `mouse_sensitivity` | 0.0022 radians per pixel |
| `controller_sensitivity` | 3.0 radians per second |
| `fov` | 110 degrees |
| `invert_y` | false |

the settings panel that used to edit them is gone with the interface. read the
numbers from `WsGame` when you build the panel, and build it later if you want
the player to change them.

---

## what to check

- **F5**. the cursor should be gone and the dot centred.
- move the mouse. the view turns, and the world does not swing around the body.
- look up as far as you can. it stops at 80°, and the world does not turn over.
- press **Escape**. the cursor comes back. click and it is gone again.
- the floor is under the feet, the room is lit, and the lens is wide. the room
  is `P1.02`: the floor and the four walls from `maps/P1_02.map`.
- all four walls are there. a wall that has turned away from the sun is dimmer
  than the one in the sun, but it is not black, and it is not the same
  brightness as the sky.
- the walls are straight and they do not shimmer while you look around. the
  shader has no vertex stage at all, so there is nothing left to bend them or
  make them crawl. see "warped walls" and "the flicker" below for the story of
  how it used to go wrong.
- run, slide, jump. the movement is in the body. slide into a wall and press
  jump while the touch is armed. that is the wall-jump boost.

the suite holds the numbers: `tests/test_fps_view.gd` checks the tree, the
capsule, the eye height, the lens, the crosshair, the pitch clamp and the
direction the mouse turns. `tests/test_tuning.gd` pins the numbers against
`TECH_SPEC.md` §3.

```
godot --headless --path . res://tests/run_all.tscn
```

---

## warped walls

**the symptom.** the room is bent. the walls lean, the corners are not square,
and a grey triangle hangs over the sky.

**the cause.** the shader used to snap every vertex to the 480×270 grid. to do
that it divided the clip-space position by `w`:

```glsl
vec2 ndc = clip.xy / clip.w;
```

a vertex **behind the camera** has a negative `w`. dividing by it turns the
position inside out, and the triangle that vertex belongs to is stretched
across the whole screen. a room is mostly made of vertices behind you. the
floor stretches back under your feet, for one. so the stretched triangle covers
the sky and cuts across the walls. that is the warp.

the old code guarded the division with `max(clip.w, 0.0001)`, which turns the
negative `w` into a tiny positive one and makes it worse: the vertex is flung
a long way away instead of being left alone.

**the fix, twice.** first the division was guarded, so only the vertices in
front of the camera were snapped:

```glsl
if (snap > 0.0 && clip.w > 0.0001) {
    vec2 ndc = clip.xy / clip.w;
    ...
}
```

then the whole thing was taken out. the snapping was the wobble of a 1990s
console, and the game is not a 1990s console. it is a low pixel density, and
the buffer does that on its own. the surface shader
(`addons/windshear/render/ws_surface.gdshader`) has **no vertex stage at all**,
so there is nothing left to bend the walls.

`tests/test_surface.gd` holds the shader to it, by reading the shader source:
no vertex stage, no snapping, no global uniform.

**how it was found.** not by reading the shader. the room was rendered to a
picture and measured: the wall's top edge has to be a straight line, and the
sky has to be black. a flat-coloured copy of the same room (no shader) gave
the right picture, and the shader copy did not. the difference was the vertex
stage. the renderer is the only thing that can tell. the headless test runner
uses the dummy renderer, so it can only hold the source to the rule.

---

## the walls that were not there

**the symptom.** two of the four walls were missing. the player looked at a
room with a floor and no sides, and the sky came right down to the floor.

**the cause.** two things, and both of them had to be fixed.

*the room had no fill light.* the sun is a `DirectionalLight3D`, and it only
lights the faces that point at it. a face turned away from it got nothing at
all, and there was no ambient light in the world to make up the difference. the
result was a surface at pure black, against a background that is also nearly
black. the wall was there. there was simply nothing to see.

*the colour depth threw the dark away.* the shader counted the colour steps in
the **linear** space:

```glsl
ALBEDO = clamp(floor((ALBEDO + threshold / levels) * levels) / levels, ...);
```

`color_depth` is five bits, and five is *bits*. thirty-two steps, so
`levels = exp2(color_depth)`. the old code used the number as the steps itself,
which left six, and a surface in shadow was pushed onto the first step and went
black. and even with the right number of steps, a dark material has a linear
brightness near zero, so counting the steps there throws the dark end away.

the framebuffer counted its steps the way the eye sees brightness, so the
shader was changed to count them the same way:

```glsl
float levels = exp2(color_depth);
vec3 perceptual = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2));
perceptual = floor(perceptual * levels + threshold) / levels;
ALBEDO = clamp(pow(clamp(perceptual, vec3(0.0), vec3(1.0)), vec3(2.2)),
        vec3(0.0), vec3(1.0));
```

**the fix.** both halves: the `Environment` node with its fill light, and the
perceptual quantisation with thirty-two steps.

then the quantisation went away altogether, along with the rest of the console
emulation. the fill light stayed, because that one was never about the look. a
room needs a light on the faces the sun cannot reach.

the measured result, four directions around the room: the sky sits at 11–20, a
wall in the fill light at 31–54, a wall in the sun at 79–115 and the floor at
52–78. nothing is black, nothing is clipped.

`tests/test_fps_view.gd` holds the light: the sun burns, the sun casts shadows,
the environment exists, its fill light is a colour of its own, it burns, and it
is not black.

**how it was found.** by measuring, not by looking. the room was rendered and
the pixels were counted: how much of the frame was black, how much was clipped,
and how bright the wall in the fill light was against the sky. a wall that is
the same brightness as the sky is a wall that is not there.

---

## the flicker

**the symptom.** looking around, the geometry and the lighting shimmered. the
walls crawled, and the light on them breathed.

**the cause.** two separate wobbles, one on the geometry and one on the light.

*the geometry.* the vertex snapping is the wobble of the 1990s, and it is also
a flicker. snapping a vertex to the 480×270 grid means the whole triangle
moves a whole pixel every time the view moves by a hair, so a large flat wall
crawls along its edge while the player turns. measured over a quarter of a
degree: the wall's top edge moved 0.96 px on average with the snapping on, and
0.71 px with it off. the whole frame changed by 0.24 against 0.14.

*the light.* a directional light with shadows re-renders its shadow map every
frame, and the shadow edge lands on a different set of pixels for each slightly
different view. with the shadows off, the wall band of the same quarter-degree
turn stopped changing at all: 0.14 with the shadows, 0.00 without.

**the fix.** first the mapmaking materials kept `vertex_snap = 0.0`, so the
mapmaking side of the game was steady while the wobble was still available to
hand-made materials. then the snapping went out of the shader altogether, and
with it the whole crawl: the surface shader has no vertex stage, so the
geometry cannot move a pixel on its own.

the shadows stay on, because a room without shadows has no depth. they are not
what the flicker was: the wall band of the flicker measurement was 0.08 with
the shadows and 0.00 without, and the whole frame was 0.14 against 0.09. most
of the shimmer was the geometry, and the geometry is what was fixed.

`tests/test_surface.gd` holds the shader to it: no vertex stage, no snapping,
no global uniform.

---

## writing it down when it changes

- `TECH_SPEC.md` §3 — the camera table.
- `docs/CONTROLS.md` — what the mouse does while it is captured.
- `docs/VISUAL_WORKFLOW.md` — where the view sits in the pipeline.
- this page.
