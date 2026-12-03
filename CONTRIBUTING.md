# Contributing

WindShear is GPL code and CC-BY-SA content, and it is going to stay that way.
if that is a problem, this is not the project for you, and that is fine.

## what your contribution is licensed as

code goes out under **GPL-2.0-or-later**. see `LICENSE`. opening a PR means
you are licensing it that way, so do not send code you do not have the right to
relicense.

assets (models, textures, audio, animation) go out under **CC-BY-SA 4.0**.
story and beats go out under **CC-BY-SA 4.0** as well. same layer, same terms.

Third-party code has to be GPL-2.0-compatible, and it goes in `NOTICE` with its
licence and where you got it.

no CLA and no copyright assignment. you keep your copyright. the licence does
the work.

## Editions

Editions are the reason for the open licence. same city, same movement,
somebody else's story. they are the community activity I actually want to see.

an Edition that reuses the **code** inherits the GPL and has to be open source.
one that reuses the **art or the official story** inherits CC-BY-SA and has to
be shared alike.

Editions on the official index declare a licence and a `source_url` in
`edition.json`. the index checks both and lists nothing else. a local Edition
always loads, because there is no activation step to get around. the index
curates, it does not gate.

the format is written up in `editions/README.md`. a folder of JSON and a
manifest. you can build one in an afternoon.

## Fractures

Fractures are a feature. the game ships twelve of them on purpose, they are
documented, and speedrunners are expected to build routes on top of them.

if you find a new one, name it, give the exact inputs (frame numbers if you
have them) and attach a clip. open it in the Fracture Codex issue tracker. if
it is accepted it goes into `data/fractures.json` and into the game.

**a shipped Fracture is never removed or altered. only added.** somebody has a
route recorded against version 1 of it and that route has to keep working.
leaving a weird bit of physics in the game is a much smaller sin than breaking
everybody's splits. I have had this argument twice and I lose both times,
which is the correct outcome.

that rule is why the `wall_kiss_chain` Fracture still says "stacks to ×5" in
the registry even though the base chain is three wall-jumps. the registry text
shipped that way. the Fracture is what the fourth and fifth jump belong to.

## the canon is data, and the data and the docs have to agree

the cast, the arsenal, the enemy roster and the player's numbers live in
`data/cast.json`, `data/arsenal.json`, `data/enemies.json` and
`data/player.json`. `GAME_DESIGN.md` is the prose version of the same thing.

`tests/test_canon.gd` reads both and compares them. a new weapon, character or
enemy goes in the JSON **and** it gets named in the design document. same for a
change to a number. two rules come out of that:

- **Lancer is the only character with no pronouns.** Saye, Ilsa, Talia,
  Thorne, Miller and Solberg have them. Lancer has none, anywhere, in any
  locale, and Lancer never speaks.
- **Ilsa is silent in the prequel.** the five Fracture Year chapters are
  played as her and she does not speak in them, the same way Lancer does not.
  she starts talking again in the present day.

the prequel also has its own roster. Concord military infantry, artillery and
synths do not exist in 20XX, only the early bio-constructs, and the test fails
if a main-game enemy is named in a prequel chapter. this one catches people
every time, because the present-day roster is the one you have open.

## the performance rules are hard

this is not "we would like it to be fast". the game has to run on a 4 GB
machine with no swap, holding the whole city in memory.

- peak RAM ≤ 2.5 GB, ceiling 4 GB.
- per cell: ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio.
- ≤ 220 draw calls, ≤ 35k visible triangles.
- no allocation in `_process` or `_physics_process`.
- CI fails the build if a cell goes over.

the per-cell numbers are checked by `tools/cell_budget_checker.gd` and the
frame-loop rules by the code-policy suite. both run in CI, so you find out
before I do. that is deliberate. I would much rather a build fail than find
out on somebody else's machine.

## the game is built by clicking

the map is drawn in TrenchBroom. sections, points and GUIs are made in the
editor. assets are imported in the Godot dock. code is maintenance. it keeps
the numbers honest and the designer's work safe.

## the voice

the docs and the code comments are written in one voice. match it.

- lowercase. every sentence starts lowercase, every heading starts lowercase.
  proper nouns keep their capitals: `Lancer`, `Godot`, `WindShear`,
  `Concord`. literals keep theirs too: `GPL-2.0-or-later`, `CC-BY-SA 4.0`,
  `4 GB`, `F6`, `ws_tuning.gd`.
- contractions lose the apostrophe. `dont`, `doesnt`, `isnt`, `cant`, `wont`,
  `im`, `id`, `thats`. a possessive keeps it: `Lancer's`, `the game's`.
- spelling is correct. `the`, `a lot`, `weird`, `access`, `make`.
- short sentences. one idea each. if a sentence needs three commas and a
  semicolon to survive, it is two sentences.
- no signposting. no "it is important to note that", no "the following
  table shows", no "in this section we will". state the fact and move on.
- no hedging. no `basically`, `essentially`, `arguably`, `in a sense`. if it
  is true, say it is true. if it is not settled, say it is not settled.
- keep the opinion that is already there. that is what makes the repo sound
  like a person. do not flatten it into corporate prose.
- keep every fact. numbers, units, paths, identifiers, class names, URLs,
  enum names, key bindings, licence identifiers, canonical names. they do not
  change. you are changing the voice, not the meaning.
- keep the shape. same headings in the same order at the same level. same
  tables, same rows, same columns. no new sections, no removed sections, no
  new examples.

in a `.gd` file only the comments change. not one line of code. not an
identifier, not a string literal, not a number. the licence block at the top
keeps its exact bytes.

## before you open a PR

- [ ] you have read `GAME_DESIGN.md`. it is the spec, not a mood board.
- [ ] new mechanics fit the existing verbs: run, slide, jump, wall-jump,
      filament, wind. a new core verb is a design conversation before it is a PR.
- [ ] the camera never leaves Lancer. major beats freeze the player and the
      world, and the framing stays composed because the camera is Lancer's.
- [ ] 60 Hz determinism holds. no `randf()` in gameplay logic. use the
      section-seeded generator so ghosts and replays match.
- [ ] `godot --headless --path . res://tests/run_all.tscn` passes.
- [ ] the memory budget check passes.
- [ ] Lancer's gender is still unspecified, and Lancer still never speaks.
      Saye and Ilsa have pronouns; Lancer has none. no pronouns in Lancer's
      dialogue, no gendered voice direction, no gendered framing. this one is
      not negotiable and it is easy to break by accident.
- [ ] if you touched the cast, the arsenal, the roster or the player's
      numbers, the JSON and `GAME_DESIGN.md` changed together. the canon suite
      reads both.
- [ ] every action except the two triggers and the stick look still has a
      keyboard binding, and the triggers are still on the mouse buttons.
      `test_input_map.gd` fails the build otherwise.

## how a PR actually lands

small PRs land fast. one thing per PR, a sentence about why, tests green. a PR
that touches movement numbers in `ws_tuning.gd` also touches `TECH_SPEC.md`
§3, because `test_tuning.gd` reads the Markdown and compares. change one
without the other and the build fails on purpose.

the input map is the same deal. it is not hand-written.
`tools/setup_input_map.gd` writes it, and a binding you change in
`project.godot` gets undone the next time somebody runs the generator. change
the generator.

not sure whether something is wanted? open an issue first. I would rather talk
it through for ten minutes than review a week of work that went the wrong way.
