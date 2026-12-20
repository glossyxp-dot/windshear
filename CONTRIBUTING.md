# contributing

WindShear is GPL code n CC-BY-SA content it is going to stay that way if
that is a problem, this is not the project for u taht is fine

## your licence

code goes out under **GPL-2.0-or-later** see `LICENSE` opening a PR means
u are licensing it that way do not send code u do not have the right to
relicense :D

assets (models, textures, audio, animation) go out under **CC-BY-SA 4.0**
story n beats go out under **CC-BY-SA 4.0** as well same layer same terms

Third-party code has to be GPL-2.0-compatible it goes in `NOTICE` with its
licence n where u got it

no CLA n no copyright assignment u keep your copyright the licence does
the work :)

## editions

Editions are the reason for the open licence same city, same movement,
somebody else's story they are the community activity I actually want to see

an Edition that reuses teh **code** inherits the GPL n has to be open source
one that reuses the **art or the official story** inherits CC-BY-SA it has to
be shared alike

Editions on the official index declare a licence n a `source_url` in
`edition.json` the index checks both it lists nothing else a local Edition
always loads there is no activation step to get around the index curates
it does not gate :)

the format is written up in `editions/README.md` a folder of JSON n a
manifest u can build one in an afternoon

## fractures

Fractures are a feature the game ships twelve of them on purpose they are
documented speedrunners are expected to build routes on top of them

if u find a new one, name it give the exact inputs (frame numbers if u
have them) attach a clip open it in the Fracture Codex issue tracker if it
is accepted, it goes into `data/fractures.json` n into the game :)

**a shipped Fracture is never removed or altered only added.** somebody has a
route recorded against version 1 of it that route has to keep working leaving
a weird bit of physics in the game is a much smaller sin breaking everybody's
splits is worse I have had this argument twice n I lose both times that is
the correct outcome

the `wall_kiss_chain` Fracture still says "stacks to ×5" in the registry that
rule is why the base chain is three wall-jumps, though the registry text
shipped that way the Fracture is what the fourth n fifth jump belong to

## canon is data

the cast, the arsenal, the enemy roster n the player's numbers live in
`data/cast.json`, `data/arsenal.json`, `data/enemies.json` n
`data/player.json` `GAME_DESIGN.md` is the prose version of the same thing :D

`tests/test_canon.gd` reads both n compares them a new weapon, character or
enemy goes in the JSON it gets named in the design document as well same for
a change to a number two rules:

- **Lancer is the only character with no pronouns.** Saye, Ilsa, Talia,
 Thorne, Miller n Solberg have them Lancer has none anywhere in any
 locale n Lancer never speaks
- **Ilsa is silent in the prequel.** the five Fracture Year chapters are
 played as her she does not speak in them, the same way Lancer does not she
 starts talking again in the present day

the prequel also has its own roster Concord military infantry, artillery n
synths do not exist in 20XX only the early bio-constructs the test fails if
a main-game enemy is named in a prequel chapter this one catches people every
time the present-day roster is teh one u have open :)

## performance

this is not "we would like it to be fast" the game has to run on a 4 GB
machine with no swap it is holding the whole city in memory

- peak RAM ≤ 2.5 GB, ceiling 4 GB
- per cell: ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio
- ≤ 220 draw calls, ≤ 35k visible triangles
- no allocation in `_process` or `_physics_process`
- CI fails the build if a cell goes over

the per-cell numbers are checked by `tools/cell_budget_checker.gd` the
frame-loop rules are checked by the code-policy suite both run in CI u find
out before I do that is deliberate I would much rather a build fail than find
out on somebody else's machine :)

## clicking, not typing

the map is drawn in TrenchBroom sections, points n GUIs are made in the
editor assets are imported in the Godot dock code is maintenance it keeps
the numbers honest n the designer's work safe

## voice

the docs n the code comments are written in one voice match it

- lowercase every sentence starts lowercase every heading starts lowercase
 proper nouns keep their capitals: `Lancer`, `Godot`, `WindShear`, `Concord`
 literals keep theirs too: `GPL-2.0-or-later`, `CC-BY-SA 4.0`, `4 GB`, `F6`,
 `ws_tuning.gd`
- contractions lose the apostrophe `dont`, `doesnt`, `isnt`, `cant`, `wont`,
 `im`, `id`, `thats` a possessive keeps it: `Lancer's`, `the game's`
- it reads like u text n loose, the ending periods dropped, text speak like
 `u` n `n`, the odd emoticon :) or :D is fine, n the odd typo slips in, it
 should sound like a person typed it not a press release
- no signposting no "it is important to note that" no "the following table
 shows" no "in this section we will" state the fact n move on
- no hedging no `basically`, `essentially`, `arguably`, `in a sense` if it is
 true, say it is true if it is not settled, say it is not settled
- keep the opinion that is already there taht is what makes the repo sound
 like a person do not flatten it into corporate prose
- keep every fact numbers, units, paths, identifiers, class names, URLs, enum
 names, key bindings, licence identifiers, canonical names they do not
 change u are changing the voice, not the meaning
- keep the shape same headings in the same order at the same level same
 tables, same rows, same columns no new sections, no removed sections, no new
 examples

in a `.gd` file only the comments change not one line of code not an
identifier, not a string literal, not a number the licence block at the top
keeps its exact bytes

## before the PR

- [ ] u have read `GAME_DESIGN.md` it is the spec, not a mood board
- [ ] new mechanics fit the existing verbs: run, slide, jump, wall-jump,
 filament, wind a new core verb is a design conversation before it is a PR
- [ ] the camera never leaves Lancer major beats freeze the player n the
 world the framing stays composed because the camera is Lancer's
- [ ] 60 Hz determinism holds no `randf()` in gameplay logic use the
 section-seeded generator so ghosts n replays match
- [ ] `godot --headless --path . res://tests/run_all.tscn` passes
- [ ] the memory budget check passes
- [ ] Lancer's gender is still unspecified, n Lancer still never speaks Saye
 n Ilsa have pronouns; Lancer has none no pronouns in Lancer's dialogue no
 gendered voice direction no gendered framing this one is not negotiable n
 it is easy to break by accident
- [ ] if u touched the cast, the arsenal, the roster or the player's numbers,
 the JSON changed `GAME_DESIGN.md` changed together with it the canon suite
 reads both
- [ ] every action except the two triggers n the stick look still has a
 keyboard binding the triggers are still on the mouse buttons
 `test_input_map.gd` fails the build otherwise

## landing a PR

small PRs land fast one thing per PR a sentence about why tests green a PR
that touches movement numbers in `ws_tuning.gd` also touches `TECH_SPEC.md`
§3. `test_tuning.gd` reads the Markdown n compares change one without the
other n the build fails on purpose :)

the input map is the same deal it is not hand-written
`tools/setup_input_map.gd` writes it a binding u change in `project.godot`
gets undone the next time somebody runs the generator change the generator

not sure whether something is wanted? open an issue first I would rather talk
it through for ten minutes a week of work that went the wrong way is harder to
review
