# start here

the design is settled (`GAME_DESIGN.md`, `TECH_SPEC.md`). this is the shortest
path from "I have cloned the repo" to "I know what to do next".

**the project is a clean base.** the game content was taken out on purpose.
the menus, the HUD, the rooms and the test maps are gone. what is left is the
tooling, the canon data and the first-person view, and the movement system
that runs inside it.

## get it running

you want **Godot 4.7.2**, the same build CI uses. not 4.6, not 4.8.

```bash
git clone https://github.com/glossyxp-dot/windshear.git
cd windshear

# import once, so .godot/ and the class cache exist
godot --headless --editor --quit-after 20 --path .

# the test suite
godot --headless --path . res://tests/run_all.tscn
```

prefer not to use a terminal? open the Godot project manager, click *import*,
point it at `project.godot`. same result.

the editor will look empty for a minute on the first import. that is normal.
`.godot/` is not in the repo and Godot has to build it. `docs/AUTHORING.md` §1
explains it properly.

## what is already done

do not rebuild any of this:

| | |
| --- | --- |
| project settings | 480×270 internal, 960×540 window, `canvas_items` and `keep`, nearest filter, Jolt, 60 Hz |
| input map | every action, written by `tools/setup_input_map.gd`. re-run it rather than hand-editing |
| pixel density | the 480×270 buffer and the plain surface shader. the look is chunky pixels, nothing else |
| maps | drawn in TrenchBroom, converted into a section by the tool in `tools/trenchbroom/`. the base map is `maps/P1_02.map`, and it is the section the game loads |
| sections | the level tools panel makes a section scene, exports it and checks the scenes against each other |
| sandboxes | the panel makes a test room with its own id, outside the campaign grid, and the game loads it the same way |
| tests | 851 checks in thirteen suites, headless, about ten seconds |
| world data | 25 chapters × 12 sections, 600 gate schedules, 12 Fractures, 19 beats, 73 dialogue lines |
| canon data | 10 cast entries, 7 weapons, 5 items, 5 map utilities, 11 enemies |
| movement numbers | walk, slide, jump and wall-jump are settled and pinned by `TECH_SPEC.md` §3 |
| the movement controller | `addons/windshear/movement/lancer_controller.gd` is the simulation and it is wired to the view |
| the first-person view | `world/fps/fps_view.tscn` is the main scene. the camera is on the eye, the mouse is locked in the middle, the lens is 110° |
| controls | the mouse is the camera and the triggers. the keyboard carries the rest |
| CI | pinned Godot, SHA-256 checked, import then tests then budget |

## what is yours

everything else. the code for the game itself is not written yet, and the
point of the clean base is that you write it.

1. **debug the first-person view.** it is built and it is the main scene, so
   **F5** goes straight into it. `docs/FPS_VIEW.md` says how it is put
   together: the camera on the eye, the mouse locked in the middle, a dot for
   the crosshair, a 110° lens. check it, and change what you do not like. the
   lens is a number in the Inspector, the pitch clamp is a number on the head.
2. **build the movement sandbox.** type `SB.01` in the level tools panel, press
   **create sandbox scene**, and lay the room out with the pieces in
   `world/kit/`. `data/sandboxes/README.md` has the flow. then run, strafe,
   slide, jump, wall-jump. the numbers are settled and pinned by
   `TECH_SPEC.md` §3, and the research behind them is in
   `docs/MOVEMENT_RESEARCH.md`.
3. **draw a map in TrenchBroom.** it is installed at
   `~/Applications/TrenchBroom.AppImage`, and the WindShear game is installed
   beside it, so **file → new map** offers **WindShear**. draw the base of a
   section, save it in `maps/`, and tell me. the converter turns it into a
   section the game runs. the game folder has 789 generic CC0 placeholder
   pictures in it, so the material can be picked with the mouse.
   `tools/trenchbroom/README.md` has the names and the commands, and
   `docs/AUTHORING.md` has the four steps.
4. **make the interface.** there is no menu and no HUD yet. `ui/kit/` is gone
   with the rest of the interface; `docs/AUTHORING.md` says how the theme and
   the pieces worked.
5. **install the export templates** for 4.7.2. you cannot export without them.
6. **build level 2.** `2.01` is the first section that has to be fun.
7. **implement the filament.** last of the core movement verbs, and the first
   one that touches something other than the ground.
8. **do the art**, by hand, in the editor. `docs/AUTHORING.md` covers the
   materials, the theme, the fonts and the resolution.
9. **get five external testers** on the movement. that is Milestone 0's gate
   and it is the only thing between you and Milestone 1.

`docs/VISUAL_WORKFLOW.md` says which parts of the game are made by clicking
rather than by writing code, and which parts still need a script.

## the numbers you will be held to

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
| Ram shatter | 100 m/s, head-on. the Concord has no defence for it |
| thermal cloak | breaks above 8 m/s, and on any sprint, slide or shot |
| tick | 60 Hz fixed, `max_physics_steps_per_frame` 4 |
| ground plane | gameplay on X/z, Y for height. movement is camera-relative; `W`/`S` walk, `A`/`D` strafe |

`tests/test_tuning.gd` asserts all of that against `TECH_SPEC.md` §3. change
one without the other and the build fails. that is the deal.

also: no `randf()` in gameplay logic. section randomness comes from a seeded
`RandomNumberGenerator` per section, so ghosts and replays match. it is a
small rule to write down. it is also the rule that decides whether a
leaderboard means anything, so it stays written down.

## the milestones

locked in `GAME_DESIGN.md` §14. do not re-open them while Milestone 0 runs.

| Milestone | length | gate |
| --- | --- | --- |
| 0 — movement prototype | 2 weeks | 5 external testers say its satisfying, unprompted |
| 1 — vertical slice | 8 weeks | a 5-minute run is a toy people replay |
| 2 — systems & content | 12 weeks | an external team ships an alternate storyline |
| 3 — polish & ship | 8 weeks | public release, community forks > 0 |
| 4 — community era | ongoing | edition index, community maps, seasonal Fractures |

## do not do these yet

no combat in Milestone 1. movement first. the arsenal is written down and
locked as canon in `data/arsenal.json` and `docs/ARSENAL.md`, and the guns
land in Milestone 2.

no new Fractures beyond what Milestone 1 needs, and never remove one that has
shipped.

no accounts, no DRM, no mandatory network. that is the licence and the point.

nothing that breaks the 4 GB ceiling or the Compatibility renderer.

## where to read next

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
