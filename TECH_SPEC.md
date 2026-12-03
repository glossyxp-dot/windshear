# WINDSHEAR — technical specification

target: **Godot 4.7.2**, Compatibility renderer, low-resolution 3D, full 3D
gameplay on the ground plane, hard RAM ceiling of **4 GB**.

---

## 1. Renderer and art pipeline

| setting | value | why |
| --- | --- | --- |
| Renderer | **Compatibility** (opengl) | lowest VRAM/RAM of the three |
| internal resolution | **480×270** (320×240 in retro chapters) | every pixel is a big block |
| upscale | nearest-neighbour, integer scale (×2 = 960×540, ×3 = 1440×810, ×4 = 1920×1080) | chunky pixels, zero cost |
| colour depth | 8-bit | smooth gradients. no console emulation to band them |
| texture filtering | Nearest | pixel look, avoids mip memory |
| lighting | forward, baked vertex colours + few dynamic lights | cheap. shadows only on key lights |
| fog | aggressive, per-layer | depth cueing and hides draw distance |
| surface shader | a plain lit surface: colour, texture, glow | the look is the buffer, not the shader |

**the look is a low pixel density.** the picture is drawn into a 480×270 buffer
and blown up nearest-neighbour, so every pixel of the game is a big square
block. that is the whole effect.

it is not a console emulation. no vertex snapping. no affine warping. no
five-bit colour. no ordered dither. the snapping bent the walls and crawled
while you looked around. the colour depth pushed the dark surfaces onto the
first step and the walls that faced away from the sun disappeared into the
sky. the shader is a plain lit surface with no vertex stage, so neither can
happen again.

the numbers live in `addons/windshear/render/ws_pixel_density.gd`.
`tests/test_surface.gd` asserts the same values against the project's own
display settings. the window is pinned to the buffer at boot, so an editor
that rewrites the settings cannot change the look behind the suite's back:

```gdscript
window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
window.content_scale_size = Vector2i(480, 270)
```

the surface shader (`addons/windshear/render/ws_surface.gdshader`) is the
other half. what a surface is made of.

| knob | what it does |
| --- | --- |
| `albedo_color` | the colour of the surface |
| `albedo_texture` | an optional picture, sampled nearest |
| `use_albedo_texture` | whether the picture is used at all |
| `emission_color` | the colour of the glow |
| `emission_energy` | how hard it glows |

### the light of a section

| | |
| --- | --- |
| sun | `DirectionalLight3D`, rotation `(-55, -30, 0)`, energy 3.5, shadows on, shadow distance 60 m |
| fill light | ambient colour `(0.75, 0.8, 0.95)` at energy 1.5, in `assets/environments/section_light.tres` |
| sky | background colour `(0.043, 0.051, 0.078)` |

the sun is the key light. the fill light keeps the faces that turn away from
it from being pure black. a black wall against a dark sky is a wall that is
not there.

## 2. memory budget (hard limits)

```
Peak RSS        ≤ 2.5 GB target   |  3.0 GB hard-fail warning  |  4.0 GB absolute ceiling
VRAM            ≤ 512 MB
Internal buffer 480×270 × 4 bytes ≈ 0.5 MB
```

### allocation rules
- **cell streaming** — every section is a cell. resident set = current cell +
  one prefetched cell + a 2-cell hysteresis (unload only when 2 cells away).
- **per-cell budgets:** ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio.
  enforced by a CI script that walks the exported PCK and reports per-cell size.
- **no runtime mesh generation** (except ≤ 64-tri decals).
- **Pooled** regulators, parcels, damage numbers, pickups, VFX, audio players.
- **no allocation in `_process`/`_physics_process`** — use preallocated arrays.
- **texture atlases:** max 8 resident atlas pages per cell. VRAM compressed
  for colour, lossless for masks.

### streaming implementation
```
CellManager
  ├─ current_cell
  ├─ prefetch_cell
  └─ retired_cells (≤ 2, unloaded after hysteresis)
```
cells load asynchronously with `ResourceLoader.load_threaded_request()`. level
geometry is merged per cell into a small number of `MultiMeshInstance3D` /
`MeshInstance3D` nodes to keep draw calls ≤ 220.

## 3. gameplay architecture

### movement space
- gameplay is simulated in full 3D on the **X/z ground plane**, with Y for
  height. there is no fixed forward axis.
- movement is camera-relative. `W`/`S` walk along the camera's facing. `A`
  and `D` strafe across it.
- the view the game is played in is first person. the camera sits on the eye
  at 1.7 m. the mouse is captured and locked to the middle of the screen
  while a run is on. a dot in the middle of the frame is the crosshair.
- architecture is authored at full depth. foreground occluders, walkable
  ground, mid-ground structures, the city shell and a skybox.
- entities use `PhysicsBody3D` in 3D. the player's `CharacterBody3D` keeps
  horizontal velocity in X/z and vertical velocity in Y.

### camera
the lens is wide, because the game is about speed. the camera turns on a head
pivot at the eye, so looking up tilts the view instead of swinging it around
the body. the camera keeps the width of the picture, so 110° is 110° across and
the walls stand up straight. the lens does not move with the speed.

| feature | value |
| --- | --- |
| field of view | 110° across the picture, fixed |
| eye height | 1.7 m above the feet |
| mouse sensitivity | 0.0022 rad/px |
| controller sensitivity | 3.0 rad/s |
| pitch clamp | ±80°, so the view never flips over the top |
| mouse | captured while the view is up, Escape gives it back |

### player controller
the player node runs `addons/windshear/movement/lancer_controller.gd`. it is a
custom `CharacterBody3D`, not `SourcePlayer`. speed platforming needs
frame-exact control.

the controller reads the camera yaw through one exported property,
`camera_yaw_node`, which points at the head. there is no camera rig in the
project. the view is built by hand and lives in `world/fps/fps_view.tscn`.

| feature | value |
| --- | --- |
| max run speed | 14.0 m/s |
| ground accel / decel | 90 / 60 m/s² |
| air accel | 40 m/s², capped contribution 3.2 m/s (air-strafe) |
| gravity | 45 m/s² (jump apex ≈ 3.6 m) |
| jump velocity | 18 m/s, variable height, 8f coyote, 10f buffer |
| slide | 0.45 s, friction 6, starts above 5.0 m/s, cancels into jump |
| wall-jump | 2-frame window, +0.8 m/s, chain of 3, **hard ceiling 16.4 m/s** |
| wall-jump, `wall_kiss_chain` Fracture active | chain of 5, ceiling 18.0 m/s |
| Filament lock-on | 0.25 s cone assist, 18° half-angle |
| fixed timestep | 60 Hz physics, `max_physics_steps_per_frame` 4 |

the numbers above are duplicated in `addons/windshear/core/ws_tuning.gd`, and
`tests/test_tuning.gd` asserts the two against each other. they are the same
document in two forms. edit one and not the other and the test tells you,
which is the whole point of writing it that way.

**wall-jump definition.** a slide opens a 2-frame window. touching **any wall**
inside that window arms the jump. jumping while armed adds +0.8 m/s of
horizontal speed. the ground acceleration is skipped on that frame so it
cannot eat the boost again. a chain is three wall-jumps long and it expires
after 30 frames without a kiss.

the **16.4 m/s ceiling** is a hard horizontal speed limit on the boost.
14.0 (run) + 3 × 0.8 (a full chain) = 16.4. the discovery harness found a
chain reaching 26.00 m/s before the ceiling existed. the ceiling keeps the
full designed value of the technique and stops it being farmed.

the shipped `wall_kiss_chain` Fracture is what the old 18.0 m/s belongs to.
its registry text says the chain "stacks to ×5" and registry text never
changes once it has shipped, so the Fracture raises the cap to five and the
ceiling to 18.0 m/s (14.0 + 5 × 0.8). the controller exposes
`enable_wall_kiss_chain_fracture()` for it. the base game is three
wall-jumps and 16.4 m/s. the Fracture is the fifth wall-jump.

the base number moved down rather than the Fracture moving up. the cap was
three all along in the design, and the shipped registry text was the only
place saying five. reconciling it the other way would have taken a explicit
product decision, and nobody made one.

### input map
`[input]` in `project.godot` is generated by `tools/setup_input_map.gd`. never
hand-edit it, and never edit the generated section without editing the
generator, because the next run of the generator undoes you.

the scheme is fixed and `tests/test_input_map.gd` enforces it:

| | |
| --- | --- |
| move | `A` `D` |
| slide | `Ctrl`, or `S` |
| jump | `Space`, or `W` |
| ledge grab | `Q` |
| interact | `E` |
| Filament | `F` |
| primary fire | left mouse button |
| alt fire | right mouse button |
| camera | the mouse; the right stick on a pad |

the mouse does the camera and the two triggers, because the mouse is already
in the hand doing the camera. everything else is on the keyboard, and the
keyboard leaves the camera alone. WASD is a normal walk-around cluster, and
the walk follows the camera. the generator deletes actions that are no longer
in its table, so a renamed action cannot linger in `project.godot` forever.

### determinism
- fixed 60 Hz physics tick, `Engine.physics_ticks_per_second = 60`.
- `physics_jitter_fix = 0.0`. Godot's default jitter fix nudges the timestep
  so physics lines up with the frame rate. good for a smooth game. bad for a
  game where a run is compared frame by frame.
- no `randf()` in gameplay logic. a seeded `RandomNumberGenerator` per section
  (`section_id` hash) so replays and ghosts match.
- ghosts record position/rotation/frame at 20 Hz, delta-compressed (§5).
- the movement controller is a pure function of its input and its previous
  state: `simulate(delta, input)`. it does not read the clock, does not touch
  the scene tree beyond the physics queries it needs, and does not allocate.

### movement research
the shapes of these numbers come from Quake, GoldSrc, Doom, ULTRAKILL and
GRACE. the sources, the evidence confidence, the folklore corrections and the
design synthesis are in [`docs/MOVEMENT_RESEARCH.md`](docs/MOVEMENT_RESEARCH.md).

one rule governs the whole file. **a movement glitch is never implemented on
purpose.** the controller implements the verbs and nothing else. the
techniques that exist are consequences of the physics that the discovery
harness finds, not features that were built to be found.

## 4. level and section format

```
res://
  data/
    sections/            # 25 chapters × 12 sections
      cP1/sP1_01.tscn    # the five-chapter Fracture Year prequel
      ...
      c20/s20_12.tscn
    story/               # STORY LAYER — swappable by Editions
      c1/s1_01.beat.json
      dialogue/en.json
      endings.json
    cast.json            # the cast, their pronouns and their acts
    arsenal.json         # weapons, usable items, map utilities
    enemies.json         # the Concord roster
    player.json          # health, overheal, the speed thresholds
    fractures.json
    schedule.json        # Concord gate/regulation schedules
  world/                 # shared world geometry + rules
  addons/windshear/      # the open-source game code
```

### section scene
a section is a `PackedScene` containing:
- geometry (merged meshes, per-cell)
- colliders
- `SectionTrigger` volume (start/end, checkpoint, split marker)
- `RegulationGate` nodes (schedule-driven)
- `WindVolume` nodes (thermals, crosswinds, dead zones)
- `FilamentAnchor` nodes (zip / ring / hold)
- `Checkpoint`, `Parcel`, `RegulatorDrone`, `WindRegulator`, `HazardVolume`
- `BeatDirector` nodes (story beats, timed to section time)

### story layer (edition-swappable)
`story/` is data-only. the engine resolves beats against section ids and actor
ids. an Edition swaps the directory. the game detects it at boot and lists it
in the Edition browser.

## 5. speedrun systems

| feature | implementation |
| --- | --- |
| timer | `SectionTimer` per section; splits on section entry; frame-accurate (60 Hz) |
| splits UI | overlay, `Tab`, shows per-section times and deltas vs PB |
| ghost (Recall) | records player transform at 20 Hz into a `PackedFloat32Array`, delta + varint compressed; ~40 KB/minute |
| ghost playback | sampled and interpolated between keyframes |
| PB tracking | per-section best times, stored in `user://` (JSON) and exportable as `.wbsplit` |
| route sharing | route files (`.wbroute`) are plain text: section, entry frame, movement flags |
| style scoring | event-driven: chains, threads, no-touch; per-section and per-run |
| Precision mode | flags in the run config: `fractures=false`, `style=false`, `assists=false` |

### leaderboards
**no built-in server.** the game ships with:
- local PB + ghost storage
- export/import of `.wbsplit` / `.wbroute` files
- a documented HTTP format so the community can run their own board. the game
  can POST to a configurable URL, opt-in, no telemetry by default

free, server-free and fork-friendly.

## 6. Fracture implementation

each Fracture is a small, self-contained module with a stable id:

```gdscript
class_name Fracture
extends RefCounted

@export var id: StringName          # stable forever
@export var display_name: String
@export var category: StringName    # speed | precision | routing
@export var speedrun_legal: bool = true

func apply(ctx: FractureContext) -> void: ...
func should_trigger(ctx: FractureContext) -> bool: ...
```

registry in `data/fractures.json`, loaded at boot. policy: **never remove or
alter a shipped Fracture.** only add. Fracture logic lives outside gameplay
systems so it can be patched without touching core movement.

the **Fracture Codex** in-game is populated from `fractures.json` plus
community submissions from a JSON file the player can drop into `user://`.
submissions are name + description + optional clip link. the game merges them
without network access unless the player opts in.

## 7. cutscene system

two modes, both diegetic and both keeping the camera on Lancer:

```gdscript
enum BeatMode { AMBIENT, MAJOR }
```

| | AMBIENT | MAJOR |
| --- | --- | --- |
| player control | full | locked |
| world time | normal | `Engine.time_scale = 0` (scripts use unscaled time) |
| camera | on Lancer | locked to Lancer's last position, slight push-in |
| exit | any time, no penalty | beat script ends → 2-frame count → resume |

- beat scripts are `AnimationPlayer`-driven on in-frame actors.
- `Engine.time_scale = 0` pauses physics and gameplay, but `process_mode` on
  beat actors is `PROCESS_MODE_ALWAYS` and uses `Time.get_ticks_usec()` for
  unscaled timing.
- the camera is parented to Lancer, so freezing Lancer freezes the framing
  automatically. no camera nodes are ever handed to a cutscene.

## 8. accessibility

- remappable input (keyboard + controller), no motion-only verbs. the mouse
  carries the camera and the two triggers. everything else is on the keyboard,
  and nothing on the keyboard turns the camera.
- coyote time / input buffer / corner correction toggles ("assist" presets:
  off / standard / Relaxed). the assist state is recorded in the run config so
  leaderboards stay honest.
- colorblind-safe palettes. the wind direction is communicated by particle
  direction, not hue.
- subtitles always on, scalable, speaker-coloured.
- screen-shake, flash and chromatic aberration sliders.
- no flashing above 3 Hz. wind and flash effects respect photosensitivity
  settings.
- the timer can be hidden for casual play.

## 9. build and CI

- **Godot 4.7.2** (Compatibility renderer), exported templates pinned in the repo.

### engine version pin

| item | value |
| --- | --- |
| engine | Godot **4.7.2** |
| Linux binary used in CI / on Arch | `godot 4.7.2.stable.arch_linux.ed1daf0bf` (`pacman -S godot`) |
| Renderer | Compatibility (opengl) |
| export templates | 4.7.2.stable, pinned in the repo |
| physics | Jolt, fixed 60 Hz tick |

CI and the Arch PKGBUILD must use the **same** engine build as the project
(`project.godot → config/features` records `4.7`). when the engine is bumped:
update this table, `project.godot`, the export templates and the `NOTICE`
header in one commit, so contributors never hit a version mismatch.

- headless CI: import, unit tests, memory-budget check per cell, smoke test
  that boots each chapter and runs a scripted 60-second route.
  - the test runner is a **scene** (`res://tests/run_all.tscn`), not a
    `--script` main loop. a script main loop does not register the autoload
    singletons as global identifiers, so `WsGame` fails to compile there.
  - the import step is mandatory. without it there is no `.godot/`, no global
    class cache and no imported textures.
- release artifacts: Linux (x86_64), Windows (x86_64), plus a "no assets" build
  for developers.
- deterministic builds: fixed import order, no timestamps in exported data.

## 10. open-source structure and licensing

```
windshear/
  addons/windshear/        # game code (GPL-2.0-or-later)
  world/                   # shared world content (CC-BY-SA 4.0)
  data/story/              # official story layer (CC-BY-SA 4.0)
  data/sections/           # levels (CC-BY-SA 4.0)
  editions/                # community editions (each must be open source)
  tools/                   # dev tooling, memory budget checker
  docs/
  LICENSE                  # GNU GPL v2 (verbatim)
  NOTICE                   # attribution for bundled third-party assets
```

### licensing summary
| part | license | effect |
| --- | --- | --- |
| game code | **GPL-2.0-or-later** | anyone who ships a version built on this code must also ship its source under the same terms. Godot 4.7 is MIT → compatible. |
| content (levels, models, audio, art) | **CC-BY-SA 4.0** | reusable in other games, commercial included; derivatives share alike. |
| official story layer | **CC-BY-SA 4.0** | alternate storylines inherit share-alike. |
| community Editions | **open source required** for the official index | code is GPL by inheritance; data-only Editions are bound by the share-alike on reused assets. |

### what GPL means for the build and the runtime
- **Source conveyance:** the public repo + release tag *is* the corresponding
  source for every build (§3). no extra source archive needed.
- **no restrictions on running:** no DRM, no activation, no mandatory online
  check, no phone-home. those would violate the license.
- **no proprietary-linking exception.** closed-source games cannot link the
  engine. that is intentional. it is the mechanism that keeps community
  versions open.
- **Contributions:** every PR lands under GPL-2.0-or-later (see
  `CONTRIBUTING.md`). asset PRs land under CC-BY-SA 4.0.
- **Third-party code:** everything vendored goes in `NOTICE` with its own
  license and must be GPL-2.0-compatible. Godot (MIT), GUT/GdUnit (MIT), and
  any CC0 art must be listed.

### Edition format
```
my-edition/
  edition.json      # { "id", "name", "author", "story_path", "description",
                     #   "license": "GPL-2.0-or-later", "source_url": "..." }
  story/            # optional override of data/story
  assets/           # optional replacement art
```

the Edition browser reads `license` and `source_url` from `edition.json`. the
official index refuses to list an Edition that doesnt declare an open license
or doesnt point at its source. locally installed Editions still load. the
game never blocks what you run. the *official index* only curates.

no accounts, no DRM, no mandatory network.

### versioning and the copyleft
- every release is a git tag. the tag is the "corresponding source" for the
  matching binary.
- Fracture behaviour is part of the game's identity and is version-stable
  (§6), so forks stay compatible with community routes.
- a community fork that wants different licensing cant relicense the GPL
  code. it *can* write a new game with the same ideas and no borrowed code or
  assets. that is the intended freedom.

## 11. risk register

| risk | mitigation |
| --- | --- |
| speed feel is hard to tune | Milestone 0 is a 2-week pure-movement prototype with a hard "it feels good" gate |
| Fractures feel like bugs to reviewers | ship an official Fracture Codex, name them, and explain the design intent in-game |
| open-sourcing lets a fork dilute the identity | trademark + clear naming; editions are explicitly supported and credited |
| GPL blocks a commercial closed-source game people want | accepted deliberately. the copyleft is the point. a closed-source alternative is allowed if it borrows no code or assets |
| RAM creep from community content | per-cell budgets + CI gate + a "mod content must respect budget" rule in the contribution guide |
| time-stop cutscenes feel cheap | keep them rare (8–12 per game), in-frame, and let the world visibly freeze |
| the input scheme drifts away from what was agreed | `tests/test_input_map.gd` reads the map and fails the build on any action without a keyboard binding |
| a wall-jump chain gets farmed for a bigger number | the hard ceiling of 16.4 m/s, plus the characterisation suite that plays the technique against the controller |

the last two are the ones that actually happened. everything else in this
table is a guess.
