# The first-person view, built by hand

How to build the first-person view in the editor, and what it has to do when
it is finished.

The game is played in first person: the camera is on the eye, the mouse is
locked in the middle of the screen, and a dot sits in the middle of the frame
where the mouse is.

There is no camera rig in the project any more. The old one orbited Lancer
from behind, seven metres back, so you could see the character run, and it
went out with the rest of the game content. You are building the view from
scratch, and this page is the ground plan so that the building does not have
to be archaeology.

---

## What the view is

| | |
| --- | --- |
| Camera | on the eye, at 1.7 m above the feet |
| Look | the mouse, and the right stick on a pad. Nothing on the keyboard turns the camera |
| Mouse | captured while the game is on, so it cannot leave the window |
| Crosshair | a dot in the middle of the frame |
| Field of view | 72° standing still, 82° at top speed, so speed reads as a wider lens |

The numbers live in `addons/windshear/core/ws_tuning.gd` and are pinned by
`TECH_SPEC.md` §3. Read them from there rather than writing them into a
script, so the spec stays true.

---

## The node tree

Build this in the editor. It is a `Node3D` scene with five nodes, and the
tree is the whole design.

```
FPSView (Node3D)          the scene root
├── Player (CharacterBody3D)
│   ├── Collision (CollisionShape3D)   a capsule, radius 0.4, height 1.8
│   └── Head (Node3D)                  the pivot, at the eye
│       └── Camera3D                   the camera, at the pivot
└── HUD (CanvasLayer)
    └── Crosshair (Control)            the dot in the middle
```

Save the scene somewhere you will find it again — `world/fps/fps_view.tscn`
is a good home, and the folder does not exist yet.

### The body

`Player` is a `CharacterBody3D` with a capsule collision shape. The origin of
the body is the middle of the capsule, so the feet are 0.9 m below it. A
spawn point is a place for the feet, so the body is put 0.9 m above it.

### The head

`Head` is the pivot. Put it at `(0, 0.8, 0)` under the body, which is 1.7 m
above the feet: 1.7 − 0.9.

`Camera3D` is a child of `Head` at `(0, 0, 0)`.

This is the part that decides whether the view is first person or an orbit.
**The thing that rotates is the head, and the camera sits on it.** If the
camera is offset from the node that rotates, looking up swings the camera
around the body, and that is the orbit this view must not have.

### The crosshair

`Crosshair` is a `ColorRect` three pixels across:

- anchors 0.5 on both axes, `grow_horizontal = 2`, `grow_vertical = 2`
- offsets from `-2` to `2`
- `mouse_filter = 2`, so it never eats a click
- a colour you like; the theme is gone, so there is nothing to match yet

---

## The two scripts

There are two pieces of behaviour, and both are small.

### Looking around

`Head` turns with the mouse and the right stick:

- `InputEventMouseMotion.relative` gives the movement. Multiply by the mouse
  sensitivity from `ws_tuning.gd` (0.0022 radians per pixel) and turn the
  head.
- The right stick is the same thing over time: `Input.get_axis("look_left",
  "look_right")` and `look_up`/`look_down`, multiplied by the controller
  sensitivity (3.0 radians per second).
- The pitch is clamped to ±80°, so the view never flips over the top.
- A stick pushed down is a positive number, and pushing it down has to tilt
  the camera down, so the vertical axis is negated.

Keep the yaw in a place the body can read it, so the walk can be
camera-relative: `W` walks along the camera's facing and `A` and `D` strafe
across it. `ws_tuning.gd` and `TECH_SPEC.md` §3 hold the movement numbers
that depend on it.

### Locking the mouse

```gdscript
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unlock() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
```

Capture it when the view comes up, and give the cursor back when the menu
comes up. A captured mouse still sends relative movement, so the look code
does not change.

While a menu is open the look should be off, so the room does not spin
behind the panel.

---

## The settings that already exist

`WsGame` (`addons/windshear/core/ws_game.gd`) holds three numbers and saves
them to the user config:

| | |
| --- | --- |
| `mouse_sensitivity` | 0.0022 radians per pixel |
| `controller_sensitivity` | 3.0 radians per second |
| `fov` | 72 degrees |
| `invert_y` | false |

The settings panel that used to edit them is gone with the interface. Read
the numbers from `WsGame` when you build the view, and build a panel later
if you want the player to change them.

---

## What to check

- `godot --path .` and run the scene with F6. The cursor should be gone and
  the dot centred.
- Press **Esc**. The cursor comes back.
- `godot --headless --path . res://tests/run_all.tscn` for the suite.

The suite has no camera suite any more — it went with the rig. Adding one
back is worth doing: hold the pitch clamp, the sensitivity and the field of
view against the numbers in `TECH_SPEC.md` §3, the way the tuning suite
holds the movement.

---

## Writing it down when it is done

- `TECH_SPEC.md` §3 — the camera bullet.
- `docs/CONTROLS.md` — what the mouse does while it is captured.
- `docs/VISUAL_WORKFLOW.md` — where the view sits in the pipeline.
- This page.
