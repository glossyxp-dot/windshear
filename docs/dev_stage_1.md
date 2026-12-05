# WindShear: dev stage 1, the movement base

**level 1** of the development stages. the game stops being documents and
starts being something you can move around in. the movement gets its numbers.

we have a Godot 4.7.2 project that boots into the first-person view. the
movement controller is frame-exact, every number tied to `TECH_SPEC.md` §3. the
camera sits on the eye and never leaves. a test suite of **851 checks** runs
headless in about ten seconds. a discovery harness plays candidate movement
techniques against the controller. we can see what it finds.

levels, art, story in the engine, the speedrun systems and the remaining
Fractures come later. level 1 is the floor. the floor needs to be good before
anything gets built on it.

---

## 1. why the movement

the numbers did not come from taste. they came from released movement source
where it was available. official data was used where the engine was closed.
clearly labelled community documentation was used otherwise. I compared those
sources, then wrote down the parts that survived the comparison. that research
is in [`docs/MOVEMENT_RESEARCH.md`](MOVEMENT_RESEARCH.md). this document does
not repeat it.

one principle survived the whole process. it is the reason this stage exists:

> **a movement technique is found, not built.**

the base controller implements four verbs so far: run, slide, jump and
wall-jump. the filament is the fifth and it is not in the controller yet. there
is no bunny-hop button. no generic "speed boost" move. no hidden state that
pays out for a favourite input sequence. techniques emerge from the physics.
this stage found out what they were before a level was designed around them.

---

## 2. the controller

the controller (`addons/windshear/movement/lancer_controller.gd`) has one
public method:

```gdscript
func simulate(delta: float, input: LancerInput) -> void
```

it behaves like a pure function of the input and the previous state. it does
not touch the scene tree, read the clock or allocate. the tests can drive it
frame by frame without a scene or any waiting. a replay is just the list of
inputs. it can be stepped in a worker thread where the ghost system will live.

all the numbers live in `addons/windshear/core/ws_tuning.gd`.
`tests/test_tuning.gd` asserts every one of them against `TECH_SPEC.md` §3.
change a number in the code without changing the document and the build
breaks.

the controls around that controller are:

```text
W / S    walk forward, walk back
A / D    strafe left, strafe right
Ctrl     slide
Space    jump
Q        ledge grab
E        interact
F        filament
mouse    camera
LMB      primary fire
RMB      alt fire
```

the mouse handles the camera and both triggers. it is already in the hand
pointing at the target. everything else is on the keyboard, and the keyboard
leaves the camera alone. WASD is a normal walk-around cluster, and the walk
follows the camera. `R` resets to the spawn. `Tab` shows splits. `F1` or `H`
opens the mechanics reference. `C` reloads. `B` uses an item. `V` or the mouse
wheel cycles weapons.

---

## 3. the discovery harness

`tests/movement_probe.gd` is a kinematic harness. it stands the controller up
in an empty world. it drives it with a per-frame input function. no scene, no
physics, just the simulation and a synthetic floor.

`tests/test_movement_discovery.gd` runs six candidate techniques through it
and prints this report:

```
    movement discovery report
    technique            peak    final  jumps slides kisses      air
    plain run           14.00    14.00      0      0      0     0.00
    bunny hop           14.27    14.27     19      0      0     2.20
    slide-hop           14.43    14.43     10      1      0     0.53
    air flick           14.00     3.60      8      0      0     2.20
    wall-kiss chain     16.40    16.40     15      0      1     0.00
    turnaround          14.00    14.00      0      0      0     0.00
```

the plain run is the baseline at 14.00 m/s, exactly the run speed. the bunny
hop jumps on every landing, 19 times, and reaches 14.27 m/s. that is 0.27 m/s
above a plain run, so it is not a speed exploit. it is the air cap being spent
a little at a time. that is the whole point of the cap.

the slide-hop reaches 14.43 m/s. sliding into a jump costs a little speed and
buys a little height. the net is a small gain. the air flick runs right and
then pulls left in the air. it peaks at 14.00 and ends at 3.60. you can steer,
but you cannot cheat.

the base wall-jump chain reaches 16.40 m/s. the chain is capped at three, and
each wall-jump adds 0.8 m/s: 14.0 + 3 × 0.8 = 16.4 m/s. a turnaround, which
reverses the stick at full speed, comes back to 14.00. the turn costs nothing
in the long run. it costs frames, and frames are the currency of this game.

after the report, the suite asserts four invariants for every technique. speed
stays under the ceiling and depth stays finite. the air cap holds. the
wall-jump chain cap holds. it also checks one promise:

> bunny hopping is not a speed exploit.

if that assertion ever fails, somebody changed the physics on purpose. the
change has to be argued for rather than assumed.

---

## 4. the wall-jump ceiling, a bug that was found

this is the part of the stage worth reading twice.

the wall-jump is a WindShear verb. the movement research calls the chain a
wall-kiss and the code keeps that name. the player-facing word is wall-jump. a
slide opens a two-frame window. touching a wall inside that window arms the
jump. jumping while it is armed gives +0.8 m/s of horizontal speed. in the base
game the chain is three wall-jumps long.

the **first** version of the implementation had a chain cap but no speed
ceiling. the discovery harness reported this:

```
    wall-kiss chain     26.00    26.00     15      0      5     0.00
```

twenty-six metres per second. nearly twice the run speed, reached by holding a
button against a wall. the old five-kiss limit was not doing its job. speed
went up by 0.8 per kiss. each kiss triggered another. the only thing stopping
the run was a limit. the player could reset it by touching the ground and doing
it all again.

a route that ran along a wall at 26 m/s was not a technique. it was a different
movement game sitting on top of the first one. it made every other speed number
meaningless. the greybox has a guide wall at z = -0.5 specifically so this
would be found early.

the fix was a **hard horizontal speed ceiling of 16.4 m/s** for the base
wall-jump chain. it came together with a base cap of three. three boosts still
reach exactly 16.40 m/s, so the mechanic keeps its full base value. it just
cannot be repeated into a bigger number.

the shipped `wall_kiss_chain` Fracture is the one thing that extends the chain.
its registry text says "stacks to ×5", and registry text never changes once it
has shipped. the controller method `enable_wall_kiss_chain_fracture()` applies
that registry behaviour. the chain goes to five. the ceiling goes to
**18.0 m/s**, the Fracture ceiling. that is where 18.0 m/s belongs. it is not
the base ceiling.

two points are worth stating plainly. the exploit was not designed in. nothing
in the code said "let the player chain infinitely". it followed from an
uncapped boost. the harness found it by playing the technique and printing the
number. the fix was also a ceiling rather than a removal. the technique still
works and still rewards a player who sets it up. it just cannot be farmed.

this is why the rule in `docs/MOVEMENT_RESEARCH.md` §16.2 exists. sometimes the
distance between a good speedrun technique and a movement exploit is one
missing clamp. the only way to know which one you have is to go and look.

### the arming bug that was

the first version armed the wall-jump on the frame of the contact only. in game
the contact vanishes during a slide. the velocity goes tangential to the wall.
so the boost could not be taken. the design says "jumping **while armed**". the
arming now persists once a wall contact has armed it. it dies when the slide
ends.

`_test_wall_kiss_survives_the_end_of_the_touch()` pins that behaviour so it
cannot drift back.

---

## 5. the tests

there are 851 checks in thirteen suites. they are not "does the node exist"
tests.

| suite | checks | what it is for |
| --- | --- | --- |
| tuning | 30 | tuning constants match `TECH_SPEC.md` section 3 |
| code policy | 13 | the code policy holds |
| world data | 41 | the world data holds together |
| canon | 115 | the canon holds |
| trenchbroom | 242 | the trenchbroom converter works |
| surface and pixel density | 40 | the surface shader and the pixel density hold |
| movement | 54 | movement is frame-exact |
| characterization | 82 | movement accidents stay characterized |
| discovery | 26 | what the movement permits |
| speed meter | 12 | the speed is measured in metres per second |
| level tools | 86 | the level tools make sections |
| first-person view | 52 | the first-person view holds together |

the movement suite pins the top speed, acceleration rates, coyote time and jump
buffer. it pins the air cap, slide, wall-jump and camera-relative direction.
characterization preserves the arming and chain boundaries, collision energy,
repeated cycles, adversarial input and full-state replay.

the speed-meter suite covers the current reading, peak, reset and units. it
reads the whole horizontal speed, not one axis of it. it checks the diagonal
too.

the world-data suite keeps the 25×12 grid, prequel, gate schedule, Fracture
registry, endings and beats together. the canon suite covers the cast, silence,
arsenal and enemy roster. it covers the numbers and the documents that have to
agree with them. the TrenchBroom suite reads hand-written map fixtures. it
works out the shape of the brushes. it turns map units into metres. it places
the points with the ids the trigger and the schedule expect. it lays a ramp
along a slope. it checks the converter never writes over a section that is
already there. the surface suite checks that the shader is a plain lit surface.
none of the old console emulation is left in it. the four mapmaking materials
use it. the pixel density still says what the technical specification says.

the first-person suite holds the two rules that are easy to break by accident.
the camera sits on the node that turns. the view is first person and not an
orbit. the pitch stops at 80 degrees, so the world never turns over. it also
holds the capsule and the 1.7 m eye. it holds the 110 degree lens across the
picture, the crosshair and the mouse capture.

the movement suite matters most to the game. a one-frame error in the coyote
window is invisible in a screenshot. it ruins every recorded route. so it is
asserted to the frame.

the code-policy suite protects the project rather than the game. it enforces
the four rules from `CONTRIBUTING.md` that a reviewer cannot check from a diff.
every script carries the GPL notice. gameplay code has no global random
numbers. the frame loops have no allocations, and the frame loops have no
`await`.

---

## 6. run it

```bash
# import the project once (this builds .godot/ and the class cache)
godot --headless --editor --quit-after 20 --path .

# the test suite
godot --headless --path . res://tests/run_all.tscn

# the per-cell memory budget check
godot --headless --path . --script res://tools/cell_budget_checker.gd
```

the runner is a **scene** (`res://tests/run_all.tscn`), not a `--script` main
loop. a script main loop does not register the autoload singletons as global
identifiers. `WsGame` fails to compile there. a suite that touches the menu
cannot be written at all. the runner was a script for two days. it was a lie
about how the game runs.

it exits non-zero when a check fails, so CI is one line.

---

## 7. not here yet

the section is a test rig, not a level. there is no section geometry beyond
what the movement tests need.

the art is flat placeholder colour. all the visual work is done by hand outside
the engine.

most Fractures are still data. `wall_kiss_chain` has its controller behaviour
and stable registry entry now. the other eleven have no gameplay
implementation. their triggers will be built once the movement settles. a
Fracture that depends on movement behaviour which later changes is a bug
report.

the full speedrun systems are not here. `Tab` can show splits, but there is no
timer, ghost or leaderboard format yet.

the story data is written in `data/story/`. the engine does not read it yet.

---

## 8. level 2

level 2 is the first playable section. it needs three things from this stage.

first, a movement feel that survives contact with a real level. the test rig
has no obstacles that demand a precise line. level 2 needs one.

second, the filament verb. it is tuned (`0.25 s`, `18°`) but is not
implemented. it is the first verb that touches something other than the ground.

third, the first Fracture. the fracture site in chapter 13 (`13.03`) is the
design's promise that the movement has depth worth exploiting. it only works if
the movement underneath it is stable.

the number that matters most for level 2 is 16.40. a base route that peaks at
16.4 m/s and falls back to 14 m/s. it has room for both approaches. a section
built around a wall that can be farmed has nothing. the Fracture route may
reach 18.0 m/s. that ceiling belongs to `wall_kiss_chain`, not to the base
movement.
