# controls

the defaults, and why they are what they are.

> **state of this page.** it describes the stage-one build. the game content
> it names — the menu, the HUD, the rooms and the test maps — has been
> removed, and the project is a clean base. `START_HERE.md` says where the
> project is now.

---

## the short version

| | |
| --- | --- |
| walk forward / back | `W` / `S` |
| strafe left / right | `A` / `D` |
| slide | `Ctrl` |
| jump | `Space` |
| wall-jump | jump while sliding against a wall |
| ledge grab | `Q` |
| interact | `E` |
| Filament | `F` |
| primary fire | left mouse button |
| alt fire | right mouse button |
| camera | the mouse |

the wall-jump chain is three long. slide into a wall, press jump while the
touch is still armed, and you get a boost and a launch. do it three times in a
row and the chain is done. the `wall_kiss_chain` Fracture takes it to five,
which is where the old 18.0 m/s ceiling went.

## why the mouse does the camera and nothing else

the mouse is the camera, so the mouse is already in the hand that is pointing
at the thing you want to shoot. the triggers go there too. everything the
player does with their left hand is on the keyboard. the keyboard carries
movement and the mouse carries aim.

the keyboard does not carry the camera, and it used to. the arrows turned and
tilted it, and `W` and `S` tilted it as well. that gave the camera two owners
and they spent the whole run arguing. if you are on the mouse, the mouse
should be the entire camera. if you are on a pad, the right stick should be
the entire camera. the keyboard route is gone.

that leaves WASD as a normal walk-around cluster, which is what it always
wanted to be. `W` and `S` walk forward and back along the camera's facing, and
`A` and `D` strafe across it. turning the mouse turns the camera, and the walk
follows the camera. there is no fixed forward axis any more. forward is
wherever you are looking.

I changed my mind about this one. the game started as a side-on 2.5D thing,
and side-on has no forward and no back, so `W` and `S` were sitting on jump
and slide. that was a clever answer to a problem I made for myself. full 3D
walk-around is the honest answer, and the whole keyboard can do the obvious
thing.

if you would rather keep both hands on the arrows, that is what remapping is
for. the defaults just do not ask you to.

I have been asked for a keyboard fire binding more than once. there is not one
in the defaults, because the mouse is doing the camera and a second job on the
same hand is the whole point of the layout. if you need it, the input map is
editable and `tools/setup_input_map.gd` is the file to edit.

## the mouse is locked in the middle

this is what the game does, and it is built. `world/fps/fps_view.tscn` is the
main scene, and `docs/FPS_VIEW.md` says how it is put together.

while a run is on, the mouse is captured. the pointer is gone, it cannot leave
the window, and the middle of the screen is where the mouse always is. a
small dot sits in that middle, and it is the crosshair. it is where you are
aiming.

**Esc** gives the cursor back, because the menu needs it. the menu gives it
back again when a run starts.

on a pad nothing is captured and nothing is locked, because there is no
pointer to lock. the right stick looks, exactly as it does now.

## the rest of the keyboard

| | |
| --- | --- |
| Reload | `C` |
| use item | `B` |
| next weapon | `V`, or the mouse wheel |
| back to the spawn | `R` |
| splits | `Tab` |
| mechanics reference | `F1`, or `H` |

Reload, use item and weapon cycling were not part of the original scheme. the
arsenal grew seven guns and five items after that scheme was written, and
those three need somewhere to live. they are on the keyboard because they are
secondary verbs and the primary ones are already busy.

## the gamepad

| | |
| --- | --- |
| move | left stick, d-pad |
| camera | right stick |
| jump | a |
| slide | b |
| ledge grab | X |
| interact | Y |
| Filament | right shoulder |
| primary fire | right trigger |
| alt fire | left trigger |
| use item | d-pad up |
| Reload | d-pad down |
| next weapon | right stick click |
| back / splits / reference | back, start, guide |

the left stick moves and the right stick looks, so the two never fight over the
same axis. the left stick walks the same way the keyboard does. push it forward
and Lancer walks away from the camera.

## remapping

the bindings live in `project.godot` under `[input]`, and they are meant to be
edited. the generator, `tools/setup_input_map.gd`, writes that section, so if
you change a binding by hand, change it in the generator too, or the next
person who runs the generator will quietly undo your work.

the generator also deletes actions that are no longer in its table. an old
action used to sit in `project.godot` forever after it was renamed, which is
how you end up with two names for one thing and no way to tell which one the
game is reading.

`tests/test_input_map.gd` checks the scheme itself: that every action except
the two triggers and the stick look has a key, that the triggers are on the
mouse buttons they are supposed to be on, that `A` is `A`, that `W` walks
forward, that `S` walks back, and that neither of them is still hiding on jump
or slide. it also checks that the head reads the mouse and the stick and no
key at all, and that nothing claims the arrow keys, because a stray arrow
binding is exactly how the old keyboard camera would come back.

it also checks that nothing new turns up in the map without a keyboard
binding. I added that one after a new action landed in `project.godot` with a
gamepad binding and nothing else, and nobody noticed for a month.
