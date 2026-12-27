# Controls

Here are the defaults, and here is why they are what they are.

## The Defaults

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

There are numerous reasons why the wall-jump chain is three long, and they all come back to readability. Slide into a wall, press jump while the touch is still armed, and you get a boost and a launch. Do it three times in a row and the chain is done. The `wall_kiss_chain` Fracture takes it to five, and that is where the old 18.0 m/s ceiling went.

## The Mouse

The mouse is the camera. It is already in your hand, pointing at the thing you want to shoot, and the triggers go there too. Everything the player does with their left hand is on the keyboard; the keyboard carries movement, and the mouse carries aim.

The keyboard does not carry the camera, and it used to. The arrows turned it, tilted it, and `W` and `S` tilted it as well. That gave the camera two owners, and they spent the whole run arguing. If you are on the mouse, the mouse should be the entire camera; if you are on a pad, the right stick should be the entire camera. The keyboard route is gone.

That leaves WASD as a normal walk-around cluster, which is what it always wanted to be. `W` and `S` walk forward and back along the camera's facing, and `A` and `D` strafe across it. Turning the mouse turns the camera, the walk follows the camera, and there is no fixed forward axis any more — forward is wherever you are looking.

I changed my mind about this one. The game started as a side-on 2.5D thing, where side-on has no forward and no back, so `W` and `S` were sitting on jump and slide. That was a clever answer to a problem I made for myself. Full 3D walk-around is the honest answer, and the whole keyboard can do the obvious thing.

If you would rather keep both hands on the arrows, that is what remapping is for. The defaults just do not ask you to.

I have been asked for a keyboard fire binding more than once. There is not one in the defaults. The mouse is already doing the camera — a second job on the same hand — and that is the whole point of the layout. If you need it, the input map is editable, and `tools/setup_input_map.gd` is the file to edit.

## The Locked Mouse

This is what the game does, and it is built: `world/fps/fps_view.tscn` is the main scene. `docs/FPS_VIEW.md` says how it is put together.

While a run is on, the mouse is captured. The pointer is gone, it cannot leave the window, and the middle of the screen is where the mouse always is. A small dot sits in that middle, and it is the crosshair — it is where you are aiming.

**Esc** gives the cursor back, because the menu needs it. The menu gives it back again when a run starts.

On a pad, nothing is captured and nothing is locked, because there is no pointer to lock. The right stick looks, exactly as it does now.

## The Keyboard

| | |
| --- | --- |
| Reload | `C` |
| use item | `B` |
| next weapon | `V`, or the mouse wheel |
| back to the spawn | `R` |
| splits | `Tab` |
| mechanics reference | `F1`, or `H` |

Reload, use item and weapon cycling were not part of the original scheme, because the arsenal grew seven guns and five items after that scheme was written. Those three need somewhere to live, so they are on the keyboard as secondary verbs. The primary ones are already busy.

## The Gamepad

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

The left stick moves and the right stick looks; the two never fight over the same axis. The left stick walks the same way the keyboard does — push it forward, and Lancer walks away from the camera.

## Remapping

The bindings live in `project.godot` under `[input]`, and they are meant to be edited. The generator, `tools/setup_input_map.gd`, writes that section, so if you change a binding by hand, change it in the generator too. The next person who runs the generator will quietly undo your work otherwise.

The generator also deletes actions that are no longer in its table, because an old action used to sit in `project.godot` forever after it was renamed. That is how you end up with two names for one thing and no way to tell which one the game is reading.

`tests/test_input_map.gd` checks the scheme itself. Every action except the two triggers and the stick look has a key, and the triggers are on the mouse buttons because they are supposed to be on. `A` is `A`, `W` walks forward, `S` walks back, and neither of them is still hiding on jump or slide. It also checks that the head reads the mouse and the stick and reads no key at all, and that nothing claims the arrow keys — a stray arrow binding is exactly how the old keyboard camera would come back.

Finally, it checks that nothing new turns up in the map without a keyboard binding. That check was added after a new action landed in `project.godot` with a gamepad binding and nothing else, and nobody noticed for a month.
