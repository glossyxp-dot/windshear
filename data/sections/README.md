<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# section scenes

the campaign is a grid of 25 chapters with 12 sections each: 300 sections in
all. chapters `P1` through `P5` are the Fracture Year prequel. each section is
one streaming cell and one `PackedScene`.

## naming

a section id is `chapter.section`, with the section number zero-padded, so
`13.03` is valid and `13.3` isnt. the scene path follows from the id:

```text
res://data/sections/c<chapter>/s<chapter>_<section>.tscn
```

that gives you:

```text
res://data/sections/c1/s1_01.tscn
res://data/sections/c13/s13_03.tscn
res://data/sections/c20/s20_12.tscn
```

`index.json` is the machine-readable index of the whole grid. it holds the id,
display name, scene path, difficulty and par time. that is for all 300
sections, plus the opening and the play of every chapter. the prequel chapters
are keyed `P1` to `P5`, so their scenes start with
`res://data/sections/cP1/sP1_01.tscn`. present-day chapters are keyed 1 to 20.
in `index.json`, a prequel chapter key is a string and a present-day chapter
key is a number. the tests normalise both forms before comparing them.

every scene path in the index has to match the pattern exactly. the world data
test checks it, and so does anything that loads a section by id.

the id is stable. splits, saves, leaderboards and community route files all use
it. renaming a section breaks somebody's splits file. ive renumbered exactly
one section in this project and I still think about it.

## what goes in a section scene

a section scene starts with merged geometry, usually a `MeshInstance3D` or a
`MultiMeshInstance3D`, plus static and moving colliders. `SectionTrigger`
defines the boundary, while `RegulationGate` names a gate id from
`data/schedule.json`. `WindVolume` covers thermals, crosswinds and dead zones.
`FilamentAnchor` uses one of the zip, ring or hold types. there are also
`Checkpoint` nodes and `Parcel` nodes.

a scene can also contain `RegulatorDrone`, `WindRegulator` and
`HazardVolume` nodes. `BeatDirector` resolves the section's story file.

geometry is authored at full depth. node counts stay under the draw-call and
memory budgets in `TECH_SPEC.md` §2.

### the kit

the geometry does not have to be hand-modelled. the pieces in `world/kit/` are
scenes whose mesh and collision are made from the numbers. the numbers are in
the Inspector:

| piece | what it is |
| --- | --- |
| `floor.tscn` | a flat slab |
| `wall.tscn` | a wall |
| `platform.tscn` | a thin slab to jump on |
| `ramp.tscn` | a slab tilted into a slope |
| `room_shell.tscn` | a floor, four walls and optionally a ceiling |
| `section_point.tscn` | a point in the room |

the points are `WSKitPoint` nodes. their kind decides which properties the
Inspector shows. a gate never asks about the wind strength. the kinds are
section trigger, regulation gate, checkpoint. wind volume, hazard volume,
filament anchor. parcel, spawn and split marker.

the kind is written into the scene as a number. the order of the enum is a file
format. a new kind goes at the end and an old one never moves.
`tests/test_level_tools.gd` pins every number.

### the root

the root of the scene is a `WSSection`. it carries the section id. when it
wants to repeat them, it carries the name. it carries the difficulty and the
par time the index already says. the exporter checks the two against each
other.

it also carries the **objective**. that is what the player has to do in the
section, in the designer's own words. the objective is only in the scene. the
HUD reads it from there. nobody edits it but the designer. leave it empty and
the HUD says "REACH THE EXIT".

### the gates

a regulation gate is a point in the room. it has a `point_id` that the schedule
knows. it has a width and a height. when the section loads, the gate grows a
barrier on its point. the point says where the gate meets the floor. the
barrier grows upwards from there.

the schedule says when it opens. the rules are in `data/schedule.json`
itself. a gate that cycles moves through its windows on the run clock. a
gate that does not uses its one window as it is. a frame no window covers is
closed.

a gate in the scene with no entry in the schedule is a problem. the exporter
reports it and the build refuses. so is an entry in the schedule with no gate
in the scene.

### the data beside it

each section has a JSON file beside its scene with the same name and a
`.json` ending. it holds the points and the gate timings.

the game does not read that file. the game loads the scene. the JSON is the
mirror the tests and the outside tools read. the build fails when it no longer
matches the scene. a forgotten export is a failed build instead of a surprise
in the game.

```bash
godot --headless --path . --script res://tools/export_sections.gd -- --export
godot --headless --path . --script res://tools/export_sections.gd -- --check
```

### two rules that protect the designer

**the builder never writes over a scene that is already there.** the
**create section scene** button refuses to touch a file that exists. the
designer may have hours of work in it. there is no undo for a file.

**the index is updated by a button, not by hand.** the name, the difficulty and
the par time of a section live in the scene root. they live in `index.json`
too. the two have to agree. **update the index** in the level tools panel. it
copies what the scene says into the one entry of `index.json` that belongs to
it. it leaves the rest of the file byte for byte alone. the designer never
opens the JSON in a text editor.

## sectiontrigger

every section has exactly one node named `SectionTrigger`, and it declares
four things:

```text
section_id             stable chapter.section id
start_checkpoint_id    checkpoint used at section entry
end_checkpoint_id      checkpoint used for the safe respawn at section exit
split_marker_id        marker the speedrun split system uses
```

when it enters the tree, the trigger registers its section id with the section
manager. it hands over the three markers. registration is rejected if the id
isnt in the index. it is also rejected if a marker doesnt resolve to a node in
the same section. those are easy typos to make. either one leaves you with a
section that loads but cant be finished.

the exporter checks the same rules before it writes anything. the build fails
when it finds one of them broken.

### how the game loads a section

`WsSections` is an autoload. it reads `index.json` once and knows where every
section lives. a screen asks it for a section by id. it loads the scene and
holds it. the trigger registers itself with the manager as it enters the tree.
the manager checks the id and the three markers. it refuses the section if one
of them points at nothing.

the start checkpoint is where the player's feet go. the manager hands its world
position to whoever asked for the section. the player is put half its height
above it. the origin of a capsule is its middle.

`world/fps/fps_view.tscn` is the room where a section is played by hand. open
it. put the section id in the view's `section_id`. press F6. you are in the
section you built.

`RegulationGate` names its `gate_id`, for example `13.03.gate_01`.
`BeatDirector` names the same `section_id` as the trigger. that is how the
story service finds `data/story/beats/<section-id>.beat.json`.

## boundaries

every section needs a start checkpoint, an end checkpoint and a split marker.
the start is the respawn state on entry. the end is the state carried into the
next section. the split marker lines up with the section-entry split that
`SectionTimer` emits. missing any one of the three is a validation error.

theres one more requirement, and its the one that gets forgotten. a section
has to be finishable without a Fracture route. a closed or cycling gate
therefore needs an alternate line through the section. the scheduled gate is
never the only way through.
