# WINDSHEAR

A 3D speed-and-precision platformer. You play Lancer Ivanov. A courier in a
city that a war machine sealed under a canopy.

Twenty years ago the sky came apart in a global war. High command dropped
something to stop it. A biomechanical siege organism called the Concord. It
worked. Nobody has seen the sun since. You carry parcels for a living. The
parcels you carry now are not the ones the schedule approved.

Lancer never speaks. Everything Lancer has to say is a line they run.

The mouse is the camera and the mouse does the two triggers. The mouse is
already in the hand that is pointing at the thing you want to shoot.
Everything else is on the keyboard. `W` and `S` walk. `A` and `D` strafe.
`Ctrl` slides. `Space` jumps. `Q` grabs a ledge. `E` interacts. `F` throws
the filament. Movement is camera-relative. Forward is wherever you look.

Everything is open source. Code and content. An Edition is a folder of JSON.
No code required. Nobody has to ask first.

## The documents

- [Game design](GAME_DESIGN.md) — pillars. cast. 25 chapters
- [Technical spec](TECH_SPEC.md) — renderer. budgets. every movement number
- [The Concord](docs/CONCORD.md) — what the antagonist is
- [The arsenal](docs/ARSENAL.md) — seven weapons. five items. five map utilities
- [The enemy roster](docs/ENEMIES.md) — what the Concord puts between you and the sky
- [Controls](docs/CONTROLS.md) — the defaults. what the mouse is for
- [The first-person view](docs/FPS_VIEW.md) — the view. the locked mouse. the crosshair
- [Building](docs/BUILDING.md) — how we split the work
- [Movement research](docs/MOVEMENT_RESEARCH.md) — the sources behind the movement numbers
- [Dev Stage 1](docs/dev_stage_1.md) — how far the movement base got
- [Authoring by hand](docs/AUTHORING.md) — decorate the game without touching code
- [The visual workflow](docs/VISUAL_WORKFLOW.md) — maps. sections. GUIs. assets. mechanics
- [The map converter](tools/trenchbroom/README.md) — draw a section in TrenchBroom
- [Architecture](docs/architecture.md) and [testing](docs/testing.md)
- [Contributing](CONTRIBUTING.md)
- [Start here](START_HERE.md)

## Where it's up to

**The first-person view on top of a clean base.** The game content was taken
out on purpose. The menus. The HUD. Lancer. The rooms. The test maps. What is
left is what a new build starts from.

- The documents. Design. spec. canon data. controls. the visual workflow.
- The tooling. TrenchBroom converter. Level Tools panel. surface shader. tuning table.
- The canon data. cast. arsenal. enemies. the 300-section index. the story layer.
  All in `data/`. All checked by the suite.
- **The first-person view.** `world/fps/fps_view.tscn` is the main scene. The
  camera on the eye at 1.7 m. The mouse locked in the middle. A dot for the
  crosshair. A 110° lens. `docs/FPS_VIEW.md` has the ground plan.
- **A section made from a map.** `maps/P1_02.map` is the room drawn in
  TrenchBroom. The converter turned it into `P1.02`. The section the view
  loads. The game and the map are the same room.

There are 842 headless checks and they all pass. The numbers in `TECH_SPEC.md`
§3 are still the contract. The canon data still holds itself to the design
document. The section builder still builds a section the game can load.

Press **F5**. You are in the view. Standing in the room from the map.

## The short version of the design

| | |
| --- | --- |
| Speed and precision | Momentum routes. frame tight execution. separate Time and Precision leaderboards |
| The pacing | Movement. combat. puzzles. stealth. all on the same route |
| The arsenal | Seven real weapons. a route for everything a bullet won't do |
| The antagonist | Human made. systemic. right about the danger |
| Camera | First person on the eye. mouse locked in the middle. dot crosshair |
| Look | Low-poly 3D at 480×270. layered depth. nearest neighbour upscale |
| Fractures | 12 deliberate stable nameable bugs. mastery content |
| Structure | 25 chapters × 12 sections in seven acts. act one is a prequel |
| Lancer | Lancer Ivanov. no pronouns anywhere. never speaks |
| Controls | The mouse is the camera and the triggers. the keyboard carries the rest |
| Speed | metres per second. on the HUD and in every document |
| Memory | 2.5 GB typical. 4 GB hard ceiling |
| Licence | Code GPL-2.0-or-later. content CC-BY-SA 4.0. Editions stay open source |

## Running it

```bash
godot --path . --editor                            # the editor
godot --headless --editor --quit-after 20 --path . # import once
godot --headless --path . res://tests/run_all.tscn # the suite
```

The suite runs as a scene. Not as a `--script` main loop. A script main loop
does not register the autoload singletons as global identifiers so any test
that touches `WsGame` will not compile. A test only proves anything about the
game if it runs the way the game runs.

An empty editor on the first open is the import cache. It takes a minute.
[Authoring by hand](docs/AUTHORING.md) §1 has the details.

## Things I'd like help with

Fracture discoveries are the good ones. Name it. clip it. document it. A
shipped Fracture is never removed. Only added. Somebody has a route recorded
against it and the route has to keep working.

Editions too. Alternate storylines as data packages. Open source. They go in
the index.

Performance work. The 4 GB ceiling is a requirement and not a goal. Assist
presets. subtitle scaling. remapping. Translation. Every string already lives
in `data/story/dialogue/`.

## Licence

Code is GPL-2.0-or-later. See [LICENSE](LICENSE). Forks and Editions stay
open. Godot is MIT. The combination is fine.

Content is CC-BY-SA 4.0. Levels. models. audio. art. the official story.
Reuse anywhere including commercial work. Derivatives shared alike.

Editions have to be open source and GPL/CC compatible to show up in the
official index. The manifest carries a licence field and the index checks it.

"WINDSHEAR" and "The Concord" are not licensed. Use them. Do not imply your
fork is the official one.
