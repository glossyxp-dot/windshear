<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# official story data

the story is a data layer it supplies dialogue, per-section beats n ending
conditions it doesnt touch the world, the movement code or the section grid
thats why an Edition can replace all of it without forking the game :D

the current story layer has 73 dialogue lines across 10 speakers, plus 19 beat
files under `data/story/beats/` the speakers are Lancer, Ilsa Renn, Warden
Saye, THE CONCORD, FIRST RUNNER, CIVIL DEFENSE, Dr Aris Thorne, Sergeant
Miller, Henrik Solberg n Talia Korr

## layout

```text
data/story/
  dialogue/en.json
  endings.json
  beats/
    <section-id>.beat.json
```

every JSON file has a top-level `_meta` object with an `spdx` key JSON cant
hold a comment header community Editions follow the same convention, n
`editions/README.md` writes it up

## who is allowed to speak

Lancer Ivanov never speaks there are no spoken Lancer lines in the dialogue
file the lines attached to the `lancer` speaker are bracketed action
directions taht speaker entry carries `"silent": true` a tool can tell the
difference between a character talking n a character doing something :)

Ilsa Renn is she/her, n shes silent throughout the five Fracture Year prequel
chapters, `P1` to `P5` she is the playable character in Act 0. the canon suite
fails the build one of her spoken lines turns up in a prequel beat that is
teh problem in the present day she talks, n what she says is usually a
route

every other character speaks Warden Saye is she/her Dr Aris Thorne,
Sergeant Miller n Henrik Solberg are he/him, n Talia Korr is she/her
Lancer is the only character with no pronouns, anywhere, in any locale

the full cast registry lives in `data/cast.json` it records each character's
pronouns, teh acts they appear in n whether they may speak every speaker id
used in this directory has to be in that registry that goes for the dialogue
file as well, including every id in it if one isnt, the canon suite fails the
build :)

## identifiers

a section id is `chapter.section`, for example `13.03` a beat id is
`chapter.section.label`, for example `13.03.FRACTURE` dialogue ids stay stable
within their locale, for example `en.014` resolve them by id array position
isnt part of the contract

actor ids are lower-case stable names such as `lancer`, `ilsa_renn` or
`warden_saye` world scenes expose them as node metadata under `actor_id` a
marker id names a position on one actor's path its local to that actor n
never a global identifier

## how a beat gets resolved

the `BeatDirector` in a section asks the story service for
`<section-id>.beat.json` a beat file only applies to teh `section_id` it
declares, n files never reach across section boundaries :)

a beat declares its `mode`, either `AMBIENT` or `MAJOR` it also declares its
`trigger`: `section_entry`, a frame offset or an `actor_marker` the `actors`
are teh actor ids the beat animates or binds dialogue to its `dialogue` is
resolved from the active locale `duration_frames` gives the authored length,
while the tick is 60 Hz `control` n `world_time` spell out the runtime rules
rather than leaving them implied `exit` says what releases the beat

a section-entry trigger fires when the section becomes active a frame
trigger counts from section entry an actor-marker trigger waits for that
actor to reach that marker triggers are evaluated in file order, n only
one beat runs at a time

before a beat starts, every actor id is resolved against the current section a
missing actor is a content error the director names it, skips the beat n
leaves control n world time alone freezing the game n only then
discovering that the actor isnt there that is the worst possible order of
operations :D

## AMBIENT

normal world time the player keeps control n can walk out mid-sentence
without a penalty dialogue is short, in-frame n skippable this is what most
beats should be the world talking to itself while u run through it

## MAJOR

input locks n world time freezes (`Engine.time_scale = 0`) scripted actors
n their effects run on unscaled time so they can still move the camera
stays the Lancer rig, locked to Lancer's last position it never becomes a
cutscene camera

when the script ends, control n normal time come back after a two-frame
count a major beat has to name every actor it animates the director validates
those ids before it locks anything :)

## the prequel

Act 0 is five chapters played as Ilsa Renn, twenty years before teh first
present-day chapter its sections are keyed `P1` to `P5` a prequel beat file
is `P4.12.beat.json` a prequel section id is `P4.12`

the prequel has its own rules n its own tone there is no Concord for the
first two chapters only a war so the bulletins come from civil defence
instead the Concord arrives in P3 n the canopy closes in P4. by P5 the city
is walled n quiet, n the Concord is reading the courier's telemetry

that telemetry is the point of P5. Ilsa breaches the wall through an
uncalibrated vent n a Grown Seam she does not know that the route she just
ran has become the FIRST RUNNER baseline that baseline is the movement
profile the Concord has been running it as a patrol training model for twenty
years :)

the prequel has its own arsenal too the P-20 "Courier", V-9 "Vigil" n
M98 "Longhorn" are shared with the present day the M-44 "Seam-Splitter" n
Pneumatic Grapple Spool are prequel only

its roster is separate as well Concord military infantry, artillery n synths
dont exist in 20XX the only Concord constructs are the early bio-constructs

## endings

`endings.json` lists each ending with a stable id, a display name, a priority
n a condition set the conditions are typed facts `final_choice` compares
the final decision id `fracture_known` checks one Fracture id
`fracture_known_count` compares how many Fractures the player knows
`section_reached` checks a section id :D

the first matching ending in priority order wins `THE SECOND FRACTURE` sits at
teh top finding the first Runner's path overrides whatever the player picked
at the end

## Edition overrides

at boot, an Edition's `story_path` points at its own story root a file at the
same relative path replaces the official one `endings.json` replaces the
ending table `dialogue/en.json` replaces that locale a beat file replaces the
beat for its section anything the Edition doesnt supply keeps the official
default so changing one section doesnt mean copying the whole story layer

an Edition can rewrite dialogue, beats n endings it can still reuse the
world, the mechanics, the section ids n the actor ids replacing the world is
a different job n doesnt need an Edition at all an Edition is allowed to
ship replacement art in its own `assets/` directory that is other work though :)
