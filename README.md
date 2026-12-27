# WINDSHEAR

It is evident that the question worth asking is this: how was the game in your hands made? Do you ever wonder about it? Well, whether you are an Android user or not, this is still interesting.

Let's get to the point now. WINDSHEAR is a 3D speed-and-precision platformer. You play Lancer Ivanov, a scientist in a city sealed under a canopy by a war machine. The design underscores speed and precision, and each element showcases a deliberate choice.

Twenty years ago the sky came apart in a global war. High command dropped something to stop it — a biomechanical siege organism called the Concord. It worked. Nobody has seen the sun since. You carry the weight of what Lancer built, and now the wrong parcels are in your hands.

Lancer never speaks. Everything Lancer has to say is a line they run.

There are numerous reasons why the mouse is the camera. The mouse is already in your hand, pointing at the thing you want to shoot. The mouse also does the two triggers. Everything else is on the keyboard: `W` and `S` walk, `A` and `D` strafe, `Ctrl` slides, `Space` jumps, `Q` grabs a ledge, `E` interacts, `F` throws the filament. Movement is camera-relative — forward is wherever you look.

Everything is open source: code and content. An Edition is a folder of JSON. No code required. Nobody has to ask first.

## The Documents

- [Game Design](GAME_DESIGN.md) — pillars, cast, 25 chapters.
- [Technical Spec](TECH_SPEC.md) — renderer budgets, every movement number.
- [The Concord](docs/CONCORD.md) — what the antagonist is.
- [The Arsenal](docs/ARSENAL.md) — seven weapons, five items, five map utilities.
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

The suite runs as a scene, not as a `--script` main loop. A script main loop does not register the autoload singletons as global identifiers. Any test that touches `WsGame` will not compile. A test only proves anything about the game if it runs the way the game runs.

The editor looks empty on the first open — that's the import cache building. It takes a minute. [Authoring by Hand](docs/AUTHORING.md) §1 has the details.

## Help

Fracture discoveries are the good ones — name it, clip it, document it. A shipped Fracture is never removed, only added. If somebody has a route recorded against it, that route has to keep working.

Editions too — alternate storylines as data packages, open source, they go in the index.

Performance work — the 4 GB ceiling is a requirement, not a goal. Assist presets, subtitle scaling, remapping, translation — every string already lives in `data/story/dialogue/`.

## Licence

Code is GPL-2.0-or-later. See [LICENSE](LICENSE). Forks and Editions stay open. Godot is MIT, the combination is fine.

Content is CC-BY-SA 4.0. Levels, models, audio, art, the official story — reuse anywhere including commercial work, derivatives shared alike.

Editions have to be open source and GPL/CC compatible. That's how they show up in the official index. The manifest carries a licence field, and the index checks it.

"WINDSHEAR" and "the Concord" are not licensed. Use them, but don't imply your fork is the official one.
