# WINDSHEAR

a 3D speed-and-precision platformer. you play Lancer Ivanov. a courier in a
city that a war machine sealed under a canopy.

twenty years ago the sky came apart in a global war. high command dropped
something to stop it. a biomechanical siege organism called the Concord. it
worked. nobody has seen the sun since. you carry parcels for a living. the
parcels you carry now are not the ones the schedule approved.

Lancer never speaks. everything Lancer has to say is a line they run.

the mouse is the camera and the mouse does the two triggers. the mouse is
already in the hand that is pointing at the thing you want to shoot.
everything else is on the keyboard. `W` and `S` walk. `A` and `D` strafe.
`Ctrl` slides. `Space` jumps. `Q` grabs a ledge. `E` interacts. `F` throws
the filament. movement is camera-relative. forward is wherever you look.

everything is open source. code and content. an Edition is a folder of JSON.
no code required. nobody has to ask first.

## the documents

- [game design](GAME_DESIGN.md) — pillars. cast. 25 chapters
- [technical spec](TECH_SPEC.md) — renderer. budgets. every movement number
- [the Concord](docs/CONCORD.md) — what the antagonist is
- [the arsenal](docs/ARSENAL.md) — seven weapons. five items. five map utilities
- [the enemy roster](docs/ENEMIES.md) — what the Concord puts between you and the sky
- [controls](docs/CONTROLS.md) — the defaults. what the mouse is for
- [the first-person view](docs/FPS_VIEW.md) — the view. the locked mouse. the crosshair
- [building](docs/BUILDING.md) — how we split the work
- [movement research](docs/MOVEMENT_RESEARCH.md) — the sources behind the movement numbers
- [dev stage 1](docs/dev_stage_1.md) — how far the movement base got
- [Authoring by hand](docs/AUTHORING.md) — decorate the game without touching code
- [the visual workflow](docs/VISUAL_WORKFLOW.md) — maps. sections. GUIs. assets. mechanics
- [the map converter](tools/trenchbroom/README.md) — draw a section in TrenchBroom
- [architecture](docs/architecture.md) and [testing](docs/testing.md)
- [Contributing](CONTRIBUTING.md)
- [start here](START_HERE.md)

## where its up to

**the first-person view on top of a clean base.** the game content was taken
out on purpose. the menus. the HUD. Lancer. the rooms. the test maps. what is
left is what a new build starts from.

- the documents. design. spec. canon data. controls. the visual workflow.
- the tooling. TrenchBroom converter. level tools panel. surface shader. tuning table.
- the canon data. cast. arsenal. enemies. the 300-section index. the story layer.
  all in `data/`. all checked by the suite.
- **the first-person view.** `world/fps/fps_view.tscn` is the main scene. the
  camera on the eye at 1.7 m. the mouse locked in the middle. a dot for the
  crosshair. a 110° lens. `docs/FPS_VIEW.md` has the ground plan.
- **a section made from a map.** `maps/P1_02.map` is the room drawn in
  TrenchBroom. the converter turned it into `P1.02`. the section the view
  loads. the game and the map are the same room.

there are 851 headless checks and they all pass. the numbers in `TECH_SPEC.md`
§3 are still the contract. the canon data still holds itself to the design
document. the section builder still builds a section the game can load.

press **F5**. you are in the view. standing in the room from the map.

## the short version of the design

| | |
| --- | --- |
| speed and precision | momentum routes. frame tight execution. separate time and Precision leaderboards |
| the pacing | movement. combat. puzzles. stealth. all on the same route |
| the arsenal | seven real weapons. a route for everything a bullet wont do |
| the antagonist | human made. systemic. right about the danger |
| camera | first person on the eye. mouse locked in the middle. dot crosshair |
| look | Low-poly 3D at 480×270. layered depth. nearest neighbour upscale |
| Fractures | 12 deliberate stable nameable bugs. mastery content |
| structure | 25 chapters × 12 sections in seven acts. act one is a prequel |
| Lancer | Lancer Ivanov. no pronouns anywhere. never speaks |
| controls | the mouse is the camera and the triggers. the keyboard carries the rest |
| speed | metres per second. on the HUD and in every document |
| memory | 2.5 GB typical. 4 GB hard ceiling |
| licence | code GPL-2.0-or-later. content CC-BY-SA 4.0. Editions stay open source |

## running it

```bash
godot --path . --editor                            # the editor
godot --headless --editor --quit-after 20 --path . # import once
godot --headless --path . res://tests/run_all.tscn # the suite
```

the suite runs as a scene. not as a `--script` main loop. a script main loop
does not register the autoload singletons as global identifiers so any test
that touches `WsGame` will not compile. a test only proves anything about the
game if it runs the way the game runs.

an empty editor on the first open is the import cache. it takes a minute.
[Authoring by hand](docs/AUTHORING.md) §1 has the details.

## things id like help with

Fracture discoveries are the good ones. name it. clip it. document it. a
shipped Fracture is never removed. only added. somebody has a route recorded
against it and the route has to keep working.

Editions too. alternate storylines as data packages. open source. they go in
the index.

performance work. the 4 GB ceiling is a requirement and not a goal. assist
presets. subtitle scaling. remapping. translation. every string already lives
in `data/story/dialogue/`.

## licence

code is GPL-2.0-or-later. see [LICENSE](LICENSE). forks and Editions stay
open. Godot is MIT. the combination is fine.

content is CC-BY-SA 4.0. levels. models. audio. art. the official story.
reuse anywhere including commercial work. derivatives shared alike.

Editions have to be open source and GPL/CC compatible to show up in the
official index. the manifest carries a licence field and the index checks it.

"WINDSHEAR" and "the Concord" are not licensed. use them. do not imply your
fork is the official one.
