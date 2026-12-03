# WINDSHEAR: dev directions

> a goldsrc 3D speed-and-precision platformer. free and open source, built so
> the community can tell its own stories inside the same world.

> **state of this page.** it describes the stage-one build. the game content
> it names — the menu, the HUD, the rooms and the test maps — has been
> removed, and the project is a clean base. `START_HERE.md` says where the
> project is now.

**One-line pitch:** *twenty years ago, the Longhorn Biological Facility made a
hypersmart organism that took over the world. today, Lancer Ivanov is going to
punch through the sky-canopy and set the wind free.*

---

## 0. design pillars

1. **velocity is only part of it.** the pacing splits between movement, combat,
   puzzles and stealth. a section usually asks for one of them and punishes you
   for solving it with the others. speed is the sharpest tool in the box, not
   the whole box.
2. **the world is a machine, not a monster.** the antagonist is human made. it
   is a war organism called **the Concord**, and it caged the world to prevent
   catastrophe. that argument *is* the main point of the game.
3. **Lancer is the main character, and Lancer never speaks.** everything Lancer
   says is a line they run. the player frees the world from containment, not
   from an invasion.
4. **first person, with camera discipline.** the camera is on the eye and never
   leaves Lancer. cutscenes happen in the world, not in a separate film.
5. **deep world, flat pixels.** Low-poly 3D at 480×270, staged like a diorama.
   layered architecture, fog, layered light, big silhouettes.
6. **Fractures are real.** the Concord is old and patched, and some of the
   cracks ship on purpose, so a hyper-competent player can go and find one,
   name it and use it.
7. **free, open, forkable.** code, assets and level format are all open, and an
   alternative storyline counts as content rather than as a mod of an SDK.

seven of them, and they argue with each other in places. a game about speed
that forgets about combat is a toy. a game about combat that forgets about
speed is a shooter. I want the argument in the middle.

---

## 1. the world: the Concord

not aliens, not nature. a machine that a human high command deployed, twenty
years ago, to stop a war that was very nearly the end of everything.

the long version is `docs/CONCORD.md`. this is the design intent.

### the Fracture Year

a modern global war escalated toward total human extinction. high command
dropped an autonomous biomechanical siege organism out of the **Longhorn
Biological Facility** and called it **the Concord**. it took the cities in
weeks. war casualties hit zero, and the price was the sky.

the Concord occupies every surface city directly now and holds the upper
atmosphere beneath a sun-choking canopy. under that canopy humanity survives
in **Quarantine blocks**: sealed districts on the surface, rations delivered,
streets patrolled, the central Spire looming over the fog.

### the Concord Monolith

the Concord swallowed the Longhorn Biological Facility. what is left over the
ruins is the **Concord Monolith**: a massive, featureless biomechanical cube.
inside, the corridors are Longhorn's own, same tile floors, same lab signage,
stretched to cathedral proportions, with vertical shafts that go up further than
the building ever did and dozens of extra pathways that no engineer drew. the
Concord did not design it. it grew it, and it kept the signage, because signage
was cheap.

Act IV is the inside of that cube, and it is where the game's history is kept.

### what it enforces

Crossing sector walls, climbing toward the canopy, or carrying unapproved
hardware or data between blocks is forbidden. all three, because all three are
how a second war would start.

it enforces them the only way it can, by denying ground. **Quarantine
Bulkheads** slam shut across a street. **purge and Sterilization Protocols**
flood a sector with hazards. **Interdiction nodes** sit over the bridges and
the shafts and hold their arc.

### the blind spot

every one of those defences was built against a slow infiltrator or a demolition
team. none of it was designed for somebody who crosses at fourteen metres a
second because the route gives them no other choice.

wind is not illegal either. nobody thought to make it illegal. it is just the
one thing in the city that moves faster than a door can close.

the Concord's sensors read speed in the same unit the rest of the game does.
fourteen metres a second is a sprint and gets logged as one. sixteen point
four, reached through a wall-jump chain, is a route it has to answer. a
hundred, head-on, is the only number that opens a Concord Ram.

### why it hunts Lancer

Lancer Ivanov is a courier. licensed to run approved manifests inside one
block, paid to carry what the schedule lists. Lancer carries what the schedule
does not: messages, radio transceivers, memory drives, whatever one block needs
to hear from another.

to a siege organism built to stop factions coordinating, a courier reconnecting
isolated populations looks exactly like a command network forming.

### the growth

where concrete tore in the fighting, the Concord grew living scar tissue:
**Grown Seams** that run warm, deform underfoot and bleed when scraped. where
industrial vents froze, it grew organic collars. it has no face and no ego, and
it talks through PA chimes, klaxons and schedule boards.

the seams are not alive in any way a person would recognise. they close gaps
because closing gaps is what they were told to do. the Concord's own bulletins
call new growth "within tolerance", which is true from where it sits.

### the dilemma

freeing the sky means the war can start again. the Concord is not evil and it
is not stupid. it did what it was told for twenty years and nobody ever asked
it whether the cage is worth the sky.

the game never answers that. it asks who gets to decide, and it shows that both
sides have killed people.

### cast

the full roster, with pronouns and acts, lives in `data/cast.json`. the canon
test checks that every speaker in the dialogue file is on that list and that
only Lancer is silent and pronounless.

- **Lancer Ivanov** (no pronouns). a surface courier in their twenties or
  thirties. Lancer never speaks. everything Lancer communicates is a line they
  run, a parcel they hand over, or a parcel they do not. no pronouns in
  dialogue, no gendered voice direction, no gendered framing, anywhere in any
  locale.
- **Ilsa Renn** (she/her). the prequel protagonist, Lancer's mentor, and the
  Concord's FIRST RUNNER. a veteran smuggler who trained Lancer, and a
  military dispatch runner during the Fracture Year who survived the Concord's
  drop and carved the first illegal routes across the walls. she is silent in
  the prequel, like Lancer. in the present day she talks, and what she says is
  usually a route.
- **Warden Saye** (she/her). human containment enforcement. in the prequel she
  is a young logistics officer watching the war spiral. twenty years later she
  is the exhausted administrator who signed the isolation accords and believes
  the walled blocks are the only way humanity survives. she talks at Lancer
  across checkpoints and security glass, and never gets an answer back.
- **THE CONCORD.** the siege organism itself. it speaks in containment logs and
  schedule bulletins. it is never a face.
- **FIRST RUNNER.** the designation the Concord gives Ilsa's recorded movement
  profile. it has been running her route as a patrol training model for twenty
  years, against every courier it can see.
- **Dr. Aris Thorne** (he/him). lead biomechanical containment researcher at
  the Longhorn Biological Facility. in the Fracture Year he gives Ilsa the
  facility's master override key during the drop. twenty years later Lancer
  finds his audio logs, and a frail, surviving Thorne inside the expanded
  Concord Monolith.
- **Sergeant Miller** (he/him). an exhausted infantry squad leader holding the
  perimeter around central station and the Longhorn Facility while Ilsa runs
  encryption keys through active warzones. prequel only, chapters P1 to P3.
- **Henrik Solberg** (he/him). an underground block machinist in Quarantine
  block 404 and a former wind Regulator technician. he maintains Lancer's
  Filament tether, repairs salvaged rifles, and assembles the L-01 Arc-Lance
  out of regulator parts.
- **Talia Korr** (she/her). a signal operator for the Free-Band network. she
  links shortwave transmitters across the block Seam and feeds Lancer tactical
  intel over a one-way earpiece while Lancer stays silent.
- **CIVIL DEFENSE.** the civil-defence broadcasts of the Fracture Year. a
  channel with a voice on it and nobody behind it, and the last thing anybody
  hears before the Concord takes the sky.

### endings (3)

**OPEN WEATHER.** Lancer shatters the canopy regulator core. the iris tears
open, flooding the walled cities below with direct sunlight and wild storms.
humanity is free to reconnect, and free to fight again.

**UNDER REGULATION.** Lancer leaves the canopy core intact, accepting Saye's
bargain, and walks back down into the overcast, walled-in city to run safe,
scheduled laps forever.

**THE SECOND FRACTURE.** hidden, and it needs the Fracture routes. Lancer does
not choose. they make the world *uncontainable* by exploiting every Fracture at
once, short-circuiting the area-denial grid so the Concord can never seal a
sector wall or close the sky again. the war-organism lives on as a hollowed-out
monument beneath an open sky. all 12 Fractures required.

---

## 2. movement model (the core)

**ground plane:** gameplay happens on X/z, with Y for height. movement is
camera-relative: `W` walks away from the camera, `S` walks back, `A` and `D`
strafe. speed reads off the horizontal vector, precision off the jump arc.

### verbs

| verb | input | feel |
| --- | --- | --- |
| move | `W` `A` `S` `D` | camera-relative walk; top speed ~14 m/s; quick, snappy accel; momentum *not* preserved on turnaround |
| slide | `Ctrl` while running | lowers profile, preserves speed, cancellable; friction ramp |
| jump / double jump | `Space` | variable height, 8-frame coyote time, 10-frame input buffer |
| wall contact | into a wall | slide along, preserves speed; **wall-jump chain**, three jumps long |
| ledge grab | `Q` at a ledge | 0.15 s snap, generous corner correction |
| air control | `W` `A` `S` `D` in air | strong but not total; air-strafe mini-accel (precision tech) |
| Filament (tether) | `F` | 3 anchor types, 0.25 s lock-on, *not* a grapple hook |

the mouse does the camera and the two triggers, and it is the only thing that
does the camera on a keyboard and mouse setup. the keyboard carries movement
and everything else. WASD is a normal walk-around cluster, and because the walk
follows the camera, turning the view turns the route. the full scheme is in
`docs/CONTROLS.md`.

### possible techniques

every boost comes from a specific, nameable input sequence. the speedrun scene
calls these **moves**:

- **Slide-hop.** jump at the end of a slide. the bread-and-butter combo.
- **wall-jump.** hit a wall while sliding and jump while the touch is armed.
  +0.8 m/s per jump, and a chain of three in the base game. the
  `wall_kiss_chain` Fracture takes the chain to five.
- **Zip.** Filament to a *zip anchor*, a taut cable along the route: instant
  launch along the anchor line, and your speed survives the transition.
- **Overdrive.** carrying an Overcharge cell. 12 s of +18% speed with the timer
  visible.
- **Thread.** Passing through a gap with less than 0.8 m of clearance without
  touching it. style points and a little speed on exit.
- **Fracture dash.** the deliberate bugs (§4).

### Precision layer

Precision is not a mini-game. it is the *same* run done cleaner. a precision
run is the same route with fewer inputs, no wasted frames, tighter arcs, and no
style. the game ranks both. the leaderboards are **time** (any route) and
**precision** (no style, no Fractures, no assists).

---

## 3. speed and precision as a scoring system

two independent rankings, so there is always a ladder:

| run type | rules | what it rewards |
| --- | --- | --- |
| **time** | any route, any assists, Fractures allowed | knowing the fastest line |
| **Precision** | no Fractures, no style moves, no assists, all routes legal | frame-tight execution |
| **style** | scored separately, 0–100k | flow: chains, threads, no wall bumps |

style points come from slide chains, wall-jump chains, the thread bonus, the
no-touch bonus, air time and a "flow" multiplier for chaining without touching
the ground. style is a *secondary* objective, so speedrunners do not have to
choose between fast and cool. Precision runs ban style entirely, which keeps
the two ladders honest.

---

## 4. Fractures: the deliberate bugs

the Concord is old and patched, and it has **cracks**. some of them ship on
purpose. finding one, naming it and exploiting it is a legitimate mastery path,
and the game treats it as a feature.

### the twelve Fractures

| # | name | trigger | effect |
| --- | --- | --- | --- |
| 1 | **Seam Skip** | Crossing the seam between two streaming cells during a load frame | zero speed loss, skips a checkpoint |
| 2 | **Wind Pocket** | leaving a downdraft at the exact frame | 1.6× launch impulse |
| 3 | **Wall-Kiss Chain** | contacting a wall within 2 frames of a slide start | +0.8 m/s, stacks to ×5 |
| 4 | **Zip Transfer** | releasing a zip anchor within 3 frames of contact | keeps 140% of speed |
| 5 | **Gate Timing** | Passing a closing Concord gate on the frame it starts to open | gate never re-closes on you |
| 6 | **Regulator Overdraw** | sliding along a wind regulator's exhaust vent | free acceleration, ignores friction |
| 7 | **Grav-Lift Double** | re-grabbing a filament anchor during ascent | second pull at full force |
| 8 | **Frame Skip** | jump buffering across a 2-frame landing | skips the landing animation entirely |
| 9 | **The Long Fall** | falling past a floor's collision LOD switch | passes through one floor, lands below |
| 10 | **Cascade** | killing a regulator drone mid-spin | +0.4 s of air control, no friction |
| 11 | **Sound Skip** | triggering a sound cue on the exact frame of a section transition | cue doesnt play, doesnt interrupt |
| 12 | **The First Runner's Path** | reaching Chapter 13's fracture site with all 11 other Fractures known | Unlocks the third ending |

Fracture 3 is worth a note. the base wall-jump chain is three and tops out at
16.4 m/s. the Fracture is what takes the chain to five and the ceiling to
18.0 m/s, and the registry text above is the shipped wording, which does not
change. `addons/windshear/movement/lancer_controller.gd` has
`enable_wall_kiss_chain_fracture()` for it.

### where the Fractures live

the twelve are spread across the present-day chapters and no two sit in the
same act. treat this as a guide rather than a promise. a player is meant to
find most of them by breaking the game, not by reading a list.

| # | name | first reachable | master route |
| --- | --- | --- | --- |
| 1 | Seam Skip | 9 — THE QUIET LINE | 12 — BLOCK SEAM |
| 2 | Wind Pocket | 5 — VENTWORKS | 6 — HOT PLENUM |
| 3 | Wall-Kiss Chain | 1 — THE LATTICE | 4 — THE LOOP |
| 4 | Zip Transfer | 9 — THE QUIET LINE | 10 — CARGO SPINE |
| 5 | Gate Timing | 1 — THE LATTICE | 18 — THE INNER RING |
| 6 | Regulator Overdraw | 5 — VENTWORKS | 7 — THE REGULATOR BELT |
| 7 | Grav-Lift Double | 6 — HOT PLENUM | 17 — HOLLOW SPIRE |
| 8 | Frame Skip | 8 — SPINE BASEMENT | 10 — CARGO SPINE |
| 9 | The Long Fall | 6 — HOT PLENUM | 8 — SPINE BASEMENT |
| 10 | Cascade | 7 — THE REGULATOR BELT | 16 — THE FIRST RUNNER |
| 11 | Sound Skip | 11 — THE LONG FREIGHT | 19 — CANOPY LADDER |
| 12 | The First Runner's Path | 13 — THE FRACTURE YARD | needs the other eleven |

### design rules for Fractures

- **intentional, not accidental.** each one is deliberately implemented,
  documented internally and kept stable across versions (versioned in
  `fractures.json`).
- **never mandatory.** every Fracture route is skippable by a slower line, so
  the base game is complete without them. they are *optional mastery*.
- **never crash the game.** they must not soft-lock, so they are guarded.
- **Discoverable but not advertised.** the game ships with a **Fracture Codex**
  that starts empty. players submit a name and a proof clip, the community
  votes, and accepted Fractures get documented in-game *and* in the repo.
- **Speedrun-safe.** Fractures are legal in time runs and banned in Precision
  runs.
- **version-stable.** "fixing" a Fracture would be a nerf for the community. the
  policy is simple: never remove one, only add new ones.

---

## 5. 3D and the camera

### staging

gameplay is fully 3D on the ground plane, and the world is built at full depth
around it. Rendering is low-poly models at an internal **480×270**, upscaled
with nearest-neighbour, with flat-ish lighting and a lot of fog and silhouette.
depth comes from **layered architecture**: foreground occluders, the walkable
ground, mid-ground structures, the distant city shell and a skybox, each with
its own fog density.

### the camera never leaves Lancer. hard rule.

no cutscene cameras. ever. no dolly-to-face, no over-the-shoulder cinematic,
no letterbox cutaways.

cutscenes are **diegetic in the play space**: characters walk into frame,
conversations happen with the player in control, props animate in view.

camera behaviour never changes. it is first person, on the eye, with the mouse
locked in the middle of the screen. it never detaches, never cuts and never
becomes a separate camera.

### two kinds of cutscene

| kind | player input | world | used for |
| --- | --- | --- | --- |
| **ambient / minor** | **unrestricted.** the player can walk away mid-scene. | runs in real time. | barks, overheard conversations, optional story, world texture |
| **major beat** | **locked.** Lancer freezes, input ignored. | **time stops**, the world freezes, the scene plays over it, then time resumes | Chapter transitions, the Concord's bulletins, reveals, endings |

the freeze is literal and readable. time scale drops to 0 for everything except
the scripted actors and VFX, the frame desaturates, the wind drops out and a
subtle scanline crawl marks "the Concord is speaking". control comes back on a
2-frame count.

Lancer never feels like a puppet while this is happening. the player is still
the protagonist when the game stops to talk.

---

## 6. Chapter structure: twenty-five chapters of twelve sections

every chapter is **12 numbered sections**. the numbering is a first-class
organising device: saves, leaderboards, speedrun splits, mods and community
routes all use it.

```
P1.01  P1.02  P1.03  ...  P1.12
...
P5.01  P5.02  ...        P5.12
1.01   1.02   ...        1.12
...
20.01 20.02  ...        20.12
```

the game is **Chapter → section → beat**. a section runs 30–180 seconds and a
chapter 12–20 minutes, so the present day is roughly **four and a half hours**
of first-run content, with the prequel in front of it. long enough to master,
short enough to finish in a week of evenings.

### the seven acts

twenty-five chapters group into seven acts. the acts carry the story and the
chapters carry the world. Act 0 is the prequel: five chapters played as Ilsa
Renn, twenty years before the first chapter of the present day.

| Act | chapters | where | what the Concord is |
| --- | --- | --- | --- |
| **0 — THE FRACTURE YEAR** | P1–P5 | twenty years ago, in daylight | arrival. the drop, the war, the canopy |
| **I — THE BLOCK** | 1–4 | one quarantine block, morning to dusk | bureaucracy. schedules, manifests, a warden |
| **II — THE UNDER-CITY** (infrastructure & the patched organism) | 5–8 | below the regulation boundary | machinery. Regulators, heat, exhaust |
| **III — THE SPINE** (Crossing the dead zones) | 9–12 | freight corridors between blocks | distance. freight, seams, walls, and the second half's threat |
| **IV — THE YARD & THE MONOLITH** (origin of the siege organism) | 13–16 | where the Fracture Year happened | a scar. growth, records, the first Runner |
| **V — THE CORE** (the canopy anchors) | 17–19 | inside the Concord itself | a person. Saye, and what she signed |
| **VI — OPEN WEATHER** (breaking the sky) | 20 | above the last regulation layer | the choice |

### the chapter roster

every chapter opens in frame, with the camera on the player, and then lets
loose. the full start and play notes for each one live in
`data/sections/index.json`.

| ch | title | Act | what happens | signature mechanics |
| --- | --- | --- | --- | --- |
| **P1** | **OPEN SKY** | 0 | a commuter rail over a sunlit city, fighter jets, civil-defence tickers, and artillery over the harbour | core verbs, rooftop access, stalled trains; Sergeant Miller's perimeter |
| **P2** | **REDLINE** | 0 | pinned under a highway overpass with armour rolling past; young Saye waves you through a sandbag breach | urban combat, cover, M-44 breaching charges, collapse puzzles |
| **P3** | **CONTAINMENT PROTOCOL** | 0 | the seed-cores land and the city starts growing walls in the street; Dr. Aris Thorne throws you the master override key | shifting geometry, escaping bulkheads, the first Rams |
| **P4** | **THE SKY CLOSES** | 0 | the canopy closes like an iris while Saye signs the override below | exterior climb on the Pneumatic Grapple Spool, sealing airlocks |
| **P5** | **ZERO CASUALTIES** | 0 | silence, a walled neighbourhood, and a PA saying the war is over | stealth, route-finding, the first Runner baseline |
| **1** | **THE LATTICE** | I | a ration tram through block 404, and Ilsa putting an off-manifest drive in your bag | traversal, patrol rhythms, Parcel Chutes; Wall-Kiss Chain (F3), Gate Timing (F5) |
| **2** | **CUSTOMS ROW** | I | Saye lectures you through ballistic glass while a scanner arm sweeps your bag | checkpoint infiltration, pressure plates, Hardline Terminals |
| **3** | **NIGHT SEAL** | I | dusk. floodlights go out sector by sector and the bulkheads come down | alley ambushes with the K-12, slipping under doors |
| **4** | **THE LOOP** | I | midnight in the lower tier, three neighbourhood reps around a shortwave set in Solberg's workshop | multi-route navigation, Overwatch evasion, escapes |
| **5** | **VENTWORKS** | II | a storm grate, fifty feet, and house-sized turbines pulling air down from the scrubbers | vertical platforming, pressure Valve puzzles; Wind Pocket (F2), Regulator Overdraw (F6) |
| **6** | **HOT PLENUM** | II | heat exchangers boiling under the grid, steam on timers | hazard timing, overpressure gates, Stiflers; Grav-Lift Double (F7), The Long Fall (F9) |
| **7** | **THE REGULATOR BELT** | II | six regulators in a row and a PA announcing a sweep | turbine sabotage, Jammers, riding exhaust; Cascade (F10) |
| **8** | **SPINE BASEMENT** | II | ankle-deep water under the Spire, where the pillars are warm and no longer concrete | organic terrain, tendrils, Dartbug nests; Frame Skip (F8) |
| **9** | **THE QUIET LINE** | III | a trestle over the dead zone, capsules gliding on high-tension cables | Filament zips, Overwatch nests; Seam Skip (F1), Zip Transfer (F4) |
| **10** | **CARGO SPINE** | III | cranes loading sealed containers and a relay crate too heavy to pocket | Cargo slings, physics escort, the first C-01 Scatter strike |
| **11** | **THE LONG FREIGHT** | III | the roof of an accelerating armoured train, into a canyon of interdiction nodes | moving-train combat, Warp Synths, AT-7 rockets; Sound Skip (F11) |
| **12** | **BLOCK SEAM** | III | a thousand-foot living sea-wall, and every siren on it going off at once | Bulkhead puzzles, SDO troopers, delivering the relay across the divide |
| **13** | **THE FRACTURE YARD** | IV | the rail-yard from the prequel, frozen in time, with the Monolith cube standing over it | ruin exploration, Rams at 100 m/s; the site of The First Runner's Path (F12) |
| **14** | **THE MONOLITH** | IV | inside the swallowed Longhorn facility, and an elderly Thorne tapping on the glass of an observation bunker | lab labyrinth, SDO troopers, Jammers, Warp Synths, the Arc-Lance |
| **15** | **THE PATCHED THING** | IV | twenty years of "repair" grown into chitin, and a purge protocol starting | organic mazes, escaping sterilisation |
| **16** | **THE FIRST RUNNER** | IV | a telemetry chamber at the apex, a cyan ghost, and a model that predicts you | using Ilsa's recorded route knowledge |
| **17** | **HOLLOW SPIRE** | V | a shaft miles high, with the lockdown floor closing upward behind you | vertical climb, lift turbines, SDO platforms |
| **18** | **THE INNER RING** | V | Saye alone at the console in a glass gallery above the clouds | infiltration, the argument, the airlock |
| **19** | **CANOPY LADDER** | V | the Spire's outside, tendons everywhere, hurricane-force updrafts | exposed assault, wind shear, C-01 gunships |
| **20** | **OPEN WEATHER** | VI | the crown of the Spire, under a mile-wide iris, with sunlight coming down | final guardians, three endings |

### section taxonomy

each chapter's 12 sections mix these roles (typical spread, 12 total): 3 or 4
traversal sections, the core speed and precision content; 2 or 3 combat
sections, short and positional or a firefight that has to be broken open with a
route; one story beat, ambient or major-freeze; one challenge, optional and
high-skill, a Fracture route or a precision line; and one or two connective
sections, short, low-stakes, used as rest beats and splits.

---

## 7. open-world feel, not an open world

hl2's trick is that you are never more than about 40 seconds away from a
landmark you saw earlier, and the world stays continuous and legible.
WindShear copies that feeling without the sprawl.

**how:** the Spire is visible from Chapter 1, standing over the fog under the
canopy, and the Concord Monolith is visible from the yard in Chapter 13. every
chapter has three or four permanent anchors you can see from other chapters.
there are no loading screens between sections; a section is a streaming cell
inside a live chapter. every chapter has at least one fast-return loop, so
mastery means learning a circuit rather than a corridor. look down and you see
the layer below, and above you the canopy closing off the sky; the Spire rises
through chapters 5, 9, 17 and 19. the quiet line, a high-speed transit spine
of capsules and ziplines, crosses chapters 9 to 12, and it is a shortcut system
and a speedrun line at once.

**how it is *not* open world:** every section is a hand-authored cell, and
nothing procedural sprawls. the world is about 4.5 hours of unique content, not
15. the freedom is in *how* you cross a section, not in *where* the world goes.
and the Concord's schedule means some routes are only open at certain times, so
the world changes without being open.

---

## 8. mechanics beyond movement

the brief said velocity is only part of it. full roster:

### movement (always available)

run, slide, jump, wall-jump, ledge grab, air control. and the **Filament**, a
tether to three anchor types: *zip anchors* (launch along a fixed line),
*ring anchors* (swing), *hold anchors* (hang and climb). aiming is precision
(0.25 s lock-on), using it is speed.

### wind (signature, but not universal)

**thermals** are updrafts; hold the direction to climb and the exit timing is
pure precision. **crosswinds** push laterally, readable from the particle
direction and from cloth. **Regulation fields** are Concord zones that cancel
wind; movement is normal in them, which is what makes them eerie and slow.
**wind regulators** are the Concord's machines: kill one to kill the wind in a
zone, or ride the exhaust (F6 Overdraw).

### combat

the game has guns, and they are not the point. they are the second verb, the
one that stops the movement verbs from carrying every section on their own.
the full table is in `docs/ARSENAL.md`; the roster of what you can shoot is in
`docs/ENEMIES.md`.

seven weapons, two characters. Ilsa and Lancer share the P-20 "Courier", the
V-9 "Vigil" and the M98 "Longhorn". the M-44 "Seam-Splitter" is prequel only.
the K-12 "Key", the AT-7 "Goliath" and the L-01 "Arc-Lance" are Lancer's.

position beats damage. a Concord Ram is nearly invincible to bullets and locks
onto the player. the answer is always a route. the Warp Synth has 200 HP and is
immune to bullets; it takes the AT-7 or the L-01. the K-12 shreds chitin inside
eight metres and is a loud stick outside it.

and the Filament is still a weapon. Grapples, slaps and shoves work on anything
that is not armoured.

### health and decaying overheal

| | Lancer Ivanov | Ilsa Renn |
| --- | --- | --- |
| base health | 100 HP | 100 HP |
| ceiling | 150 HP | 100 HP, all through the prequel |
| how the ceiling is reached | momentum chains, style moves, and shattering Concord Rams or Warp Synths | it is not |
| what happens after | the overheal decays steadily back down to 100 | nothing, because there is nothing to decay |

the overheal is the game's second risk curve. a Ram shattered at 100 m/s is
worth 25 HP of overheal that you will lose in about twenty seconds of not
running into anything, and the Fight-or-burn decision at the top of a wall is a
decision about timing rather than about damage.

### usable items

| item | when | what it does |
| --- | --- | --- |
| **Field Ration / Trauma Kit** | both halves | restores 25 HP, capped at the 100 HP base |
| **Adrenaline Stim-Pen** | main game | clears movement slow effects such as Concord Stifler coolant drag, and triggers 25 points of decaying overheal for 10 seconds |
| **EMP / Signal Scrambler Flare** | main game | blinds sensor pylons, scrambles Warp Synth lock-on charges for 3 seconds, and delays Quarantine Bulkhead timers |
| **Thermal-Foil Cloak** | both halves | masks body heat from automated scanners while crouched or moving below 8 m/s, and breaks the instant you sprint, slide or fire |
| **Pneumatic Grapple Spool** | prequel only | slow vertical climbs and rappels, before the Filament tether existed |

### map-built utilities

| utility | when | what it does |
| --- | --- | --- |
| **Pneumatic Parcel Chutes** | main game | Dead-drop tubes for smuggled drives and relays, built into alleys and stations |
| **Concord Med-Dispenser** | both halves | dispenses a field Ration worth 25 HP. unlocked in 20XX; cracked open with a cipher key or gunfire in the present day, and gunfire sets off a local patrol chime |
| **Pressure Valves** | main game | heavy wheel-valves on wind Regulators and Ventworks pipes that vent scalding steam onto patrols or open a high-velocity thermal |
| **Coolant & Fuel Barrels** | both halves | pressurised steel drums that detonate when shot or kicked into a hazard, damaging Warp Synths or collapsing walkways |
| **Hardline Terminals** | main game | exposed junction boxes that override local area denial for 15 seconds when keyed |

### other systems

| system | function | why it is not movement |
| --- | --- | --- |
| **Filament** | Precision aiming + traversal | pure geometry, no air |
| **time gates / regulation schedule** | sections open/close on a timer | rhythm, not air |
| **Bio-constructs** | patrols, chases, anchors and projectors | combat pressure |
| **Cargo / parcels** | optional carry objectives; weight slows you | risk/reward vs. speed |
| **Cargo slings** | throw parcels to hit distant switches | Precision puzzle |
| **Recall** | replay the last 12 seconds of your own run as a ghost | the visual core |
| **flow** | grapple-surf, wall-run, air-dash, zip | the movement vocabulary |
| **Overdrive cells** | temporary speed boosts, scarce | pace control |
| **Fractures** | exploitable bugs | reward mastery |
| **speed readout** | current and peak speed, in metres per second | a number you can check |

### the speed readout

speed is measured in **metres per second** everywhere: the tuning file, the
mechanics reference, the discovery report and the HUD. the HUD shows the current
horizontal speed and the peak since the last respawn, because a speedrunner
wants the second number and everybody else can ignore it. there are no pixels
per second anywhere in the project. a number that only means something inside
the engine is a number nobody can argue with.

the Concord's sensors and turrets read the same unit. fourteen metres a second
is a sprint. sixteen point four is a wall-jump chain, and a hundred, head-on,
is the only speed that opens a Concord Ram.

### Recall (the signature visual)

the world remembers your last 12 seconds and renders it as a translucent double.
you can race it. it is a learning aid, a ghost and a competitive device, all
one system. on death, Recall becomes the respawn. you re-enter the world as
your own ghost and get a few seconds of overlap before you diverge.

---

## 9. the camera in practice

the camera is **first person on the eye**: the mouse walks it around the body.
because movement is camera-relative, the look is also the steering wheel. turn
the view and forward turns with it.

the mouse is the camera, and it does the two triggers as well. the right stick
is the camera on a pad. nothing on the keyboard touches it, which is deliberate:
a keyboard camera and a mouse camera fight each other, and the player only ever
wanted one of them. `W` and `S` walk forward and back, `A` and `D` strafe. the
defaults are in `docs/CONTROLS.md`, and `tests/test_input_map.gd` fails the
build if the scheme ever drifts.

the lens is 110° across the picture and it stays there. a lens that opens with
the speed pulls the room apart every time the player slows down, so the speed
has to read through the movement and the camera, not through the frame. the
pitch stops at 80°, so the world never turns over. the mouse is locked in the
middle of the screen while a run is on, and a dot in the middle of the frame is
the crosshair.

---

## 10. enemies and hazards

the Concord does not fight Lancer. it denies the ground, one room at a time.
everything in the first table below is area denial. the level closes, the route
changes, and the run turns into a question of where you were going to be in two
seconds.

| threat | behaviour | counter | rule |
| --- | --- | --- | --- |
| **Concord gate** | opens on a schedule | timing, speed, or Fracture | schedules are learnable and displayed |
| **Quarantine Bulkhead** | a living blast door slams shut across the route | be through the gap when it closes | the door is the antagonist's offence, so the player runs *away* from the system |
| **purge and Sterilization Protocol** | a sector floods with hazards once an intruder is logged | leave the sector, or find the shaft it does not reach | announced before it starts; never a surprise |
| **Interdiction node** | Stationary turret or snare-tendril guarding a bridge or shaft | time the sweep, or go around | always a route it does not watch |
| **wind regulator** | large, anchored, emits a gust cone | hit the valve; or exploit exhaust for speed | it blocks the route; there is always a speed line through it |
| **pressure plate** | triggers gates, alarms, collapse | Parcel sling; or overshoot via Fracture | always two solutions |
| **gap / updraft** | environmental | timing | never a blind jump, always readable |
| **Grown seam** | the Concord's own scar tissue. soft, warm, bleeds when scraped | it deforms, so it slows you differently | acts like a hazard, reads like a wound |

### the bio-constructs

| enemy | role | damage | counter |
| --- | --- | --- | --- |
| **Concord Dartbug** | chaser / swarm | 10 a stab | P-20 or V-9. they come in packs, so it is an aim check and a momentum check at once |
| **Concord Ram** | chokepoint anchor / juggernaut | contact damage | nearly invincible to bullets, and it locks onto the player. avoid it, lure it into a pit, drop a weakened floor under it with an M-44, or shatter it head-on at 100 m/s |
| **Concord Stifler** | toxic / hazard | caustic pool, 5 HP/s | Grown out of a ruptured Grown Seam. it dies into a pool that kills slide friction, so the floor after it is worse than the fight. the Adrenaline Stim-Pen clears the drag |

### the present day's threat

| enemy | role | damage | counter |
| --- | --- | --- | --- |
| **Concord Trooper** | tactical infantry | squad fire, timed grenades | the baseline. expect them, flank them, do not let a grenade pin the route |
| **Napalm Mortar** | area denier | lingering fire | kill the crew before it fires and the canister can be thrown back as a fire-bomb |
| **Concord Overwatch** | sniper / roof watcher | 45 a hit | the cyan targeting laser is the warning. forty-five HP a hit means one mistake is most of a health bar |
| **Concord Diver** | chaser / rusher | 20 a strike | pneumatic-legged, vaults gaps, closes from above. the K-12 shreds them inside eight metres |
| **Concord Jammer** | disruptor | static field | its static-air sphere cancels thermals and jams Filament lock-ons. the sphere is the problem, so hit the rear pressure core |
| **Warp Synth** | sniper / armoured anchor | hyper-fast projectiles | 200 HP and immune to bullets. it takes the AT-7 or the L-01, or a route it is not watching |
| **Concord Special Defense Operations Trooper** | elite guard / strike coordinator | squad coordination | heavy elite troops who coordinate rather than hold. the squad is the target |
| **Concord C-01 "Scatter"** | air-to-ground area denier | cluster napalm | a gunship directed by an SDO Trooper. leave the floor: walls, wall-jumps, Filament. kill the SDO and it goes home |

**Concord military infantry, artillery and synths do not exist in the Fracture
Year prequel.** only the early bio-constructs do. the roster is data, in
`data/enemies.json`, and the canon test checks that the main-game threat never
turns up in a prequel chapter.

the escalation runs with the acts. Act I gives you one scheduled gate per
section and nothing else. by Act VI a section carries four, spread across three
different cycles, and the slowest one guards the good route. by then you are
reading two or three schedules at once, and the speedrun line is the one that
assumes you can.

**no instant-death.** hazards reset you to the last checkpoint with a fast
respawn (< 1.2 s) and no loading. death is cheap; flow is protected.

---

## 11. open source, community storylines

the brief: free and open source, so the community can build versions of the
game with different storylines. not an SDK.

### position

WindShear is a **complete, playable game** and it is open source. not a toolset
with an example project. the engine code, the levels, the art, the audio and
the official story are all in the repo, and anyone can change the story without
asking anyone.

### how alternative storylines work

the game separates **world** from **story**. the **world layer** (the city, the
Concord, physics, mechanics, the 25×12 section grid) is stable and shared. the
**story layer** (Lancer's arc, NPC dialogue, major beats, endings) is
**data-driven**: a `story/*.json` plus per-section beat scripts.

a community build, an "Edition", supplies an alternate `story/` directory. the
game loads it at boot and everything else stays put. an Edition can rewrite
dialogue, beat scripts and endings; reuse the world and mechanics wholesale; add
or remove sections within the 12-per-chapter grid; and ship as a folder, a git
repo or a zip.

distribution is an **Edition browser** inside the game. it scans
`user://editions/` and a configurable community index URL. no account, no DRM,
no closed launcher. the format is in `TECH_SPEC.md` §10.

### licensing

| asset class | license | rationale |
| --- | --- | --- |
| game code | **GPL-2.0-or-later** | copyleft on the code is what guarantees a community version cannot be a black box: anything built on it has to ship its source under the same terms. Godot is MIT, so the combination is compatible. |
| game content (levels, models, audio, art) | **CC-BY-SA 4.0** | anyone can reuse the assets in their own game, commercial included; anything derived from those assets has to be shared alike. |
| official story layer | **CC-BY-SA 4.0** | alternate storylines inherit share-alike, so the commons of story beats keeps growing instead of being hoarded. |
| community Editions | **must be open source** and gpl-cc-compatible to be published to the official index | the index validates the declared license. code in an Edition is GPL by inheritance; pure-data Editions are bound by the share-alike on the story assets they reuse. |
| trademarks ("WINDSHEAR", "the Concord") | not licensed; nominative use allowed | do not let forks become official |

the game is **free forever**. no monetisation, no ads, no telemetry. there is an
optional donation link and nothing else.

**practical notes on the copyleft.** shipping a build means shipping the source
with it. the public repo plus the release tag satisfies GPL §3, so no separate
source tarball is needed. there is no DRM, no activation and no always-online
check. there is no proprietary-linking exception either, which would be
lgpl-style. if closed-source commercial games are wanted one day, that is a
deliberate policy reversal rather than an oversight.

the point of the copyleft, in practice: "other people have to open-source their
version too" is enforceable for code under the GPL and for the assets and story
they reuse under CC-BY-SA. a version written from scratch against the *idea* of
WindShear, with no code and no assets, is legally their own.

### contribution surfaces

mechanic and level tutorials, in-game and in the repo. Fracture discoveries:
submit a name and a clip, the community votes, it goes in the Codex.
translation, since the string tables are already externalised. accessibility
options. optimisations for low-end hardware. and **Editions**, which are the
flagship community activity.

---

## 12. RAM and performance budget (hard target: under 4 GB)

Godot 4.7.2, **Compatibility renderer**, low-res internal buffer.

### targets

| metric | target |
| --- | --- |
| **peak RAM** | **≤ 2.5 GB** (hard fail above 3.0 GB; never exceed 4 GB) |
| VRAM | ≤ 512 MB |
| internal resolution | 480×270 (some areas 320×240 for retro sections) |
| frame time | 16.6 ms @ 1080p output, 60 fps |
| triangle budget | ≤ 35k visible, ≤ 180k loaded |
| draw calls | ≤ 220 |
| level streaming | 1 chapter resident + 1 prefetch |
| audio | 48 kHz vorbis, mono SFX, streamed music |

### memory rules

**Cell-based streaming.** each section is a cell with its own resources. cells
unload with a 2-cell hysteresis so nothing thrashes, and unloading is explicit
rather than left to the GC. **per-cell budgets:** ≤ 45 MB textures, ≤ 20 MB
meshes, ≤ 12 MB audio, enforced by CI. no runtime mesh generation beyond tiny
decals; all geometry is pre-baked. **texture atlases:** no more than 8 atlas
pages resident per cell. **Pooled VFX and particles**, with no per-frame
allocation in hot paths. **object pooling** for regulators, parcels, damage
numbers and pickups. and **fixed memory budgets at build time**: CI fails if a
cell exceeds budget.

reference hardware: 8 GB RAM, a GTX 950 or integrated Vega 8, 4-core CPU. it
has to run on 4 GB machines without swap.

### Low-poly art direction

vertex-coloured low-poly models, with no per-pixel textures where you can avoid
them. flat lighting, heavy fog, hard silhouettes. the picture itself is drawn
into a 480×270 buffer and blown up with nearest-neighbour filtering, so every
pixel is a big square block. the look is the low pixel density, not a console
emulation.

---

## 13. narrative delivery

**no cutscene camera, ever.**

**Lancer never speaks.** there are no Lancer lines in the dialogue file.
anything Lancer has to say is said by running, handing over a parcel, or
refusing to hand one over. other characters talk at Lancer across glass and
across checkpoints, and Lancer answers with movement.

**Ilsa is silent in the prequel.** the five Fracture Year chapters are played as
her, and she does not speak in them, the same way Lancer does not. she starts
talking again in the present day, and what she says is a route.

**ambient scenes** run in real time and the player is free to leave. most of
the story is ambient. **major beats** freeze Lancer, stop world time, play the
scene in-frame and resume control; there are 8 to 12 of them in the whole game.

the Concord "speaks" through the world itself: containment bulletins on street
displays, PA announcements, schedule boards. diegetic, no cutscenes.

**dialogue** is short, in-frame, subtitled and skippable. there is no voice
acting budget, so use stylised "tuner" chirps and text.

**endings:** three of them, differing by Fracture state and final choice.

---

## 14. roadmap

### Milestone 0 — "does it feel good?" (2 weeks)

greybox runner: run/slide/jump/wall-jump/filament. one 90-second test room, no
art. the gate is 5 external testers saying the movement is satisfying
unprompted.

### Milestone 1 — vertical slice (8 weeks)

the prequel's five chapters in greybox, so the story starts at the Fracture
Year rather than twenty years after it. Chapter 1 sections 1.01 to 1.12, greybox
to art. core mechanics, 3 Fractures, the Recall ghost, timer and splits. the
gate is a 5-minute run that feels like a toy people want to replay.

### Milestone 2 — systems & content (12 weeks)

all 25 chapters playable in greybox, all 12 Fractures implemented. the
arsenal: P-20, V-9 and M98 in the prequel and the present day; K-12 and AT-7
from Act I; the L-01 from Act III. Editions and the story system, the Fracture
Codex, accessibility options. the gate is an external team shipping an alternate
storyline.

### Milestone 3 — polish & ship (8 weeks)

art pass, audio, onboarding, menus, localization scaffolding. the gate is a
public release and a community fork count above zero.

### Milestone 4 — community era (ongoing)

Edition index, community maps, seasonal Fracture events (new Fractures added,
never removed).

---

## 15. open questions

1. **the Concord's endgame.** does Lancer destroy it, reform it or outrun it?
   the three endings cover the range of it, but the middle-act reveal still
   needs locking.
2. **the team.** Lancer runs for people now: Ilsa, Solberg, Talia and the
   Free-Band network. what is the network called in the fiction, and what
   happens to it when Saye starts asking questions?
3. **Solberg and the Arc-Lance.** he assembles the L-01 out of regulator
   parts, and the prototype itself is in the Monolith in Act IV. does he meet
   Lancer again between the yard and the Monolith, or does Lancer carry the
   prototype alone?
4. **Fracture disclosure.** ship with nothing documented, so it is a pure hunt,
   or seed one per chapter? I would seed 3 and let the other 9 be found.
5. **Edition scope.** how much of the 25×12 grid can an Edition rewrite before
   it stops being WindShear?
6. **wind in Chapter 1.** Introduce wind late, in Chapter 5, so it lands by
   contrast, or front-load it?
7. **the prequel's length.** five chapters is twenty-four hours of game time
   before the present day starts. is that the right size for a prologue, or
   should the prequel be a cut-down version of the same chapters?
8. **how much of Ilsa's silence survives.** she is silent in the prequel and
   talks in the present day. does she talk more than she does now, or is the
   mentor's job mostly written routes?

---

## appendix a: section numbering standard

sections are addressed as `chapter.section`, for example `2.07`. the prequel
uses `P1` to `P5`, so `P3.07` is a real section and so is `13.07`. splits,
saves, leaderboards, Edition scripts and community route files all use that ID.
content inside a section is addressable as `chapter.section.beat` for major
beats, for example `13.03.FRACTURE`.

## appendix b: Fracture registry policy

Fractures live in `data/fractures.json`. each one carries an id, a name, a
version, a trigger description, an effect, a category (speed, precision or
routing) and `speedrun_legal`, which is true in time runs and false in
Precision runs. a Fracture is **never removed** once it has shipped, only
added. removing one is a breaking change to the community's routes.

the registry's wording for Fracture 12 still says "Chapter 4's fracture site",
because that is the text it shipped with and shipped Fractures are immutable.
the site is Chapter 13, THE FRACTURE YARD, which is where Ilsa's route was
recorded in the first place.

the same rule is why Fracture 3 still says "stacks to ×5" while the base
wall-jump chain is three. the fifth wall-jump is the Fracture.

## appendix c: the canon files

| file | what it holds |
| --- | --- |
| `data/cast.json` | every character, their pronouns, their acts and who may speak |
| `data/arsenal.json` | weapons, usable items and map-built utilities |
| `data/enemies.json` | the Concord roster, with health, damage and drops |
| `data/player.json` | health, overheal and the speed thresholds the sensors read |
| `data/sections/index.json` | the 25×12 grid, with the opening and the play of every chapter |
| `data/schedule.json` | 600 gate windows |
| `data/fractures.json` | the twelve Fractures, versioned and immutable |
| `data/story/dialogue/en.json` | every spoken line, and the brackets that stand in for Lancer |
| `data/story/beats/` | the beat scripts, one file per section |
| `data/story/endings.json` | the three endings and their conditions |

`tests/test_canon.gd` reads those files and checks them against each other and
against this document. if the roster and the design doc disagree, the build
fails.
