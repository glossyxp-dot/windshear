# Start here

The design is settled (`GAME_DESIGN.md`, `TECH_SPEC.md`). This is the shortest
path from "I have cloned the repo" to "I know what to do next".

**The project is a clean base.** The game content was taken out on purpose.
The menus, the HUD, the rooms and the test maps are gone. What is left is the
tooling, the canon data and the first-person view, and the movement system
that runs inside it.

## Get it running

You want **Godot 4.7.2**, the same build CI uses. Not 4.6, not 4.8.

```bash
git clone https://github.com/glossyxp-dot/windshear.git
cd windshear

# import once, so .godot/ and the class cache exist
godot --headless --editor --quit-after 20 --path .

# the test suite
godot --headless --path . res://tests/run_all.tscn
```

Prefer not to use a terminal? Open the Godot project manager, click *Import*,
point it at `project.godot`. Same result.

The editor will look empty for a minute on the first import. That is normal.
`.godot/` is not in the repo and Godot has to build it. `docs/AUTHORING.md` §1
explains it properly.

## What is already done

Do not rebuild any of this:

| | |
| --- | --- |
| Project settings | 480×270 internal, 960×540 window, `canvas_items` and `keep`, nearest filter, Jolt, 60 Hz |
| Input map | Every action, written by `tools/setup_input_map.gd`. Re-run it rather than hand-editing |
| Pixel density | The 480×270 buffer and the plain surface shader. The look is chunky pixels, nothing else |
| Maps | Drawn in TrenchBroom, converted into a section by the tool in `tools/trenchbroom/`. The base map is `maps/P1_02.map`, and it is the section the game loads |
| Sections | The Level Tools panel makes a section scene, exports it and checks the scenes against each other |
| Sandboxes | The dock makes a test room with its own id, outside the campaign grid, and the game loads it the same way |
| Tests | 842 checks in thirteen suites, headless, about ten seconds |
| World data | 25 chapters × 12 sections, 600 gate schedules, 12 Fractures, 19 beats, 73 dialogue lines |
| Canon data | 10 cast entries, 7 weapons, 5 items, 5 map utilities, 11 enemies |
| Movement numbers | Walk, slide, jump and wall-jump are settled and pinned by `TECH_SPEC.md` §3 |
| The movement controller | `addons/windshear/movement/lancer_controller.gd` is the simulation and it is wired to the view |
| The first-person view | `world/fps/fps_view.tscn` is the main scene. The camera is on the eye, the mouse is locked in the middle, the lens is 110° |
| Controls | The mouse is the camera and the triggers. The keyboard carries the rest |
| CI | Pinned Godot, SHA-256 checked, import then tests then budget |

## What is yours

Everything else. The code for the game itself is not written yet, and the
point of the clean base is that you write it.

1. **Debug the first-person view.** It is built and it is the main scene, so
   **F5** goes straight into it. `docs/FPS_VIEW.md` says how it is put
   together: the camera on the eye, the mouse locked in the middle, a dot for
   the crosshair, a 110° lens. Check it, and change what you do not like. The
   lens is a number in the Inspector, the pitch clamp is a number on the head.
2. **Build the movement sandbox.** Type `SB.01` in the Level Tools panel, press
   **create sandbox scene**, and lay the room out with the pieces in
   `world/kit/`. `data/sandboxes/README.md` has the flow. Then run, strafe,
   slide, jump, wall-jump. The numbers are settled and pinned by
   `TECH_SPEC.md` §3, and the research behind them is in
   `docs/MOVEMENT_RESEARCH.md`.
3. **Draw a map in TrenchBroom.** It is installed at
   `~/Applications/TrenchBroom.AppImage`, and the WindShear game is installed
   beside it, so **File → New Map** offers **WindShear**. Draw the base of a
   section, save it in `maps/`, and tell me. The converter turns it into a
   section the game runs. The game folder has 789 generic CC0 placeholder
   pictures in it, so the material can be picked with the mouse.
   `tools/trenchbroom/README.md` has the names and the commands, and
   `docs/AUTHORING.md` has the four steps.
4. **Make the interface.** There is no menu and no HUD yet. `ui/kit/` is gone
   with the rest of the interface; `docs/AUTHORING.md` says how the theme and
   the pieces worked.
5. **Install the export templates** for 4.7.2. You cannot export without them.
6. **Build Level 2.** `2.01` is the first section that has to be fun.
7. **Implement the filament.** Last of the core movement verbs, and the first
   one that touches something other than the ground.
8. **Do the art**, by hand, in the editor. `docs/AUTHORING.md` covers the
   materials, the theme, the fonts and the resolution.
9. **Get five external testers** on the movement. That is Milestone 0's gate
   and it is the only thing between you and Milestone 1.

`docs/VISUAL_WORKFLOW.md` says which parts of the game are made by clicking
rather than by writing code, and which parts still need a script.

## The numbers you will be held to

| Feature | Value |
| --- | --- |
| Max run speed | 14.0 m/s |
| Ground accel / decel | 90 / 60 m/s² |
| Air accel | 32 m/s², capped contribution 2.2 m/s |
| Gravity | 60 m/s² (jump apex ≈ 2.0 m) |
| Jump velocity | 15.5 m/s, variable height, 8-frame coyote, 10-frame buffer |
| Slide | 0.45 s, friction 6, cancels into a jump |
| Wall-jump | 2-frame window, +0.8 m/s, chain of 3, hard ceiling 16.4 m/s |
| Wall-jump, with the Fracture | chain of 5, ceiling 18.0 m/s |
| Filament lock-on | 0.25 s, 18° half-angle |
| Health | 100 HP base. Lancer overheals to 150 and decays back down; Ilsa is capped at 100 |
| Ram shatter | 100 m/s, head-on. The Concord has no defence for it |
| Thermal cloak | Breaks above 8 m/s, and on any sprint, slide or shot |
| Tick | 60 Hz fixed, `max_physics_steps_per_frame` 4 |
| Ground plane | Gameplay on X/Z, Y for height. Movement is camera-relative; `W`/`S` walk, `A`/`D` strafe |

`tests/test_tuning.gd` asserts all of that against `TECH_SPEC.md` §3. Change
one without the other and the build fails. That is the deal.

Also: no `randf()` in gameplay logic. Section randomness comes from a seeded
`RandomNumberGenerator` per section, so ghosts and replays match. It is a
small rule to write down. It is also the rule that decides whether a
leaderboard means anything, so it stays written down.

## The milestones

Locked in `GAME_DESIGN.md` §14. Do not re-open them while Milestone 0 runs.

| Milestone | Length | Gate |
| --- | --- | --- |
| 0 — Movement prototype | 2 weeks | 5 external testers say it's satisfying, unprompted |
| 1 — Vertical slice | 8 weeks | a 5-minute run is a toy people replay |
| 2 — Systems & content | 12 weeks | an external team ships an alternate storyline |
| 3 — Polish & ship | 8 weeks | public release, community forks > 0 |
| 4 — Community era | ongoing | edition index, community maps, seasonal Fractures |

## Do not do these yet

No combat in Milestone 1. Movement first. The arsenal is written down and
locked as canon in `data/arsenal.json` and `docs/ARSENAL.md`, and the guns
land in Milestone 2.

No new Fractures beyond what Milestone 1 needs, and never remove one that has
shipped.

No accounts, no DRM, no mandatory network. That is the licence and the point.

Nothing that breaks the 4 GB ceiling or the Compatibility renderer.

## Where to read next

| Document | What it locks |
| --- | --- |
| `GAME_DESIGN.md` | Pillars, the Concord, movement, Fractures, the 25-chapter structure, roadmap |
| `TECH_SPEC.md` | Renderer, budgets, controller numbers, formats, CI, licensing |
| `docs/CONCORD.md` | The antagonist in full: threat model, escalation, the people |
| `docs/ARSENAL.md` | The weapons, the items and the map utilities |
| `docs/ENEMIES.md` | The Concord roster, with counters and drops |
| `docs/CONTROLS.md` | The default bindings, and what the mouse is for |
| `docs/FPS_VIEW.md` | Building the first-person view, the locked mouse and the crosshair |
| `docs/BUILDING.md` | How the work is split, and the movement workbench |
| `docs/AUTHORING.md` | Doing the visual work by hand in the editor, and drawing a map |
| `docs/VISUAL_WORKFLOW.md` | The whole visual pipeline: maps, sections, GUIs, assets, mechanics |
| `tools/trenchbroom/README.md` | The map converter: the names, the units, the commands |
| `docs/MOVEMENT_RESEARCH.md` | Cited movement sources, evidence confidence, design synthesis |
| `docs/dev_stage_1.md` | What the movement base is, and the bug the discovery harness found |
| `docs/architecture.md` | How the codebase fits together |
| `docs/testing.md` | The suite, and how to add to it |
| `CONTRIBUTING.md` | How to land a PR, and what your contribution is licensed as |
