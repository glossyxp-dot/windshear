# controls

the defaults, n why they are what they are

> it describes the stage-one build teh game content it names has been removed
 it names the menu, the HUD, the rooms n the test maps the project is a
 clean base `START_HERE.md` says where the project is now :D


## the defaults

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

the wall-jump chain is three long slide into a wall press jump while the
touch is still armed u get a boost n a launch do it three times in a row
n the chain is done the `wall_kiss_chain` Fracture takes it to five, which
is where the old 18.0 m/s ceiling went

## the mouse

the mouse is the camera the mouse is already in the hand, pointing at the
thing u want to shoot the triggers go there too everything the player does
with their left hand is on the keyboard the keyboard carries movement n the
mouse carries aim

the keyboard does not carry the camera, n it used to the arrows turned n
tilted it, n `W` n `S` tilted it as well that gave the camera two owners
n they spent the whole run arguing if u are on the mouse, the mouse
should be the entire camera if u are on a pad, the right stick should be
the entire camera the keyboard route is gone :)

that leaves WASD as a normal walk-around cluster, which is what it always
wanted to be `W` n `S` walk forward n back along the camera's facing, n
`A` n `D` strafe across it turning the mouse turns the camera, n the walk
follows the camera there is no fixed forward axis any more forward is
wherever u are looking

I changed my mind about this one the game started as a side-on 2.5D thing
side-on has no forward n no back so `W` n `S` were sitting on jump n
slide that was a clever answer to a problem I made for myself full 3D
walk-around is the honest answer, n the whole keyboard can do the obvious
thing

if u would rather keep both hands on the arrows, that is what remapping is
for the defaults just do not ask u to :)

I have been asked for a keyboard fire binding more than once there is not one
in the defaults the mouse is doing the camera a second job on the same hand
is the whole point of the layout if u need it, the input map is editable n
`tools/setup_input_map.gd` is the file to edit

## the locked mouse

this is what the game does, n it is built `world/fps/fps_view.tscn` is the
main scene `docs/FPS_VIEW.md` says how it is put together

while a run is on, the mouse is captured the pointer is gone it cannot leave
the window the middle of the screen is where the mouse always is a
small dot sits in that middle, n it is the crosshair it is where u are
aiming :)

**Esc** gives the cursor back, because the menu needs it the menu gives it
back again when a run starts

on a pad nothing is captured n nothing is locked there is no pointer to
lock the right stick looks, exactly as it does now

## the keyboard

| | |
| --- | --- |
| Reload | `C` |
| use item | `B` |
| next weapon | `V`, or the mouse wheel |
| back to the spawn | `R` |
| splits | `Tab` |
| mechanics reference | `F1`, or `H` |

Reload, use item n weapon cycling were not part of the original scheme the
arsenal grew seven guns n five items after that scheme was written those
three need somewhere to live they are on the keyboard they are secondary
verbs the primary ones are already busy :D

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

the left stick moves n the right stick looks the two never fight over the
same axis the left stick walks the same way the keyboard does push it forward
n Lancer walks away from the camera

## remapping

teh bindings live in `project.godot` under `[input]`, n they are meant to be
edited the generator, `tools/setup_input_map.gd`, writes that section if u
change a binding by hand, change it in the generator too the next person who
runs the generator will quietly undo your work

the generator also deletes actions that are no longer in its table an old
action used to sit in `project.godot` forever after it was renamed that is how
u end up wiht two names for one thing n no way to tell which one the game
is reading :)

`tests/test_input_map.gd` checks the scheme itself every action except the two
triggers n the stick look has a key the triggers are on the mouse buttons
they are supposed to be on `A` is `A` `W` walks forward `S` walks back
neither of them is still hiding on jump or slide it also checks that the head
reads the mouse n the stick it reads no key at all it checks that nothing
claims the arrow keys a stray arrow binding is exactly how the old keyboard
camera would come back

it also checks that nothing new turns up in the map without a keyboard binding
I added that one after a new action landed in `project.godot` it had a gamepad
binding n nothing else nobody noticed for a month
