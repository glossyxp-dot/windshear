# WINDSHEAR — technical specification

It is evident that one target drives every technical choice in this project: **Godot 4.7.2**, the Compatibility renderer, and low-resolution 3D. The gameplay is full 3D on the ground plane, and the RAM ceiling is hard at **4 GB**.

## 1. The Renderer

| setting | value | why |
| --- | --- | --- |
| Renderer | **Compatibility** (opengl) | lowest VRAM/RAM of the three |
| internal resolution | **480×270** (320×240 in retro chapters) | every pixel is a big block |
| upscale | nearest-neighbour, integer scale (×2 = 960×540, ×3 = 1440×810, ×4 = 1920×1080) | chunky pixels, zero cost |
| colour depth | 8-bit | smooth gradients. No console emulation to band them |
| texture filtering | Nearest | pixel look, avoids mip memory |
| lighting | forward, baked vertex colours + few dynamic lights | cheap. Shadows only on key lights |
| fog | aggressive, per-layer | depth cueing and hides draw distance |
| surface shader | a plain lit surface: colour, texture, glow | the look is the buffer, not the shader |

**The look is a low pixel density.** The picture is drawn into a 480×270 buffer and blown up nearest-neighbour, so every pixel of the game is a big square block. That is the whole effect.

It is not a console emulation, and this matters. No vertex snapping, no affine warping, no five-bit colour, no ordered dither. The snapping bent the walls and made them crawl while you looked around. The colour depth pushed the dark surfaces onto the first step, and walls that faced away from the sun vanished into the sky. The shader is now a plain lit surface with no vertex stage, so neither problem can come back.

The numbers live in `addons/windshear/render/ws_pixel_density.gd`, and `tests/test_surface.gd` asserts the same values against the project's own display settings. The window is pinned to the buffer at boot, because an editor that rewrites those settings cannot be allowed to change the look behind the suite's back:

```gdscript
window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
window.content_scale_size = Vector2i(480, 270)
```

The surface shader (`addons/windshear/render/ws_surface.gdshader`) is the other half of the look — what a surface is made of.

| knob | what it does |
| --- | --- |
| `albedo_color` | the colour of the surface |
| `albedo_texture` | an optional picture, sampled nearest |
| `use_albedo_texture` | whether the picture is used at all |
| `emission_color` | the colour of the glow |
| `emission_energy` | how hard it glows |

### Section Light

| | |
| --- | --- |
| sun | `DirectionalLight3D`, rotation `(-55, -30, 0)`, energy 3.5, shadows on, shadow distance 60 m |
| fill light | ambient colour `(0.75, 0.8, 0.95)` at energy 1.5, in `assets/environments/section_light.tres` |
| sky | background colour `(0.043, 0.051, 0.078)` |

The sun is the key light. The fill light keeps the faces that turn away from it from going pure black, because a black wall against a dark sky is a wall that is not there.

## 2. Memory Budget

```
Peak RSS        ≤ 2.5 GB target   |  3.0 GB hard-fail warning  |  4.0 GB absolute ceiling
VRAM            ≤ 512 MB
Internal buffer 480×270 × 4 bytes ≈ 0.5 MB
```

### Allocation

- **Cell streaming** — every section is a cell. Resident set = current cell + one prefetched cell + a 2-cell hysteresis (unload only when 2 cells away).
- **Per-cell budgets:** ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio, enforced by a CI script that walks the exported PCK and reports per-cell size.
- **No runtime mesh generation** (except ≤ 64-tri decals).
- **Pooled** — regulators, parcels, damage numbers, pickups, VFX, audio players.
- **No allocation in `_process`/`_physics_process`** — use preallocated arrays.
- **Texture atlases:** max 8 resident atlas pages per cell. VRAM compressed for colour, lossless for masks.

### Streaming

The CellManager holds three cells. `current_cell` is the one you are in, `prefetch_cell` is the one it loads ahead of you, and `retired_cells` are the ones you left — at most 2 of them, unloaded after hysteresis.

Cells load asynchronously with `ResourceLoader.load_threaded_request()`. Level geometry is merged per cell into a small number of `MultiMeshInstance3D` / `MeshInstance3D` nodes to keep draw calls at or under 220.

## 3. Gameplay

### Movement Space

- Gameplay is simulated in full 3D on the **X/z ground plane**, with Y for height. There is no fixed forward axis.
- Movement is camera-relative: `W`/`S` walk along the camera's facing, and `A`/`D` strafe across it.
- **First person.** The game is played in first person. The camera sits on the eye at 1.7 m, and the mouse is captured and locked to the middle of the screen. It stays that way while a run is on, and a dot in the middle of the frame is the crosshair.
- Architecture is authored at full depth — foreground occluders, walkable ground, mid-ground structures, the city shell and a skybox.
- Entities use `PhysicsBody3D` in 3D. The player's `CharacterBody3D` keeps horizontal velocity in X/z and vertical velocity in Y.

### Camera

The lens is wide, because the game is about speed. The camera turns on a head pivot at the eye, so looking up tilts the view instead of swinging it around the body. The camera keeps the width of the picture, so 110° is 110° across and the walls stand up straight. The lens does not move with the speed.

| feature | value |
| --- | --- |
| field of view | 110° across the picture, fixed |
| eye height | 1.7 m above the feet |
| mouse sensitivity | 0.0022 rad/px |
| controller sensitivity | 3.0 rad/s |
| pitch clamp | ±80°, so the view never flips over the top |
| mouse | captured while the view is up, Escape gives it back |

### Player Controller

The player node runs `addons/windshear/movement/lancer_controller.gd`. It is a custom `CharacterBody3D`, not `SourcePlayer`, because speed platforming needs frame-exact control.

The controller reads the camera yaw through one exported property, `camera_yaw_node`, which points at the head. There is no camera rig in the project; the view is built by hand and lives in `world/fps/fps_view.tscn`.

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

The numbers above are duplicated in `addons/windshear/core/ws_tuning.gd`, and `tests/test_tuning.gd` asserts the two against each other. They are the same document in two forms: edit one and not the other, and the test tells you. That is the whole point of writing it that way.

**Wall-jump definition.** A slide opens a 2-frame window touching **any wall**. Inside that window arms the jump. Jumping while armed adds +0.8 m/s of horizontal speed, and the ground acceleration is skipped on that frame so it cannot eat the boost again. A chain is three wall-jumps long and it expires after 30 frames without a kiss.

The **16.4 m/s ceiling** is a hard horizontal speed limit on the boost: 14.0 (run) + 3 × 0.8 (a full chain) = 16.4. The discovery harness found a chain reaching 26.00 m/s before the ceiling existed. The ceiling keeps the full designed value of the technique and stops it being farmed.

The shipped `wall_kiss_chain` Fracture is what the old 18.0 m/s belongs to. Its registry text says "stacks to ×5", and registry text never changes once it has shipped. The Fracture raises the cap to five and the ceiling to 18.0 m/s (14.0 + 5 × 0.8), and the controller exposes `enable_wall_kiss_chain_fracture()` for it. The base game is three wall-jumps and 16.4 m/s; the Fracture is the fifth wall-jump.

The base number moved down, not the Fracture moving up. The cap was three all along in the design, and the shipped registry text was the only place saying five. Reconciling it the other way would have taken an explicit product decision — nobody made one.

### Input Map

`[input]` in `project.godot` is generated by `tools/setup_input_map.gd`. Never hand-edit it, and never edit the generated section without editing the generator: the next run of the generator undoes you.

The scheme is fixed, and `tests/test_input_map.gd` enforces it:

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

The mouse does the camera and the two triggers, because it is already in your hand doing the camera. Everything else is on the keyboard, and the keyboard leaves the camera alone. WASD is a normal walk-around cluster, and the walk follows the camera. The generator deletes actions that are no longer in its table, so a renamed action cannot linger in `project.godot` forever.

### Determinism

- Fixed 60 Hz physics tick, `Engine.physics_ticks_per_second = 60`.
- `physics_jitter_fix = 0.0`. Godot's default jitter fix nudges the timestep so physics lines up with the frame rate — good for a smooth game, bad for a game where a run is compared frame by frame.
- No `randf()` in gameplay logic. A seeded `RandomNumberGenerator` per section (`section_id` hash) keeps replays and ghosts matching.
- Ghosts record position/rotation/frame at 20 Hz, delta-compressed (§5).
- The movement controller is a pure function of its input and its previous state: `simulate(delta, input)`. It does not read the clock, does not touch the scene tree beyond the physics queries it needs, and does not allocate.

### Movement Research

The shapes of these numbers come from Quake, GoldSrc, Doom, ULTRAKILL and GRACE. The sources, the evidence confidence, the folklore corrections and the design synthesis are in [`docs/MOVEMENT_RESEARCH.md`](docs/MOVEMENT_RESEARCH.md).

One rule governs the whole file: **a movement glitch is never implemented on purpose.** The controller implements the verbs and nothing else. The techniques that exist are consequences of the physics, and the discovery harness finds them — they are not features built to be found.

## 4. Sections

```
res://.
  data/.
    sections/            # 25 chapters × 12 sections.
      cP1/sP1_01.tscn    # the five-chapter Fracture Year prequel.
      ...
      c20/s20_12.tscn.
    story/               # STORY LAYER — swappable by Editions.
      c1/s1_01.beat.json.
      dialogue/en.json.
      endings.json.
    cast.json            # the cast, their pronouns and their acts.
    arsenal.json         # weapons, usable items, map utilities.
    enemies.json         # the Concord roster.
    player.json          # health, overheal, the speed thresholds.
    fractures.json.
    schedule.json        # Concord gate/regulation schedules.
  world/                 # shared world geometry + rules.
  addons/windshear/      # the open-source game code.
```

### Section Scene

A section is a `PackedScene` containing:

- geometry (merged meshes, per-cell)
- colliders
- `SectionTrigger` volume (start/end, checkpoint, split marker)
- `RegulationGate` nodes (schedule-driven)
- `WindVolume` nodes (thermals, crosswinds, dead zones)
- `FilamentAnchor` nodes (zip / ring / hold)
- `Checkpoint`, `Parcel`, `RegulatorDrone`, `WindRegulator`, `HazardVolume`
- `BeatDirector` nodes (story beats, timed to section time)

### Story Layer

`story/` is data-only. The engine resolves beats against section ids and actor ids. An Edition swaps the directory, and the game detects it at boot and lists it in the Edition browser.

## 5. Speedrun Systems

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

### Leaderboards

**No built-in server.** The game ships with:

- Local PB + ghost storage.
- Export/import of `.wbsplit` / `.wbroute` files.
- A documented HTTP format so the community can run their own board. The game can POST to a configurable URL — opt-in, with no telemetry by default.

Free, server-free and fork-friendly.

## 6. Fractures

Each Fracture is a small, self-contained module with a stable id:

```gdscript
class_name Fracture
extends RefCounted

@export var id: StringName          # stable forever.
@export var display_name: String.
@export var category: StringName    # speed | precision | routing.
@export var speedrun_legal: bool = true.

func apply(ctx: FractureContext) -> void: ...
func should_trigger(ctx: FractureContext) -> bool: ...
```

The registry is in `data/fractures.json`, loaded at boot. The policy is simple: **never remove or alter a shipped Fracture**, only add. Fracture logic lives outside the gameplay systems so it can be patched without touching core movement.

The **Fracture Codex** in-game is populated from `fractures.json` plus community submissions. Submissions come from a JSON file the player can drop into `user://` — a name, a description and an optional clip link. The game merges them without network access unless the player opts in.

## 7. Cutscenes

There are two modes, both diegetic and both keeping the camera on Lancer:

```gdscript
enum BeatMode { AMBIENT, MAJOR }
```

| | AMBIENT | MAJOR |
| --- | --- | --- |
| player control | full | locked |
| world time | normal | `Engine.time_scale = 0` (scripts use unscaled time) |
| camera | on Lancer | locked to Lancer's last position, slight push-in |
| exit | any time, no penalty | beat script ends → 2-frame count → resume |

- Beat scripts are `AnimationPlayer`-driven on in-frame actors.
- `Engine.time_scale = 0` pauses physics and gameplay, but `process_mode` on beat actors is `PROCESS_MODE_ALWAYS` and uses `Time.get_ticks_usec()` for unscaled timing.
- The camera is parented to Lancer, so freezing Lancer freezes the framing automatically. No camera nodes are ever handed to a cutscene.

## 8. Accessibility

- Remappable input (keyboard + controller). No motion-only verbs. The mouse carries the camera and the two triggers, and nothing on the keyboard turns the camera.
- Coyote time / input buffer / corner correction toggles ("assist" presets: off / standard / Relaxed), with the assist state recorded in the run config so leaderboards stay honest.
- Colorblind-safe palettes. Wind direction is communicated by particle direction, not hue.
- Subtitles always on, scalable, speaker-coloured.
- Screen-shake, flash and chromatic aberration sliders.
- No flashing above 3 Hz. Wind and flash effects respect photosensitivity settings.
- The timer can be hidden for casual play.

## 9. Build

- **Godot 4.7.2** (Compatibility renderer), exported templates pinned in the repo.

### Engine Pin

| item | value |
| --- | --- |
| engine | Godot **4.7.2** |
| Linux binary used in CI / on Arch | `godot 4.7.2.stable.arch_linux.ed1daf0bf` (`pacman -S godot`) |
| Renderer | Compatibility (opengl) |
| export templates | 4.7.2.stable, pinned in the repo |
| physics | Jolt, fixed 60 Hz tick |

CI and the Arch PKGBUILD must use the **same** engine build as the project (`project.godot → config/features` records `4.7`). When the engine is bumped, update this table, `project.godot`, the export templates and the `NOTICE` header in one commit so contributors never hit a version mismatch.

- Headless CI: import, unit tests, memory-budget check per cell. A smoke test boots each chapter and runs a scripted 60-second route.
  - The test runner is a **scene** (`res://tests/run_all.tscn`), not a `--script` main loop, because a script main loop does not register the autoload singletons as global identifiers and `WsGame` fails to compile there.
  - The import step is mandatory: without it there is no `.godot/`, no global class cache and no imported textures.
- Release artifacts: Linux (x86_64), Windows (x86_64), plus a "no assets" build for developers.
- Deterministic builds: fixed import order, no timestamps in exported data.

## 10. Licensing

```
windshear/.
  addons/windshear/        # game code (GPL-2.0-or-later)
  world/                   # shared world content (CC-BY-SA 4.0)
  data/story/              # official story layer (CC-BY-SA 4.0)
  data/sections/           # levels (CC-BY-SA 4.0)
  editions/                # community editions (each must be open source)
  tools/                   # dev tooling, memory budget checker.
  docs/.
  LICENSE                  # GNU GPL v2 (verbatim)
  NOTICE                   # attribution for bundled third-party assets.
```

### Licensing Summary

| part | license | effect |
| --- | --- | --- |
| game code | **GPL-2.0-or-later** | anyone who ships a version built on this code must also ship its source under the same terms. Godot 4.7 is MIT → compatible. |
| content (levels, models, audio, art) | **CC-BY-SA 4.0** | reusable in other games, commercial included; derivatives share alike. |
| official story layer | **CC-BY-SA 4.0** | alternate storylines inherit share-alike. |
| community Editions | **open source required** for the official index | code is GPL by inheritance; data-only Editions are bound by the share-alike on reused assets. |

### What GPL Means

- **Source conveyance.** The public repo + release tag *is* the corresponding source for every build (§3). No extra source archive needed.
- **No restrictions on running.** No DRM, no activation, no mandatory online check, no phone-home. Those would violate the license.
- **No proprietary-linking exception.** Closed-source games cannot link the engine, and that is intentional: it is the mechanism that keeps community versions open.
- **Contributions.** Every PR lands under GPL-2.0-or-later (see `CONTRIBUTING.md`). Asset PRs land under CC-BY-SA 4.0.
- **Third-party code.** Everything vendored goes in `NOTICE` with its own license and must be GPL-2.0-compatible. Godot (MIT), GUT/GdUnit (MIT). Any CC0 art must be listed.

### Edition Format

```
my-edition/.
  edition.json      # { "id", "name", "author", "story_path", "description",
                     #   "license": "GPL-2.0-or-later", "source_url": "..." }
  story/            # optional override of data/story.
  assets/           # optional replacement art.
```

The Edition browser reads `license` and `source_url` from `edition.json`. The official index refuses to list an Edition that does not declare an open license, and it refuses one that does not point at its source. Locally installed Editions still load, because the game never blocks what you run. The *official index* only curates.

No accounts. No DRM. No mandatory network.

### Versioning and the Copyleft

- Every release is a git tag. The tag is the "corresponding source" for the matching binary.
- Fracture behaviour is part of the game's identity and is version-stable (§6). Forks stay compatible with community routes.
- A community fork that wants different licensing cannot relicense the GPL code. It *can* write a new game with the same ideas and no borrowed code or assets. That is the intended freedom.

## 11. Risk Register

| risk | mitigation |
| --- | --- |
| Speed feel is hard to tune | Milestone 0 is a 2-week pure-movement prototype with a hard "it feels good" gate |
| Fractures feel like bugs to reviewers | Ship an official Fracture Codex. Name them. Explain the design intent in-game. |
| Open-sourcing lets a fork dilute the identity | Trademark + clear naming. Editions are explicitly supported and credited. |
| GPL blocks a commercial closed-source game people want | Accepted deliberately. The copyleft is the point. A closed-source alternative is allowed if it borrows no code or assets. |
| RAM creep from community content | Per-cell budgets + CI gate + a "mod content must respect budget" rule in the contribution guide |
| Time-stop cutscenes feel cheap | Keep them rare (8–12 per game), in-frame, and let the world visibly freeze |
| The input scheme drifts away from what was agreed | `tests/test_input_map.gd` reads the map and fails the build on any action without a keyboard binding |
| A wall-jump chain gets farmed for a bigger number | The hard ceiling of 16.4 m/s, plus the characterisation suite that plays the technique against the controller |

Of all of these, the last two are the ones that actually happened. Everything else in the table is a guess.
