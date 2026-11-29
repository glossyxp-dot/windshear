# Contributing

WindShear is GPL code and CC-BY-SA content, and it is going to stay that way.
If that is a problem, this is not the project for you, and that is fine.

## What your contribution is licensed as

Code goes out under **GPL-2.0-or-later**. See `LICENSE`. Opening a PR means
you are licensing it that way, so do not send code you do not have the right to
relicense.

Assets (models, textures, audio, animation) go out under **CC-BY-SA 4.0**.
Story and beats go out under **CC-BY-SA 4.0** as well. Same layer, same terms.

Third-party code has to be GPL-2.0-compatible, and it goes in `NOTICE` with its
licence and where you got it.

No CLA and no copyright assignment. You keep your copyright. The licence does
the work.

## Editions

Editions are the reason for the open licence. Same city, same movement,
somebody else's story. They are the community activity I actually want to see.

An Edition that reuses the **code** inherits the GPL and has to be open source.
One that reuses the **art or the official story** inherits CC-BY-SA and has to
be shared alike.

Editions on the official index declare a licence and a `source_url` in
`edition.json`. The index checks both and lists nothing else. A local Edition
always loads, because there is no activation step to get around. The index
curates, it does not gate.

The format is written up in `editions/README.md`. A folder of JSON and a
manifest. You can build one in an afternoon.

## Fractures

Fractures are a feature. The game ships twelve of them on purpose, they are
documented, and speedrunners are expected to build routes on top of them.

If you find a new one, name it, give the exact inputs (frame numbers if you
have them) and attach a clip. Open it in the Fracture Codex issue tracker. If
it is accepted it goes into `data/fractures.json` and into the game.

**A shipped Fracture is never removed or altered. Only added.** Somebody has a
route recorded against version 1 of it and that route has to keep working.
Leaving a weird bit of physics in the game is a much smaller sin than breaking
everybody's splits. I have had this argument twice and I lose both times,
which is the correct outcome.

That rule is why the `wall_kiss_chain` Fracture still says "stacks to ×5" in
the registry even though the base chain is three wall-jumps. The registry text
shipped that way. The Fracture is what the fourth and fifth jump belong to.

## The canon is data, and the data and the docs have to agree

The cast, the arsenal, the enemy roster and the player's numbers live in
`data/cast.json`, `data/arsenal.json`, `data/enemies.json` and
`data/player.json`. `GAME_DESIGN.md` is the prose version of the same thing.

`tests/test_canon.gd` reads both and compares them. A new weapon, character or
enemy goes in the JSON **and** it gets named in the design document. Same for a
change to a number. Two rules come out of that:

- **Lancer is the only character with no pronouns.** Saye, Ilsa, Talia,
  Thorne, Miller and Solberg have them. Lancer has none, anywhere, in any
  locale, and Lancer never speaks.
- **Ilsa is silent in the prequel.** The five Fracture Year chapters are
  played as her and she does not speak in them, the same way Lancer does not.
  She starts talking again in the present day.

The prequel also has its own roster. Concord military infantry, artillery and
synths do not exist in 20XX, only the early bio-constructs, and the test fails
if a main-game enemy is named in a prequel chapter. This one catches people
every time, because the present-day roster is the one you have open.

## The performance rules are hard

This is not "we would like it to be fast". The game has to run on a 4 GB
machine with no swap, holding the whole city in memory.

- Peak RAM ≤ 2.5 GB, ceiling 4 GB.
- Per cell: ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio.
- ≤ 220 draw calls, ≤ 35k visible triangles.
- No allocation in `_process` or `_physics_process`.
- CI fails the build if a cell goes over.

The per-cell numbers are checked by `tools/cell_budget_checker.gd` and the
frame-loop rules by the code-policy suite. Both run in CI, so you find out
before I do. That is deliberate. I would much rather a build fail than find
out on somebody else's machine.

## The game is built by clicking

The map is drawn in TrenchBroom. Sections, points and GUIs are made in the
editor. Assets are imported in the Godot dock. Code is maintenance. It keeps
the numbers honest and the designer's work safe.

## Before you open a PR

- [ ] You have read `GAME_DESIGN.md`. It is the spec, not a mood board.
- [ ] New mechanics fit the existing verbs: run, slide, jump, wall-jump,
      filament, wind. A new core verb is a design conversation before it is a PR.
- [ ] The camera never leaves Lancer. Major beats freeze the player and the
      world, and the framing stays composed because the camera is Lancer's.
- [ ] 60 Hz determinism holds. No `randf()` in gameplay logic. Use the
      section-seeded generator so ghosts and replays match.
- [ ] `godot --headless --path . res://tests/run_all.tscn` passes.
- [ ] The memory budget check passes.
- [ ] Lancer's gender is still unspecified, and Lancer still never speaks.
      Saye and Ilsa have pronouns; Lancer has none. No pronouns in Lancer's
      dialogue, no gendered voice direction, no gendered framing. This one is
      not negotiable and it is easy to break by accident.
- [ ] If you touched the cast, the arsenal, the roster or the player's
      numbers, the JSON and `GAME_DESIGN.md` changed together. The canon suite
      reads both.
- [ ] Every action except the two triggers and the stick look still has a
      keyboard binding, and the triggers are still on the mouse buttons.
      `test_input_map.gd` fails the build otherwise.

## How a PR actually lands

Small PRs land fast. One thing per PR, a sentence about why, tests green. A PR
that touches movement numbers in `ws_tuning.gd` also touches `TECH_SPEC.md`
§3, because `test_tuning.gd` reads the Markdown and compares. Change one
without the other and the build fails on purpose.

The input map is the same deal. It is not hand-written.
`tools/setup_input_map.gd` writes it, and a binding you change in
`project.godot` gets undone the next time somebody runs the generator. Change
the generator.

Not sure whether something is wanted? Open an issue first. I would rather talk
it through for ten minutes than review a week of work that went the wrong way.
