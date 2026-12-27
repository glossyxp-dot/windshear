# WINDSHEAR

Have you ever wondered how a game like this actually gets made? It is evident that most people never stop to ask. They play the thing, they put it down, and they never look at the work underneath. WINDSHEAR is that work, and it is all here.

Let's get to the point. WINDSHEAR is a 3D speed-and-precision platformer. It puts you in the shoes of Lancer Ivanov, a scientist in a city sealed under a canopy by a war machine. Speed sits at the centre of every choice the game makes, and so does precision: the moves are learned frame by frame, and the routes are built to be run, not walked.

Twenty years ago the sky came apart in a global war. High command dropped something to stop it — a biomechanical siege organism called the Concord — and it worked. Nobody has seen the sun since. Lancer carries the weight of what he built, and now the routes are in your hands.

Lancer never speaks. Every line Lancer has to say is an action the player runs.

There are numerous reasons why the mouse is the camera. It is already in your hand, pointing at the thing you want to shoot. It also does the two triggers. Everything else lives on the keyboard: `W` and `S` walk, `A` and `D` strafe, `Ctrl` slides, `Space` jumps, `Q` grabs a ledge, `E` interacts, `F` throws the filament. Movement is camera-relative — forward is wherever you look.

Everything is open source, code and content alike. An Edition is a folder of JSON, so you can make one without writing any code, and nobody has to ask first.

## The Documents

- [Game Design](GAME_DESIGN.md) — pillars, cast, 25 chapters.
- [Technical Spec](TECH_SPEC.md) — renderer budgets, every movement number.
- [The Concord](docs/CONCORD.md) — what the antagonist is.
- [The Arsenal](docs/ARSENAL.md) — seven weapons, four items, five map utilities.
- [The Enemy Roster](docs/ENEMIES.md) — what the Concord puts between you and the sky.
- [Controls](docs/CONTROLS.md) — the defaults, what the mouse is for.
- [The First-Person View](docs/FPS_VIEW.md) — the view, the locked mouse, the crosshair.
- [Building](docs/BUILDING.md) — how the work is split.
- [Movement Research](docs/MOVEMENT_RESEARCH.md) — the sources behind the movement numbers.
- [Dev Stage 1](docs/dev_stage_1.md) — how far the movement base got.
- [Authoring by Hand](docs/AUTHORING.md) — decorate the game without touching code.
- [The Visual Workflow](docs/VISUAL_WORKFLOW.md) — maps, sections, GUIs, assets, mechanics.
- [The Map Converter](tools/trenchbroom/README.md) — draw a section in TrenchBroom.
- [Architecture](docs/architecture.md) and [Testing](docs/testing.md).
- [Contributing](CONTRIBUTING.md).
- [Start Here](START_HERE.md).

## The Design, Short

| | |
| --- | --- |
| Speed and precision | Momentum routes, frame-tight execution, separate time and Precision leaderboards |
| The pacing | Movement, combat, puzzles, stealth — all on the same route |
| The arsenal | Seven real weapons, a route for everything a bullet won't do |
| The antagonist | Human-made, systemic, right about the danger |
| Camera | First person on the eye, mouse locked in the middle, dot crosshair |
| Look | Low-poly 3D at 480×270, layered depth, nearest-neighbour upscale |
| Fractures | Nine deliberate stable nameable bugs, mastery content |
| Structure | 25 chapters × 12 sections in seven acts, Act One is a prequel |
| Lancer | Lancer Ivanov, no pronouns anywhere, never speaks |
| Controls | The mouse is the camera and the triggers, the keyboard carries the rest |
| Speed | Metres per second, on the HUD and in every document |
| Memory | 2.5 GB typical, 4 GB hard ceiling |
| Licence | Code GPL-2.0-or-later, content CC-BY-SA 4.0, Editions stay open source |

## Run It

```bash
godot --path . --editor                            # the editor
godot --headless --editor --quit-after 20 --path . # import once
godot --headless --path . res://tests/run_all.tscn # the suite
```

Here is the one thing to remember about the suite: it runs as a scene, not as a `--script` main loop. A script main loop does not register the autoload singletons as global identifiers, so any test that touches `WsGame` will not compile. A test only proves anything about the game if it runs the way the game runs.

The editor looks empty the first time you open it. That is just the import cache building, and it takes a minute. [Authoring by Hand](docs/AUTHORING.md) §1 walks you through it.

## Help

Fracture discoveries are the good ones — name it, clip it, document it. A shipped Fracture is never removed, only added. If somebody has a route recorded against it, that route has to keep working.

Editions count too. Alternate storylines are data packages, they are open source, and they go in the index.

Performance work matters more than it sounds: the 4 GB ceiling is a requirement, not a goal. The same goes for assist presets, subtitle scaling, remapping and translation — every string already lives in `data/story/dialogue/`.

## Licence

Code is GPL-2.0-or-later. See [LICENSE](LICENSE). Forks and Editions stay open. Godot is MIT, and the combination is fine.

Content is CC-BY-SA 4.0. Levels, models, audio, art and the official story can be reused anywhere, commercial work included, as long as derivatives are shared alike.

Editions have to be open source and GPL/CC compatible — that is how they show up in the official index. The manifest carries a licence field, and the index checks it.

"WINDSHEAR" and "the Concord" are not licensed. Use them, but don't imply your fork is the official one.
