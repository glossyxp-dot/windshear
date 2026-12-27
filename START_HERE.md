# Start Here

It is evident that the design is settled by now (`GAME_DESIGN.md`, `TECH_SPEC.md`). What you need is the shortest path from "I have cloned the repo" to "I know what to do next".

**The project is a clean base.** The game content was taken out on purpose: the menus, the HUD, the rooms and the test maps are gone. What is left is the tooling, the canon data and the first-person view, with the movement system running inside it.

## Run It

You want **Godot 4.7.2**, the same build CI uses — not 4.6, not 4.8.

```bash
git clone https://github.com/glossyxp-dot/windshear.git
cd windshear

# import once, so .godot/ and the global class cache exist
godot --headless --editor --quit-after 20 --path .

# the test suite
godot --headless --path . res://tests/run_all.tscn
```

Prefer not to touch a terminal? Open the Godot project manager, click *import*, and point it at `project.godot`. Same result.

The editor will look empty for a minute on the first import, and that is normal. `.godot/` is not in the repo; Godot has to build it. `docs/AUTHORING.md` §1 explains it properly.

## What Exists

Do not rebuild any of this:

| | |
| --- | --- |
| project settings | 480×270 internal, 960×540 window, `canvas_items` and `keep`, nearest filter, Jolt, 60 Hz |
| input map | every action, written by `tools/setup_input_map.gd`. Re-run it rather than hand-editing |
| pixel density | the 480×270 buffer and the plain surface shader. The look is chunky pixels, nothing else |
| maps | drawn in TrenchBroom, converted into a section by the tool in `tools/trenchbroom/`. The base map is `maps/P1_02.map`, and it is the section the game loads |
| sections | the level tools panel makes a section scene, exports it and checks the scenes against each other |
| sandboxes | the panel makes a test room with its own id, outside the campaign grid, and the game loads it the same way |
| tests | checks in thirteen suites, headless, about ten seconds |
| world data | 25 chapters × 12 sections, 600 gate schedules, nine Fractures, 19 beats, 73 dialogue lines |
| canon data | 10 cast entries, 7 weapons, 4 items, 5 map utilities, 11 enemies |
| movement numbers | walk, slide, jump and wall-jump are settled and pinned by `TECH_SPEC.md` §3 |
| the movement controller | `addons/windshear/movement/lancer_controller.gd` is the simulation and it is wired to the view |
| the first-person view | `world/fps/fps_view.tscn` is the main scene. The camera is on the eye, the mouse is locked in the middle, the lens is 110° |
| controls | The mouse is the camera and the triggers. The keyboard carries the rest |
| CI | pinned Godot, SHA-256 checked, import then tests then budget |

## Yours

Everything else. The code for the game itself is not written yet, and the point of the clean base is that you write it.

1. **Debug the first-person view.** It is built and it is the main scene, so **F5** goes straight into it. `docs/FPS_VIEW.md` says how it is put together: the camera on the eye, the mouse locked in the middle, a dot for the crosshair, a 110° lens. Check it, change what you do not like. The lens is a number in the Inspector; the pitch clamp is a number on the head.
2. **Build the movement sandbox.** Type `SB.01` in the level tools panel, press **create sandbox scene**, and lay the room out with the pieces in `world/kit/`. `data/sandboxes/README.md` has the flow. Then run, strafe, slide, jump, wall-jump. The numbers are settled and pinned by `TECH_SPEC.md` §3, and the research behind them is in `docs/MOVEMENT_RESEARCH.md`.
3. **Draw a map in TrenchBroom.** It is installed at `~/Applications/TrenchBroom.AppImage`, with the WindShear game installed beside it. **File → New map** offers **WindShear**. Draw the base of a section, save it in `maps/`, and tell me — the converter turns it into a section and the game runs it. The game folder has 789 generic CC0 placeholder pictures, and the material can be picked with the mouse. `tools/trenchbroom/README.md` has the names and the commands; `docs/AUTHORING.md` has the four steps.
4. **Make the interface.** There is no menu and no HUD yet — `ui/kit/` went out with the rest of the interface. `docs/AUTHORING.md` says how the theme, which is the pieces, worked.
5. **Install the export templates** for 4.7.2. You cannot export without them.
6. **Build level 2.** `2.01` is the first section that has to be fun.
7. **Do the art** by hand in the editor. `docs/AUTHORING.md` covers the materials, the theme, the fonts and the resolution.
8. **Get five external testers** on the movement. That is Milestone 0's gate, and it is the only thing between you and Milestone 1.

`docs/VISUAL_WORKFLOW.md` says which parts of the game are made by clicking rather than by writing code; the other parts still need a script.

## The Numbers

| feature | value |
| --- | --- |
| max run speed | 14.0 m/s |
| ground accel / decel | 90 / 60 m/s² |
| air accel | 40 m/s², capped contribution 3.2 m/s |
| gravity | 45 m/s² (jump apex ≈ 3.6 m) |
| jump velocity | 18 m/s, variable height, 8-frame coyote, 10-frame buffer |
| slide | 0.45 s, friction 6, cancels into a jump |
| wall-jump | 2-frame window, +0.8 m/s, chain of 3, hard ceiling 16.4 m/s |
| wall-jump, with the Fracture | chain of 5, ceiling 18.0 m/s |
| Filament lock-on | 0.25 s, 18° half-angle |
| health | 100 HP base. Lancer overheals to 150 and decays back down; Ilsa is capped at 100 |
| Ram shatter | 100 m/s, head-on. The Concord has no defence for it |
| thermal cloak | breaks above 8 m/s, and on any sprint, slide or shot |
| tick | 60 Hz fixed, `max_physics_steps_per_frame` 4 |
| ground plane | gameplay on X/z, Y for height. Movement is camera-relative; `W`/`S` walk, `A`/`D` strafe |

`tests/test_tuning.gd` asserts all of that against `TECH_SPEC.md` §3. Change one without the other and the build fails — that is the deal.

One more rule: no `randf()` in gameplay logic. Section randomness comes from a seeded `RandomNumberGenerator` per section, so ghosts and replays match. It is a small rule to write down, and it is also the rule that decides whether a leaderboard means anything. So it stays written down.

## The Milestones

Locked in `GAME_DESIGN.md` §14. Do not re-open them while Milestone 0 runs.

| Milestone | length | gate |
| --- | --- | --- |
| 0 — movement prototype | 2 weeks | 5 external testers say it is satisfying, unprompted |
| 1 — vertical slice | 8 weeks | a 5-minute run is a toy people replay |
| 2 — systems & content | 12 weeks | an external team ships an alternate storyline |
| 3 — polish & ship | 8 weeks | public release, community forks above zero |
| 4 — community era | ongoing | edition index, community maps, seasonal Fractures |

## Not Yet

No combat in Milestone 1. Movement first; the arsenal is written down and locked as canon in `data/arsenal.json` and `docs/ARSENAL.md`, and the guns land in Milestone 2.

No new Fractures beyond what Milestone 1 needs. Never remove one that has shipped.

No accounts, no DRM, no mandatory network. That is the licence and the point.

Nothing that breaks the 4 GB ceiling or the Compatibility renderer.

## Read Next

| document | what it locks |
| --- | --- |
| `GAME_DESIGN.md` | pillars, the Concord, movement, Fractures, the 25-chapter structure, roadmap |
| `TECH_SPEC.md` | Renderer, budgets, controller numbers, formats, CI, licensing |
| `docs/CONCORD.md` | the antagonist in full: threat model, escalation, the people |
| `docs/ARSENAL.md` | the weapons, the items and the map utilities |
| `docs/ENEMIES.md` | the Concord roster, with counters and drops |
| `docs/CONTROLS.md` | the default bindings, and what the mouse is for |
| `docs/FPS_VIEW.md` | building the first-person view, the locked mouse and the crosshair |
| `docs/BUILDING.md` | how the work is split, and the movement workbench |
| `docs/AUTHORING.md` | doing the visual work by hand in the editor, and drawing a map |
| `docs/VISUAL_WORKFLOW.md` | the whole visual pipeline: maps, sections, GUIs, assets, mechanics |
| `tools/trenchbroom/README.md` | the map converter: the names, the units, the commands |
| `docs/MOVEMENT_RESEARCH.md` | cited movement sources, evidence confidence, design synthesis |
| `docs/dev_stage_1.md` | what the movement base is, and the bug the discovery harness found |
| `docs/architecture.md` | how the codebase fits together |
| `docs/testing.md` | the suite, and how to add to it |
| `CONTRIBUTING.md` | how to land a PR, and what your contribution is licensed as |
