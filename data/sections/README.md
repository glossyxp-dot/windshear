<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors.
SPDX-License-Identifier: CC-BY-SA-4.0.
-->

# Section Scenes

It is evident that the campaign is a grid of 25 chapters with 12 sections each — 300 sections in all. Chapters `P1` through `P5` are the Fracture Year prequel. Each section is one streaming cell and one `PackedScene`.

## Naming

A section id is `chapter.section`, with the section number zero-padded. So `13.03` is valid and `13.3` is not. The scene path follows from the id:

```
res://data/sections/c<chapter>/s<chapter>_<section>.tscn
```

That gives you:

```
res://data/sections/c1/s1_01.tscn
res://data/sections/c13/s13_03.tscn
res://data/sections/c20/s20_12.tscn
```

`index.json` is the machine-readable index of the whole grid. It holds the id, display name, scene path, difficulty and par time — that is for all 300 sections, plus the opening and the play of every chapter. The prequel chapters are keyed `P1` to `P5`, so their scenes start with `res://data/sections/cP1/sP1_01.tscn`. Present-day chapters are keyed 1 to 20 in `index.json`. A prequel chapter key is a string and a present-day chapter key is a number. The tests normalise both forms before comparing them.

Every scene path in the index has to match the pattern exactly. The world data test checks it, and so does anything that loads a section by id.

The id is stable. Splits, saves, leaderboards and community route files all use it. Renaming a section breaks somebody's splits file. One section was renumbered in this project, and it is still thought about.

## What Goes in a Section Scene

A section scene starts with merged geometry — usually a `MeshInstance3D` or a `MultiMeshInstance3D`, plus static and moving colliders. `SectionTrigger` defines the boundary. `RegulationGate` names a gate id from `data/schedule.json`. `WindVolume` covers thermals, crosswinds and dead zones. `FilamentAnchor` uses one of the zip, ring or hold types. There are also `Checkpoint` nodes and `Parcel` nodes.

A scene can also contain `RegulatorDrone`, `WindRegulator`, `HazardVolume` nodes. `BeatDirector` resolves the section's story file.

Geometry is authored at full depth. Node counts stay under the draw-call memory budgets in `TECH_SPEC.md` §2.

### The Kit

The geometry does not have to be hand-modelled. The pieces in `world/kit/` are scenes whose mesh and collision are made from the numbers — the numbers are in the Inspector:

| piece | what it is |
| --- | --- |
| `floor.tscn` | a flat slab |
| `wall.tscn` | a wall |
| `platform.tscn` | a thin slab to jump on |
| `ramp.tscn` | a slab tilted into a slope |
| `room_shell.tscn` | a floor, four walls and optionally a ceiling |
| `section_point.tscn` | a point in the room |

The points are `WSKitPoint` nodes. Their kind decides which properties the Inspector shows. A gate never asks about the wind strength. The kinds are: section trigger, regulation gate, checkpoint wind volume, hazard volume, filament anchor, parcel, spawn and split marker.

The kind is written into the scene as a number. The order of the enum is a file format. A new kind goes at the end and an old one never moves. `tests/test_level_tools.gd` pins every number.

### The Root

The root of the scene is a `WSSection`. It carries the section id. When it wants to repeat them, it carries the name. It carries the difficulty and the par time. The index already says the exporter checks the two against each other.

It also carries the **objective** — that is what the player has to do in the section, in the designer's own words. The objective is only in the scene. The HUD reads it from there. Nobody edits it but the designer. Leave it empty and the HUD says "REACH THE EXIT".

### The Gates

A regulation gate is a point in the room. It has a `point_id` that the schedule knows. It has a width and a height. When the section loads, the gate grows a barrier on its point. The point says where the gate meets the floor. The barrier grows upwards from there.

The schedule says when it opens. The rules are in `data/schedule.json` itself. A gate that cycles moves through its windows on the run clock. A gate that does not uses its one window as it is. A frame no window covers is closed.

A gate in the scene with no entry in the schedule is a problem. The exporter reports it and the build refuses. So is an entry in the schedule with no gate in the scene.

### The Data Beside It

Each section has a JSON file beside its scene with the same name and a `.json` ending. It holds the points and the gate timings.

The game does not read that file. The game loads the scene. The JSON is the mirror. The tests and the outside tools read it. The build fails when it no longer matches the scene. A forgotten export is a failed build instead of a surprise in the game.

```bash
godot --headless --path . --script res://tools/export_sections.gd -- --export
godot --headless --path . --script res://tools/export_sections.gd -- --check
```

### Two Rules That Protect the Designer

**The builder never writes over a scene that is already there.** The **create section scene** button refuses to touch a file that exists. The designer may have hours of work in it. There is no undo for a file.

**The index is updated by a button, not by hand.** The name, the difficulty and the par time of a section live in the scene root. They live in `index.json` too. The two have to agree. **Update the index** in the level tools panel. It copies what the scene says into the one entry of `index.json` that belongs to it. It leaves the rest of the file byte-for-byte alone. The designer never opens the JSON in a text editor.

## SectionTrigger

Every section has exactly one node named `SectionTrigger`, and it declares four things:

```
section_id             stable chapter.section id.
start_checkpoint_id    checkpoint used at section entry.
end_checkpoint_id      checkpoint used for the safe respawn at section exit.
split_marker_id        marker the speedrun split system uses.
```

When it enters the tree, the trigger registers its section id with the section manager. It hands over the three markers. Registration is rejected if the id is not in the index. It is also rejected if a marker does not resolve to a node in the same section. Those are easy typos to make. Either one leaves you with a section that loads but cannot be finished.

The exporter checks the same rules before it writes anything. The build fails when it finds one of them broken.

## How the Game Loads a Section

`WsSections` is an autoload. It reads `index.json` once and knows where every section lives. A screen asks it for a section by id. It loads the scene. It holds it. The trigger registers itself with the manager as it enters the tree. The manager checks the id and the three markers. It refuses the section if one of them points at nothing.

The start checkpoint is where the player's feet go. The manager hands its world position to whoever asked for the section. The player is put half its height above it. The origin of a capsule is its middle.

`world/fps/fps_view.tscn` is the room where a section is played by hand. Open it. Put the section id in the view's `section_id`. Press F6. You are in the section you built.

`RegulationGate` names its `gate_id`, for example `13.03.gate_01`. `BeatDirector` names the same `section_id` as the trigger. That is how the story service finds `data/story/beats/<section-id>.beat.json`.

## Boundaries

Every section needs a start checkpoint, an end checkpoint and a split marker. The start is the respawn state on entry. The end is the state carried into the next section. The split marker lines up with the section-entry split that `SectionTimer` emits. Missing any one of the three is a validation error.

There is one more requirement, and it is the one that gets forgotten. A section has to be finishable without a Fracture route. A closed or cycling gate therefore needs an alternate line through the section. The scheduled gate is never the only way through.
