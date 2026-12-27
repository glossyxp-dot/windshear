# windshear. dev directions

This document describes the stage-one build. The game content it names has been taken out — what remains is the menu, the HUD, the rooms and the test maps, a clean base. `START_HERE.md` tells you where the project stands today.

**One-line pitch.** *Twenty years ago, the Longhorn Biological Facility made a hypersmart organism that took over the world. Today, Lancer Ivanov is going to punch through the sky-canopy and set the wind free.*

## 0. pillars

1. **Velocity is only part of it.** The pacing splits into four lanes — movement, combat, puzzles and stealth — and a section usually asks for one of them while punishing you for solving it with the others. Speed is the sharpest tool in the box, not the whole box.
2. **The world is a machine, not a monster.** The antagonist is human-made: a war organism called **the Concord** that caged the world to prevent catastrophe. That argument is the main point of the game, and it never pretends otherwise.
3. **Lancer is the main character, and Lancer never speaks.** Everything Lancer says is a line they run. You are freeing the world from containment, not from an invasion.
4. **First person, with camera discipline.** The camera sits on the eye and never leaves Lancer. Cutscenes happen in the world itself, not in a separate film.
5. **Deep world, flat pixels.** Low-poly 3D at 480×270, staged like a diorama. Layered architecture, fog, layered light, big silhouettes.
6. **Fractures are real.** The Concord is old and patched, and some of the cracks ship on purpose. A hyper-competent player can go and find one, name it and use it.
7. **Free, open, forkable.** Code, assets and the level format are all open. An alternative storyline counts as content, not as a mod for an SDK.

All seven pillars matter, and they argue with each other in places. That tension is deliberate. Consider it from both sides: a game about speed that forgets combat is a toy, and a game about combat that forgets speed is a shooter. The design lives in the argument between them.

## 1. concord

Not aliens. Not nature. A machine, built by human high command and deployed twenty years ago to stop a war that was very nearly the end of everything.

The long version is in `docs/CONCORD.md`. Here is the design intent.

### The Fracture Year

A modern global war escalated toward total human extinction. High command dropped an autonomous biomechanical siege organism out of the Longhorn Biological Facility and called it **the Concord**. It took the cities in weeks. War casualties hit zero, and the price was the sky.

The Concord occupies every surface city directly now. It holds the upper atmosphere beneath a sun-choking canopy. Under that canopy, humanity survives in **Quarantine blocks** — sealed districts on the surface, rations delivered, streets patrolled, the central Spire looming over the fog.

### The Concord Monolith

The Concord swallowed the Longhorn Biological Facility. What remains over the ruins is the **Concord Monolith**: a massive, featureless biomechanical cube. Inside, the corridors are Longhorn's own — same tile floors, same lab signage — stretched to cathedral proportions. Vertical shafts climb higher than the building ever did. Dozens of extra pathways appear that no engineer ever drew. The Concord did not design the Monolith. It grew it, and it kept the signage. Signage was cheap.

Act IV takes place inside that cube, where the game's history is kept.

### What it enforces

Three things are forbidden: crossing sector walls, climbing toward the canopy, and carrying unapproved hardware or data between blocks. All three, because all three are how a second war would start.

It enforces them the only way it can — by denying ground. **Quarantine Bulkheads** slam shut across a street. **Purge and Sterilization Protocols** flood a sector with hazards. **Interdiction nodes** sit over the bridges and hold their arc.

### The blind spot

Every one of those defences was built against a slow infiltrator or a demolition team. None of it was designed for somebody who crosses at fourteen metres a second. The route gives them no other choice.

Wind is not illegal either. Nobody thought to make it illegal. It is the one thing in the city that moves faster than a door can close.

The Concord's sensors read speed in the same unit the rest of the game uses. Fourteen metres a second is a sprint, and it gets logged as sixteen point four when a wall-jump chain reaches it. Is that a route it has to answer? A hundred, head-on, is the only number that opens a Concord Ram.

### Why Lancer

Lancer Ivanov is a scientist in his twenties or thirties. He probed the Concord's intelligence and checked for sentience. Now he tries to free the world from his own mistake. Lancer never speaks; everything Lancer communicates is a line they run — a parcel they hand over, or a parcel they do not. No pronouns in dialogue. No gendered voice direction. No gendered framing anywhere, in any locale.

A siege organism is built to stop factions coordinating. A scientist reconnecting isolated populations looks exactly like a command network forming.

### The growth

Where concrete tore in the fighting, the Concord grew living scar tissue. **Grown Seams** run warm — they deform underfoot and bleed when scraped. Where industrial vents froze, it grew organic collars. It has no face and no ego. It talks through PA chimes, klaxons and schedule boards.

The seams are not alive in any way a person would recognise. They close gaps because closing gaps is what they were told to do. The Concord's own bulletins call new growth "within tolerance". From where it sits, that is true.

### The dilemma

Freeing the sky means the war can start again. The Concord is not evil, and it is not stupid. It did what it was told for twenty years. Nobody ever asked it whether the cage is worth the sky.

The game never answers that question. It asks who gets to decide, and it shows that both sides have killed people.

### Cast

The full roster, with pronouns and acts, lives in `data/cast.json`. The canon test checks that every speaker in the dialogue file is on that list, and that only Lancer is silent and pronounless.

- **Lancer Ivanov** (no pronouns). A scientist in his twenties or thirties. Lancer never speaks; everything Lancer communicates is a line they run — a parcel they hand over, or a parcel they do not. No pronouns in dialogue. No gendered voice direction. No gendered framing anywhere, in any locale.
- **Ilsa Renn** (she/her). The prequel protagonist, Lancer's mentor, and a surviving scientist. She survived the Concord's drop, and she develops Lancer's superhuman modifications, applied in chapter one. She is silent in the prequel, like Lancer. In the present day she talks, and what she says is usually a route.
- **THE CONCORD.** The siege organism itself. It speaks in containment logs and schedule bulletins, and it is never a face.
- **Dr Aris Thorne** (he/him). Lead biomechanical containment researcher at the Longhorn Biological Facility in the Fracture Year. He gives Ilsa the facility's master override key during the drop. Twenty years later, Lancer finds his audio logs — and a frail, surviving Thorne inside the expanded Concord Monolith.
- **Sergeant Miller** (he/him). An exhausted infantry squad leader holding the perimeter around Central Station and the Longhorn Facility. Ilsa runs encryption keys through active warzones while he holds it. Prelude only, chapters P1 to P3.
- **Henrik Solberg** (he/him). An underground block machinist in Quarantine Block 404 and a former Wind Regulator technician. He repairs salvaged rifles and assembles the L-01 Arc-Lance out of regulator parts.
- **Talia Korr** (she/her). A signal operator for the Free-Band network. She links shortwave transmitters across the block Seam, and she feeds Lancer tactical intel over a one-way earpiece while Lancer stays silent.
- **CIVIL DEFENSE.** The civil-defence broadcasts of the Fracture Year. A channel carrying Concord military traffic only — orders to infantry and hardware, never aimed at civilians.
- **Warden Saye** (she/her). Cut — too close to a familiar type. Nobody fills her slot.
- **FIRST RUNNER**. Cut — no couriers, no designation.

### Endings

**OPEN WEATHER.** Lancer shatters the canopy regulator core. The iris tears open, flooding the walled cities below with direct sunlight and wild storms. Humanity is free to reconnect, and free to fight again.

**UNDER REGULATION.** Lancer leaves the canopy core intact and walks back down into the overcast, walled-in city to run safe, scheduled laps forever.

## 2. movement

**Ground plane.** Gameplay happens on X/z, with Y for height. Movement is camera-relative: `W` walks away from the camera, `S` walks back, `A` and `D` strafe. Speed reads off the horizontal vector; precision reads off the jump arc.

### Verbs

| verb | input | feel |
| --- | --- | --- |
| move | `W` `A` `S` `D` | camera-relative walk; top speed ~14 m/s; quick, snappy accel; momentum *not* preserved on turnaround |
| slide | `Ctrl` while running | lowers profile, preserves speed, cancellable; friction ramp |
| jump / double jump | `Space` | variable height, 8-frame coyote time, 10-frame input buffer |
| wall contact | into a wall | slide along, preserves speed; **wall-jump chain**, three jumps long |
| ledge grab | `Q` at a ledge | 0.15 s snap, generous corner correction |
| air control | `W` `A` `S` `D` in air | strong but not total; air-strafe mini-accel (precision tech) |

**move** is the foundation. The player walks in whatever direction the camera faces, so `W` always means "forward from where I'm looking", not "forward in world space". This keeps the controls intuitive no matter which way the camera is pointed. The top speed is 14 metres per second, which is a sprint. Acceleration is quick and snappy — you reach top speed in a fraction of a second, which means the game feels responsive. But momentum is *not* preserved when you turn around. If you're running east at full speed and you spin to face west, you don't keep sliding east for a moment. You stop, and you start running west. This is deliberate. It keeps the movement predictable and stops the player from accidentally overshooting targets.

**slide** is triggered by holding `Ctrl` while running. It lowers the player's profile, which means they can fit through gaps that would be too small to walk through. It preserves speed, so sliding is never a penalty — it's a way to maintain momentum while changing posture. The slide is cancellable, meaning the player can jump out of it at any time, and it has a friction ramp, so the slide gradually slows down if held too long. The slide is the bridge between running and jumping, and it's the setup for most of the advanced techniques in the game.

**jump** is triggered by `Space`. The jump height is variable — tap `Space` for a short hop, hold it for a full jump. The game gives you 8 frames of coyote time, which means you can still jump for a brief moment after running off a ledge, even though you're technically already falling. The game also gives you a 10-frame input buffer, which means if you press `Space` slightly before you land, the jump will trigger the moment your feet touch the ground. These two systems exist to make the game feel fair. The player shouldn't lose a jump because of a single frame of bad timing. The double jump is available in the air, giving the player a second chance to correct a mistake or extend a jump.

**wall contact** happens automatically when the player runs into a wall. The player slides along the wall's surface, preserving their speed. This is the setup for the **wall-jump chain**, which is three jumps long in the base game. Each wall-jump adds speed, and chaining them together is one of the fastest ways to move through the game. The wall-jump is armed by a slide, so the player has to be sliding into the wall and then jump while the touch is still active. This is the core of the movement system's depth.

**ledge grab** is triggered by `Q` when the player is near a ledge. The grab snaps the player to the ledge in 0.15 seconds, and the game gives generous corner correction, meaning the player doesn't have to be pixel-perfect to grab a ledge. The ledge grab is a recovery tool. It's there so the player doesn't fall to their death because they were one pixel off from a jump. It's also a way to access areas that would otherwise be unreachable.

**air control** is the ability to steer while in the air. The player can use `W` `A` `S` `D` to adjust their trajectory mid-jump, but the control is strong but not total. The player can't completely override their momentum, but they can make meaningful adjustments. This is where the **air-strafe mini-accel** comes in — a precision technique that lets skilled players squeeze extra speed out of a jump by carefully timing their air input. The air control is what separates a good player from a great one. A beginner jumps and hopes for the best. A great player uses air control to thread through gaps that shouldn't be possible.

There are numerous reasons why the mouse is the camera, but the simplest one wins: the mouse does the camera and the two triggers, and it is the only device that does. Everything else is WASD, a normal walk-around cluster. The walk follows the camera, so turning the view turns the route. The full scheme lives in `docs/CONTROLS.md`.

### Techniques

Every boost comes from a specific, nameable input sequence. The speedrun scene calls these **moves**:

- **Slide-hop.** Jump at the end of a slide. The bread-and-butter combo.
- **wall-jump.** Hit a wall while sliding and jump while the touch is armed. +0.8 m/s per jump, and a chain of three in the base game. The `wall_kiss_chain` Fracture takes the chain to five.
- **Overdrive.** Carrying an Overcharge cell — 12 s of +18% speed with the timer visible.
- **Thread.** Passing through a gap with less than 0.8 m of clearance without touching it. Style points and a little speed on exit.
- **Fracture dash.** The deliberate bugs (§4).

**Slide-hop** is the most fundamental technique in the game. You slide, and then you jump at the end of the slide. The slide preserves your speed, and the jump converts that speed into height and distance. The combination is faster than running and jumping separately, because you're chaining two movements that each maintain momentum. The slide-hop is the bread-and-butter combo — it's what you use when you want to move fast but don't need anything fancy. It's reliable, it's repeatable, and it's the foundation for more advanced techniques.

**Wall-jump** is where the movement system gets deep. You slide into a wall, and while the touch is still armed, you jump. Each wall-jump adds 0.8 m/s to your speed, and you can chain them together — three in the base game, five with the `wall_kiss_chain` Fracture. The wall-jump is the fastest way to move through the game, but it's also the hardest to master. You have to time the jump perfectly, you have to hit the wall at the right angle, and you have to chain the jumps without losing momentum. A skilled player can run a wall-jump chain across an entire level. A beginner can't even get the first jump to work.

**Overdrive** is a temporary speed boost. You pick up an Overcharge cell, and for 12 seconds you get +18% speed. The timer is visible, so you always know how much time you have left. Overdrive is a risk/reward mechanic. Do you use it now, when you're in the middle of a tricky section? Or do you save it for the final sprint to the finish line? The timer is what makes it interesting — you're always making a calculation about whether the boost is worth using right now.

**Thread** is a precision technique. You pass through a gap with less than 0.8 m of clearance without touching the walls. If you do it, you get style points and a little speed bonus on exit. The thread is the ultimate test of control — you have to be pixel-perfect, and you have to maintain your speed while squeezing through a gap that's barely wider than you are. The thread is what separates the good players from the great ones. A good player can hit the gap. A great player can hit the gap repeatedly, at full speed, without ever touching the walls.

**Fracture dash** is the deliberate bugs in the game (§4). Fractures are stable, nameable glitches that the game ships on purpose. They're not accidents — they're features. A Fracture dash is using one of these glitches to move faster or reach areas that wouldn't normally be possible. The Fracture dash is the ultimate expression of the game's depth. It's what happens when a player finds a crack in the system and uses it to break the game open.

### Precision Layer

Precision is not a mini-game. It is the *same* run, done cleaner: the same route, fewer inputs, no wasted frames, tighter arcs, and no style. The game ranks both leaderboards — **time** (any route) and **precision** (no style, no Fractures, no assists).

## 3. scoring

Two independent rankings, so there is always a ladder:

| run type | rules | what it rewards |
| --- | --- | --- |
| **time** | any route, any assists, Fractures allowed | knowing the fastest line |
| **Precision** | no Fractures, no style moves, no assists, all routes legal | frame-tight execution |
| **style** | scored separately, 0–100k | flow: chains, threads, no wall bumps |

Style points come from slide chains, wall-jump chains, the thread bonus, the no-touch bonus, air time and a "flow" multiplier for chaining without touching the ground. Style is a *secondary* objective, so speedrunners never have to choose between fast and cool. Precision runs ban style entirely, which keeps the two ladders honest.

## 4. fractures

The Concord is old and patched, and it has **cracks**. Some of them ship on purpose. Finding one, naming it and exploiting it is a legitimate mastery path. The game treats it as a feature.

### The Nine Fractures

| # | name | trigger | effect |
| --- | --- | --- | --- |
| 1 | **Seam Skip** | Crossing the seam between two streaming cells during a load frame | zero speed loss, skips a checkpoint |
| 2 | **Wind Pocket** | leaving a downdraft at the exact frame | 1.6× launch impulse |
| 3 | **Wall-Kiss Chain** | contacting a wall within 2 frames of a slide start | +0.8 m/s, stacks to ×5 |
| 4 | **Gate Timing** | Passing a closing Concord gate on the frame it starts to open | gate never re-closes on you |
| 5 | **Regulator Overdraw** | sliding along a wind regulator's exhaust vent | free acceleration, ignores friction |
| 6 | **Frame Skip** | jump buffering across a 2-frame landing | skips the landing animation entirely |
| 7 | **The Long Fall** | falling past a floor's collision LOD switch | passes through one floor, lands below |
| 8 | **Cascade** | killing a regulator drone mid-spin | +0.4 s of air control, no friction |
| 9 | **Sound Skip** | triggering a sound cue on the exact frame of a section transition | cue doesn't play, doesn't interrupt |

Fracture 3 deserves a note. The base wall-jump chain is three and tops out at 16.4 m/s. The Fracture takes the chain to five and the ceiling to 18.0 m/s. The registry text above is the shipped wording, and it does not change. `addons/windshear/movement/lancer_controller.gd` has `enable_wall_kiss_chain_fracture()` for it.

### Where They Live

The nine are spread across the present-day chapters. No two sit in the same act. Treat this as a guide, not a promise — a player is meant to find most of them by breaking the game, not by reading a list.

| # | name | first reachable | master route |
| --- | --- | --- | --- |
| 1 | Seam Skip | 9 — THE QUIET LINE | 12 — BLOCK SEAM |
| 2 | Wind Pocket | 5 — VENTWORKS | 6 — HOT PLENUM |
| 3 | Wall-Kiss Chain | 1 — THE LATTICE | 4 — THE LOOP |
| 4 | Gate Timing | 1 — THE LATTICE | 18 — THE INNER RING |
| 5 | Regulator Overdraw | 5 — VENTWORKS | 7 — THE REGULATOR BELT |
| 6 | Frame Skip | 8 — SPINE BASEMENT | 10 — CARGO SPINE |
| 7 | The Long Fall | 6 — HOT PLENUM | 8 — SPINE BASEMENT |
| 8 | Cascade | 7 — THE REGULATOR BELT | 16 — THE MONOLITH CORE |
| 9 | Sound Skip | 11 — THE LONG FREIGHT | 19 — CANOPY LADDER |

### Rules

- **Intentional, not accidental.** Each one is deliberately implemented and documented internally. They stay stable across versions, versioned in `fractures.json`.
- **Never mandatory.** Every Fracture route is skippable by a slower line. The base game is complete without them; they are *optional mastery*.
- **Never crash the game.** A Fracture must not soft-lock, so each one is guarded.
- **Discoverable but not advertised.** The game ships with a **Fracture Codex** that starts empty. Players submit a name and a proof clip, the community votes, and accepted Fractures get documented in-game.
- **Speedrun-safe.** Fractures are legal in time runs and banned in Precision runs.
- **Version-stable.** "Fixing" a Fracture would be a nerf for the community. The policy is simple: never remove one, only add new ones.

## 5. 3d

### Staging

Gameplay is fully 3D on the ground plane, and the world is built at full depth around it. Rendering is low-poly models at an internal **480×270**, upscaled with nearest-neighbour and flat-ish lighting. A lot of fog. Silhouette depth comes from **layered architecture** — foreground occluders, the walkable ground, mid-ground structures, the distant city shell and a skybox. Each layer gets its own fog density.

### The Camera Never Leaves Lancer. Hard Rule.

No cutscene cameras ever. No dolly-to-face, no over-the-shoulder cinematic, no letterbox cutaways.

Cutscenes are **diegetic in the play space**. Characters walk into frame. Conversations happen with the player in control. Props animate in view.

Camera behaviour never changes: it is first person on the eye, with the mouse locked in the middle of the screen. It never detaches, never cuts and never becomes a separate camera.

### Two Kinds of Cutscene

| kind | player input | world | used for |
| --- | --- | --- | --- |
| **ambient / minor** | **unrestricted.** The player can walk away mid-scene. | Runs in real time. | Barks, overheard conversations, optional story, world texture |
| **major beat** | **locked.** Lancer freezes, input ignored. | **Time stops.** The world freezes, the scene plays over it, then time resumes. | Chapter transitions, the Concord's bulletins, reveals, endings |

The freeze is literal and readable. Time scale drops to 0 for everything except the scripted actors and VFX. The frame desaturates, the wind drops out, and a subtle scanline crawl marks "the Concord is speaking". Control comes back on a 2-frame count.

Lancer never feels like a puppet while this is happening. The player is still the protagonist when the game stops to talk.

## 6. chapter

Every chapter is **12 numbered sections**, and the numbering is a first-class organising device. Saves, leaderboards, speedrun splits, mods and community routes all use it.

```
P1.01  P1.02  P1.03  ...  P1.12
...
P5.01  P5.02  ...        P5.12
1.01   1.02   ...        1.12
...
20.01 20.02  ...        20.12
```

The game is **Chapter → section → beat**. A section runs 30–180 seconds and a chapter 12–20 minutes. The present day is roughly **four and a half hours** of first-run content. The prequel sits in front of it — long enough to master, short enough to finish in a week of evenings.

### The Seven Acts

Twenty-five chapters group into seven acts. The acts carry the story, and the chapters carry the world. Act 0 is the prequel — five chapters played as Ilsa Renn, twenty years before the first chapter of the present day.

| Act | chapters | where | what the Concord is |
| --- | --- | --- | --- |
| **0 — THE FRACTURE YEAR** | P1–P5 | twenty years ago, in daylight | arrival. the drop, the war, the canopy |
| **I — THE BLOCK** | 1–4 | one quarantine block, morning to dusk | bureaucracy. schedules, manifests, a warden |
| **II — THE UNDER-CITY** (infrastructure & the patched organism) | 5–8 | below the regulation boundary | machinery. Regulators, heat, exhaust |
| **III — THE SPINE** (Crossing the dead zones) | 9–12 | freight corridors between blocks | distance. freight, seams, walls, and the second half's threat |
| **IV — THE YARD & THE MONOLITH** (origin of the siege organism) | 13–16 | where the Fracture Year happened | a scar. growth, records |
| **V — THE CORE** (the canopy anchors) | 17–19 | inside the Concord itself | a person. what Lancer built, and what he must undo |
| **VI — OPEN WEATHER** (breaking the sky) | 20 | above the last regulation layer | the choice |

### The Roster

Every chapter opens in frame, with the camera on the player, and then lets loose. The full start and play notes for each one live in `data/sections/index.json`.

| ch | title | Act | what happens | signature mechanics |
| --- | --- | --- | --- | --- |
| **P1** | **OPEN SKY** | 0 | a commuter rail over a sunlit city, fighter jets, civil-defence tickers, and artillery over the harbour | core verbs, rooftop access, stalled trains; Sergeant Miller's perimeter |
| **P2** | **REDLINE** | 0 | pinned under a highway overpass with armour rolling past; urban combat, cover, M-44 breaching charges, collapse puzzles | urban combat, cover, collapse puzzles |
| **P3** | **CONTAINMENT PROTOCOL** | 0 | the seed-cores land and the city starts growing walls in the street; Dr. Aris Thorne throws you the master override key | shifting geometry, escaping bulkheads, the first Rams |
| **P4** | **THE SKY CLOSES** | 0 | the canopy closes like an iris | exterior climb, sealing airlocks |
| **P5** | **ZERO CASUALTIES** | 0 | silence, a walled neighbourhood, and a PA saying the war is over | stealth, route-finding |
| **1** | **THE LATTICE** | I | a ration tram through block 404, and Ilsa putting an off-manifest drive in your bag | traversal, patrol rhythms, mission supply container; Wall-Kiss Chain (F3), Gate Timing (F5) |
| **2** | **CUSTOMS ROW** | I | checkpoint infiltration with a scanner arm sweeping your bag | pressure plates, area locker |
| **3** | **NIGHT SEAL** | I | dusk. floodlights go out sector by sector and the bulkheads come down | alley ambushes with the K-12, slipping under doors |
| **4** | **THE LOOP** | I | midnight in the lower tier, three neighbourhood reps around a shortwave set in Solberg's workshop | multi-route navigation, Overwatch evasion, escapes |
| **5** | **VENTWORKS** | II | a storm grate, fifty feet, and house-sized turbines pulling air down from the scrubbers | vertical platforming, pressure Valve puzzles; Wind Pocket (F2), Regulator Overdraw (F6) |
| **6** | **HOT PLENUM** | II | heat exchangers boiling under the grid, steam on timers | hazard timing, overpressure gates, Stiflers; The Long Fall (F9) |
| **7** | **THE REGULATOR BELT** | II | six regulators in a row and a PA announcing a sweep | turbine sabotage, Jammers, riding exhaust; Cascade (F10) |
| **8** | **SPINE BASEMENT** | II | ankle-deep water under the Spire, where the pillars are warm and no longer concrete | organic terrain, tendrils, Dartbug nests; Frame Skip (F8) |
| **9** | **THE QUIET LINE** | III | a trestle over the dead zone, capsules gliding on high-tension cables | Overwatch nests; Seam Skip (F1) |
| **10** | **CARGO SPINE** | III | cranes loading sealed containers and a relay crate too heavy to pocket | Cargo slings, physics escort, the first C-01 Scatter strike |
| **11** | **THE LONG FREIGHT** | III | the roof of an accelerating armoured train, into a canyon of interdiction nodes | moving-train combat, Warp Synths, RPG rockets; Sound Skip (F11) |
| **12** | **BLOCK SEAM** | III | a thousand-foot living sea-wall, and every siren on it going off at once | Bulkhead puzzles, SDO troopers, delivering the relay across the divide |
| **13** | **THE FRACTURE YARD** | IV | the rail-yard from the prequel, frozen in time, with the Monolith cube standing over it | ruin exploration, Rams at 100 m/s |
| **14** | **THE MONOLITH** | IV | inside the swallowed Longhorn facility, and an elderly Thorne tapping on the glass of an observation bunker | lab labyrinth, SDO troopers, Jammers, Warp Synths, the Arc-Lance |
| **15** | **THE PATCHED THING** | IV | twenty years of "repair" grown into chitin, and a purge protocol starting | organic mazes, escaping sterilisation |
| **16** | **THE MONOLITH CORE** | IV | a telemetry chamber at the apex, a cyan ghost, and a model that predicts you | facing the Concord's own predictions |
| **17** | **HOLLOW SPIRE** | V | a shaft miles high, with the lockdown floor closing upward behind you | vertical climb, lift turbines, SDO platforms |
| **18** | **THE INNER RING** | V | infiltration through a glass gallery above the clouds | the argument, the airlock |
| **19** | **CANOPY LADDER** | V | the Spires outside, tendons everywhere, hurricane-force updrafts | exposed assault, wind shear, C-01 gunships |
| **20** | **OPEN WEATHER** | VI | the crown of the Spire, under a mile-wide iris, with sunlight coming down | final guardians, two endings |

### Section Roles

Each chapter's 12 sections mix these roles (typical spread, 12 total). There are 3 or 4 traversal sections — the core speed and precision content. Combat takes 2 or 3, short and positional, or a firefight that has to be broken open with a route. There is one story beat, ambient or major-freeze. One challenge is optional and high-skill: a Fracture route or a precision line. Then come one or two connective sections — short, low-stakes, used as rest beats and splits.

## 7. open

Landmarks are what make a world feel real. You are never more than about 40 seconds away from a landmark you saw earlier. The world stays continuous and legible, and WindShear copies that feeling without the sprawl.

**How.** The Spire is visible from Chapter 1, standing over the fog under the canopy. The Concord Monolith is visible from the yard in Chapter 13. Every chapter has three or four permanent anchors you can see from other chapters. There are no loading screens between sections — a section is a streaming cell inside a live chapter. Every chapter has at least one fast-return loop, because mastery means learning a circuit rather than a corridor. Look down and you see the layer below; above you, the canopy is closing off the sky. The Spire rises through chapters 5, 9, 17 and 19. The Quiet Line — a high-speed transit spine of capsules and ziplines — crosses chapters 9 to 12. It is a shortcut system and a speedrun line at once.

**How it is *not* open world.** Every section is a hand-authored cell, and nothing procedural sprawls. The world is about 4.5 hours of unique content, not 15. The freedom is in *how* you cross a section, not in *where* the world goes. The Concord's schedule means some routes are only open at certain times. The world changes without being open.

## 8. mechanics

The brief said velocity is only part of it. Here is the full roster.

### Movement (always available)

Run, slide, jump, wall-jump, ledge grab, air control and speed.

### Wind

**Thermals** are updrafts. Hold the direction to climb, and the exit timing is pure precision. **Crosswinds** push laterally and read from the particle direction. **Regulation fields** are Concord zones that cancel wind. Movement is normal in them, which is what makes them eerie and slow. **Wind regulators** are the Concord's machines: kill one to kill the wind in a zone, or ride the exhaust (F6 Overdraw).

### Combat

The game has guns, and they are not the point. They are the second verb — what stops the movement verbs from carrying every section on their own. The full table is in `docs/ARSENAL.md`, and the roster of what you can shoot is in `docs/ENEMIES.md`.

Seven weapons. Ilsa and Lancer share the 9mm pistol, the V-9 "Vigil" and the M98 "Longhorn". The M-44 "Seam-Splitter" is prequel only. The K-12 "Key", the RPG and the L-01 "Arc-Lance" are Lancer's.

Position beats damage. A Concord Ram is nearly invincible to bullets and locks onto the player, so the answer is always a route. The Warp Synth has 200 HP and is immune to bullets; it takes the RPG or the L-01. The K-12 shreds chitin inside eight metres and is a loud stick outside it.

Grapples, slaps and shoves work on anything that is not armoured.

### Health and Decaying Overheal

| | Lancer Ivanov | Ilsa Renn |
| --- | --- | --- |
| base health | 100 HP | 100 HP |
| ceiling | 150 HP | 100 HP, all through the prequel |
| how the ceiling is reached | momentum chains, style moves, and shattering Concord Rams or Warp Synths | it is not |
| what happens after | the overheal decays steadily back down to 100 | nothing, because there is nothing to decay |

The overheal is the game's second risk curve. A Ram shattered at 100 m/s is worth 25 HP of overheal, and you lose it in about twenty seconds of not running into anything. The fight-or-burn decision at the top of a wall is a decision about timing, not damage.

### Usable Items

| item | when | what it does |
| --- | --- | --- |
| **medkit** | both halves | restores 25 HP, capped at the 100 HP base |
| **adrenaline pen** | main game | clears movement slow effects such as Concord Stifler coolant drag, and triggers 25 points of decaying overheal for 10 seconds |
| **EMP / Signal Scrambler Flare** | main game | blinds sensor pylons, scrambles Warp Synth lock-on charges for 3 seconds, and delays Quarantine Bulkhead timers |
| **Thermal-Foil Cloak** | both halves | masks body heat from automated scanners while crouched or moving below 8 m/s, and breaks the instant you sprint, slide or fire |

### Map-Built Utilities

| utility | when | what it does |
| --- | --- | --- |
| **mission supply container** | main game | dead-drop tubes for drives and relays, built into alleys and stations |
| **concord standard medical device** | both halves | dispenses a medkit worth 25 HP. Unlocked in 20XX. Cracked open with a cipher key or gunfire in the present day, and gunfire sets off a local patrol chime |
| **Pressure Valves** | main game | heavy wheel-valves on wind Regulators and Ventworks pipes that vent scalding steam onto patrols or open a high-velocity thermal |
| **Coolant & Fuel Barrels** | both halves | pressurised steel drums that detonate when shot or kicked into a hazard, damaging Warp Synths or collapsing walkways |
| **area locker** | main game | exposed junction boxes that override local area denial for 15 seconds when keyed |

### Other Systems

| system | function | why it is not movement |
| --- | --- | --- |
| **time gates / regulation schedule** | sections open/close on a timer | rhythm, not air |
| **Bio-constructs** | patrols, chases, anchors and projectors | combat pressure |
| **Cargo / parcels** | optional carry objectives; weight slows you | risk/reward vs. speed |
| **Cargo slings** | throw parcels to hit distant switches | Precision puzzle |
| **Recall** | replay the last 12 seconds of your own run as a ghost | the visual core |
| **flow** | wall-run, air-dash | the movement vocabulary |
| **Overdrive cells** | temporary speed boosts, scarce | pace control |
| **Fractures** | exploitable bugs | reward mastery |
| **speed readout** | current and peak speed, in metres per second | a number you can check |

### The Speed Readout

Speed is measured in **metres per second** everywhere — the tuning file, the mechanics reference, the discovery report and the HUD. The HUD shows the current horizontal speed and the peak since the last respawn. A speedrunner wants the second number; everybody else can ignore it. There are no pixels per second anywhere in the project, because a number that only means something inside the engine is a number nobody can argue with.

The Concord's sensors and turrets read the same unit. Fourteen metres a second is a sprint. Sixteen point four is a wall-jump chain. A hundred, head-on, is the only speed that opens a Concord Ram.

### Recall

The world remembers your last 12 seconds and renders it as a translucent double. You can race it. It is a learning aid, a ghost and a competitive device, all one system. On death, Recall becomes the respawn: you re-enter the world as your own ghost, with a few seconds of overlap before you diverge.

## 9. camera

The camera is **first person on the eye**. The mouse walks it around the body. Movement is camera-relative, so the look is also the steering wheel — turn the view and forward turns with it.

There are numerous reasons why the mouse is the camera, and the first one is that the mouse does the two triggers as well. The right stick is the camera on a pad, and nothing on the keyboard touches it. That is deliberate: a keyboard camera and a mouse camera fight each other, and the player only ever wanted one of them. `W` and `S` walk forward and back. `A` and `D` strafe. The defaults are in `docs/CONTROLS.md`, and `tests/test_input_map.gd` fails the build if the scheme ever drifts.

The lens is 110° across the picture, and it stays there. A lens that opens with the speed pulls the room apart every time the player slows down. The speed has to read through the movement and the camera, not through the frame. The pitch stops at 80°, so the world never turns over. The mouse is locked in the middle of the screen while a run is on, and a dot in the middle of the frame is the crosshair.

## 10. enemies

The Concord does not fight Lancer. It denies the ground, one room at a time. Everything in the first table below is area denial: the level closes the route, changes the run, and turns the question into where you were going to be in two seconds.

| threat | behaviour | counter | rule |
| --- | --- | --- | --- |
| **Concord gate** | opens on a schedule | timing, speed, or Fracture | schedules are learnable and displayed |
| **Quarantine Bulkhead** | a living blast door slams shut across the route | be through the gap when it closes | the door is the antagonist's offence, so the player runs *away* from the system |
| **purge and Sterilization Protocol** | a sector floods with hazards once an intruder is logged | leave the sector, or find the shaft it does not reach | announced before it starts; never a surprise |
| **Interdiction node** | Stationary turret or snare-tendril guarding a bridge or shaft | time the sweep, or go around | always a route it does not watch |
| **wind regulator** | large, anchored, emits a gust cone | hit the valve; or exploit exhaust for speed | it blocks the route; there is always a speed line through it |
| **pressure plate** | triggers gates, alarms, collapse | Parcel sling; or overshoot via Fracture | always two solutions |
| **gap / updraft** | environmental | timing | never a blind jump, always readable |
| **Grown seam** | the Concord's own scar tissue. Soft, warm, bleeds when scraped | it deforms, so it slows you differently | acts like a hazard, reads like a wound |

### The Bio-Constructs

| enemy | role | damage | counter |
| --- | --- | --- | --- |
| **Concord Dartbug** | chaser / swarm | 10 a stab | 9mm pistol or V-9. They come in packs, so it is an aim check and a momentum check at once |
| **Concord Ram** | chokepoint anchor / juggernaut | contact damage | nearly invincible to bullets, and it locks onto the player. Avoid it, lure it into a pit, drop a weakened floor under it with an M-44, or shatter it head-on at 100 m/s |
| **Concord Stifler** | toxic / hazard | caustic pool, 5 HP/s | Grown out of a ruptured Grown Seam. It dies into a pool that kills slide friction, so the floor after it is worse than the fight. The adrenaline pen clears the drag |

### The Present Day's Threat

| enemy | role | damage | counter |
| --- | --- | --- | --- |
| **Concord Trooper** | tactical infantry | squad fire, timed grenades | the baseline. Expect them, flank them, do not let a grenade pin the route |
| **Napalm Mortar** | area denier | lingering fire | kill the crew before it fires and the canister can be thrown back as a fire-bomb |
| **Concord Overwatch** | sniper / roof watcher | 45 a hit | The cyan targeting laser is the warning. Forty-five HP a hit means one mistake is most of a health bar |
| **Concord Diver** | chaser / rusher | 20 a strike | Pneumatic-legged, vaults gaps, closes from above. The K-12 shreds them inside eight metres |
| **Concord Jammer** | disruptor | static field | Its static-air sphere cancels thermals. The sphere is the problem, so hit the rear pressure core |
| **Warp Synth** | sniper / armoured anchor | hyper-fast projectiles | 200 HP and immune to bullets. It takes the RPG or the L-01, or a route it is not watching |
| **Concord Special Defense Operations Trooper** | elite guard / strike coordinator | squad coordination | heavy elite troops who coordinate rather than hold. The squad is the target |
| **Concord C-01 "Scatter"** | air-to-ground area denier | cluster napalm | A gunship directed by an SDO Trooper. Leave the floor: walls, wall-jumps. Kill the SDO and it goes home |

Concord military infantry, artillery and synths do not exist in the Fracture Year prequel. Only the early bio-constructs do. The roster is data, in `data/enemies.json`, and the canon test checks that the main-game threat never turns up in a prequel chapter.

The escalation runs with the acts. Act I gives you one scheduled gate per section and nothing else. By Act VI a section carries four, spread across three different cycles, and the slowest one guards the good route. By then you are reading two or three schedules at once. The speedrun line is the one that assumes you can.

**No instant-death.** Hazards reset you to the last checkpoint with a fast respawn (< 1.2 s) and no loading. Death is cheap; flow is protected.

## 11. open

The brief: free and open source, with the community free to build versions of the game with different storylines — not an SDK.

### Position

WindShear is a **complete, playable game**, and it is open source. Not a toolset with an example project. The engine code is in the repo. So are the levels, the art, the audio and the official story. Anyone can change the story without asking anyone.

### Alternate Storylines

The game separates **world** from **story**. The **world layer** (the city, the Concord, physics, mechanics, the 25×12 section grid) is stable and shared. The **story layer** (Lancer's arc, NPC dialogue, major beats, endings) is **data-driven** — a `story/*.json` plus per-section beat scripts.

A community build, an "Edition", supplies an alternate `story/` directory. The game loads it at boot and everything else stays put. An Edition can rewrite dialogue, beat scripts and endings, reuse the world and mechanics wholesale, add or remove sections within the 12-per-chapter grid, and ship as a folder, a git repo or a zip.

Distribution is an **Edition browser** inside the game. It scans `user://editions/` and a configurable community index URL. No account, no DRM, no closed launcher. The format is in `TECH_SPEC.md` §10.

### Licensing

| asset class | license | rationale |
| --- | --- | --- |
| game code | **GPL-2.0-or-later** | copyleft on the code is what guarantees a community version cannot be a black box: anything built on it has to ship its source under the same terms. Godot is MIT, so the combination is compatible. |
| game content (levels, models, audio, art) | **CC-BY-SA 4.0** | anyone can reuse the assets in their own game, commercial included; anything derived from those assets has to be shared alike. |
| official story layer | **CC-BY-SA 4.0** | alternate storylines inherit share-alike, so the commons of story beats keeps growing instead of being hoarded. |
| community Editions | **must be open source** and gpl-cc-compatible to be published to the official index | the index validates the declared license. Code in an Edition is GPL by inheritance; pure-data Editions are bound by the share-alike on the story assets they reuse. |
| trademarks ("WINDSHEAR", "the Concord") | not licensed; nominative use allowed | do not let forks become official |

The game is **free forever**: no monetisation, no ads, no telemetry. There is an optional donation link and nothing else.

**Practical notes on the copyleft.** Shipping a build means shipping the source with it. The public repo plus the release tag satisfies GPL §3, so no separate source tarball is needed. There is no DRM, no activation and no always-online check, and there is no proprietary-linking exception either — that would be LGPL-style. If closed-source commercial games are wanted one day, that is a deliberate policy reversal, not an oversight.

The point of the copyleft, in practice, is that "other people have to open-source their version too." It is enforceable for code under the GPL, and for the assets and story they reuse under CC-BY-SA. A version written from scratch against the *idea* of WindShear is legally their own: it has no code and no assets.

### Contributions

Mechanic and level tutorials, in-game and in the repo. Fracture discoveries — submit a name and a clip, the community votes, it goes in the Codex. Translation, since the string tables are already externalised. Accessibility options. Optimisations for low-end hardware. And **Editions**, which are the flagship community activity.

## 12. ram

Godot 4.7.2, **Compatibility renderer**, low-res internal buffer. The game has to fit in 4 GB.

### Targets

| metric | target |
| --- | --- |
| **peak RAM** | **≤ 2.5 GB** (hard fail above 3.0 GB; never exceed 4 GB) |
| VRAM | ≤ 512 MB |
| internal resolution | 480×270 (some areas 320×240 for specific sections) |
| frame time | 16.6 ms @ 1080p output, 60 fps |
| triangle budget | ≤ 35k visible, ≤ 180k loaded |
| draw calls | ≤ 220 |
| level streaming | 1 chapter resident + 1 prefetch |
| audio | 48 kHz vorbis, mono SFX, streamed music |

### Memory Rules

**Cell-based streaming.** Each section is a cell with its own resources. Cells unload with a 2-cell hysteresis so nothing thrashes, and unloading is explicit rather than left to the GC. **Per-cell budgets:** ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio, enforced by CI. No runtime mesh generation beyond tiny decals; all geometry is pre-baked. **Texture atlases:** no more than 8 atlas pages resident per cell. **Pooled VFX and particles**, with no per-frame allocation in hot paths. **Object pooling** for regulators, parcels, damage numbers and pickups. **Fixed memory budgets at build time:** CI fails if a cell exceeds budget.

Reference hardware: 8 GB RAM, a GTX 950 or integrated Vega 8, 4-core CPU. It has to run on 4 GB machines without swap.

### Low-Poly

Vertex-coloured low-poly models, with no per-pixel textures where you can avoid them. Flat lighting, heavy fog, hard silhouettes. The picture itself is drawn into a 480×270 buffer and blown up with nearest-neighbour filtering, so every pixel is a big square block. The look is the low pixel density, not a console emulation.

## 13. story

**No cutscene camera, ever.**

**Lancer never speaks.** There are no Lancer lines in the dialogue file. Anything Lancer has to say is said by running it — by handing over a parcel or by refusing to hand one over. Other characters talk at Lancer across glass and across checkpoints. Lancer answers with movement.

**Ilsa is silent in the prequel.** The five Fracture Year chapters are played as her. She does not speak in them, the same way Lancer does not. She starts talking again in the present day, and what she says is a route.

**Ambient scenes** run in real time and the player is free to leave. Most of the story is ambient. **Major beats** freeze Lancer, stop world time, play the scene in-frame and resume control. There are 8 to 12 of them in the whole game.

The Concord "speaks" through the world itself: containment bulletins on street displays, PA announcements, schedule boards. Diegetic, and no cutscenes.

**Dialogue** is short, in-frame, subtitled and skippable. There is no voice acting budget, so the game uses stylised "tuner" chirps and text.

**Endings:** three of them, differing by Fracture state and final choice.

## 14. roadmap

### Milestone 0 — "Does it feel good?" (2 weeks)

Greybox runner: run/slide/jump/wall-jump/filament. One 90-second test room, no art. The gate is 5 external testers saying the movement is satisfying, unprompted.

### Milestone 1 — Vertical Slice (8 weeks)

The prequel's five chapters in greybox. The story starts at the Fracture Year, rather than twenty years after it. Chapter 1, sections 1.01 to 1.12, greybox to art. Core mechanics, 3 Fractures, the Recall ghost, timer and splits. The gate is a 5-minute run that feels like a toy people want to replay.

### Milestone 2 — Systems & Content (12 weeks)

All 25 chapters playable in greybox. All nine Fractures implemented. The arsenal: 9mm pistol, V-9 and M98 in the prequel and the present day. K-12 and RPG. From Act I, the L-01 from Act III. Editions and the story system. The Fracture Codex. Accessibility options. The gate is an external team shipping an alternate storyline.

### Milestone 3 — Polish & Ship (8 weeks)

Art pass, audio, onboarding, menus, localization scaffolding. The gate is a public release and a community fork count above zero.

### Milestone 4 — Community Era (ongoing)

Edition index, community maps, seasonal Fracture events (new Fractures added, never removed).

## 15. questions

1. **The Concord's endgame.** Does Lancer destroy it, reform it or outrun it? The three endings cover the range of it, but the middle-act reveal still needs locking.
2. **The team.** Lancer runs for people now: Ilsa, Solberg, Talia and the Free-Band network. What is the network called in the fiction? What happens to it when the Concord starts asking questions?
3. **Solberg and the Arc-Lance.** He assembles the L-01 out of regulator parts. The prototype itself is in the Monolith in Act IV. Does he meet Lancer again between the yard and the Monolith, or does Lancer carry the prototype alone?
4. **Fracture disclosure.** Ship with nothing documented, so it is a pure hunt, or seed one per chapter? I would seed 3 and let the other 6 be found.
5. **Edition scope.** How much of the 25×12 grid can an Edition rewrite before it stops being WindShear?
6. **Wind in Chapter 1.** Introduce wind late, in Chapter 5, so it lands by contrast, or front-load it?
7. **The prequel's length.** Five chapters is twenty-four hours of game time before the present day starts. Is that the right size for a prologue, or should the prequel be a cut-down version of the same chapters?
8. **How much of Ilsa's silence survives.** She is silent in the prequel. Talks in the present day. Does she talk more than she does now, or is the mentor's job mostly written routes?

## appendix a

Sections are addressed as `chapter.section`, for example `2.07`. The prequel uses `P1` to `P5`, so `P3.07` is a real section and so is `13.07`. Splits, saves, leaderboards, Edition scripts and community route files all use that ID. Content inside a section is addressable as `chapter.section.beat` for major beats, for example `13.03.FRACTURE`.

## appendix b

Fractures live in `data/fractures.json`. Each one carries an id, a name, a version and a trigger description, along with an effect, a category (speed, precision or routing) and `speedrun_legal` — true in time runs and false in Precision runs. A Fracture is **never removed** once it has shipped, only added, because removing one is a breaking change to the community's routes.

The same rule is why Fracture 3 still says "stacks to ×5". The base wall-jump chain is three, while that one is five. The fifth wall-jump is the Fracture.

## appendix c

| file | what it holds |
| --- | --- |
| `data/cast.json` | every character, their pronouns, their acts and who may speak |
| `data/arsenal.json` | weapons, usable items and map-built utilities |
| `data/enemies.json` | the Concord roster, with health, damage and drops |
| `data/player.json` | health, overheal and the speed thresholds the sensors read |
| `data/sections/index.json` | the 25×12 grid, with the opening and the play of every chapter |
| `data/schedule.json` | 600 gate windows |
| `data/fractures.json` | the nine Fractures, versioned and immutable |
| `data/story/dialogue/en.json` | every spoken line, and the brackets that stand in for Lancer |
| `data/story/beats/` | the beat scripts, one file per section |
| `data/story/endings.json` | the three endings and their conditions |

`tests/test_canon.gd` reads those files and checks them against each other and against this document. If the roster and the design doc disagree, the build fails.
