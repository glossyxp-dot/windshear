# Contributing

WindShear is GPL code and CC-BY-SA content. It is going to stay that way. If that is a problem, this is not the project for you — that is fine.

## Your licence

Code goes out under **GPL-2.0-or-later**. See `LICENSE`. Opening a PR means you are licensing it that way. Do not send code you do not have the right to relicense.

Assets (models, textures, audio, animation) go out under **CC-BY-SA 4.0**. Story and beats go out under **CC-BY-SA 4.0** as well — same layer, same terms.

Third-party code has to be GPL-2.0-compatible. It goes in `NOTICE` with its licence and where you got it.

No CLA and no copyright assignment. You keep your copyright. The licence does the work.

## Editions

Editions are the reason for the open licence. Same city, same movement, somebody else's story. They are the community activity I actually want to see.

An Edition that reuses the **code** inherits the GPL and has to be open source. One that reuses the **art or the official story** inherits CC-BY-SA. It has to be shared alike.

Editions on the official index declare a licence and a `source_url` in `edition.json`. The index checks both. It lists nothing else. A local Edition always loads — there is no activation step to get around. The index curates. It does not gate.

The format is written up in `editions/README.md`. A folder of JSON and a manifest. You can build one in an afternoon.

## Fractures

Fractures are a feature. The game ships nine of them on purpose. They are documented. Speedrunners are expected to build routes on top of them.

If you find a new one, name it. Give the exact inputs (frame numbers if you have them). Attach a clip. Open it in the Fracture Codex issue tracker. If it is accepted, it goes into `data/fractures.json` and into the game.

**A shipped Fracture is never removed or altered — only added.** Somebody has a route recorded against version 1 of it. That route has to keep working. Leaving a weird bit of physics in the game is a much smaller sin than breaking everybody's splits. Breaking everybody's splits is worse. I have had this argument twice, and I lose both times. That is the correct outcome.

The `wall_kiss_chain` Fracture still says "stacks to ×5" in the registry. That rule is why the base chain is three wall-jumps, though the registry text shipped that way. The Fracture is what the fourth and fifth jump belong to.

## Canon Is Data

The cast, the arsenal, the enemy roster and the player's numbers live in `data/cast.json`, `data/arsenal.json`, `data/enemies.json` and `data/player.json`. `GAME_DESIGN.md` is the prose version of the same thing.

`tests/test_canon.gd` reads both and compares them. A new weapon, character or enemy goes in the JSON — it gets named in the design document as well. Same for a change to a number. Two rules:

- **Lancer is the only character with no pronouns.** Ilsa, Talia, Thorne, Miller and Solberg have them. Lancer has none anywhere, in any locale, and Lancer never speaks.
- **Ilsa is silent in the prequel.** The five Fracture Year chapters are played as her. She does not speak in them, the same way Lancer does not. She starts talking again in the present day.

The prequel also has its own roster. Concord military infantry, artillery and synths do not exist in 20XX — only the early bio-constructs. The test fails if a main-game enemy is named in a prequel chapter. This one catches people every time. The present-day roster is the one you have open.

## Performance

This is not "we would like it to be fast". The game has to run on a 4 GB machine with no swap. It is holding the whole city in memory.

- Peak RAM ≤ 2.5 GB, ceiling 4 GB.
- Per cell: ≤ 45 MB textures, ≤ 20 MB meshes, ≤ 12 MB audio.
- ≤ 220 draw calls, ≤ 35k visible triangles.
- No allocation in `_process` or `_physics_process`.
- CI fails the build if a cell goes over.

The per-cell numbers are checked by `tools/cell_budget_checker.gd`. The frame-loop rules are checked by the code-policy suite. Both run in CI. You find out before I do. That is deliberate. I would much rather a build fail than find out on somebody else's machine.

## Clicking, Not Typing

The map is drawn in TrenchBroom. Sections, points and GUIs are made in the editor. Assets are imported in the Godot dock. Code is maintenance — it keeps the numbers honest and the designers work safe.

## Voice

The docs and the code comments are written in one voice. Match it.

- Direct address. Talk to the reader. Use "you".
- Contractions keep their apostrophes: `it's`, `doesn't`, `can't`, `won't`, `I'm`, `that's`.
- Enthusiastic. Ask questions. Use exclamation points. Have an opinion. "Believe it or not", "in my opinion".
- Explain, don't lecture. Walk the reader through it like you are showing them something you built.
- Keep proper nouns capitalised: `Lancer`, `Godot`, `WindShear`, `Concord`. Keep literals too: `GPL-2.0-or-later`, `CC-BY-SA 4.0`, `4 GB`, `ws_tuning.gd`.
- No signposting. No "it is important to note that", no "the following table shows", no "in this section we will". State the fact and move on.
- No hedging. No `basically`, `essentially`, `arguably`, `in a sense`. If it is true, say it is true. If it is not settled, say it is not settled.
- Keep the opinion that is already there. That is what makes the repo sound like a person. Do not flatten it into corporate prose.
- Keep every fact — numbers, units, paths, identifiers, class names, URLs, enum names, key bindings, licence identifiers, canonical names. They do not change. You are changing the voice, not the meaning.
- Keep the shape — same headings in the same order at the same level. Same tables, same rows, same columns. No new sections, no removed sections, no new examples.

In a `.gd` file, only the comments change. Not one line of code. Not an identifier, not a string literal, not a number. The licence block at the top keeps its exact bytes.

## Before the PR

- [ ] You have read `GAME_DESIGN.md`. It is the spec, not a mood board.
- [ ] New mechanics fit the existing verbs: run, slide, jump, wall-jump, filament, wind. A new core verb is a design conversation before it is a PR.
- [ ] The camera never leaves Lancer. Major beats freeze the player and the world. The framing stays composed because the camera is Lancer's.
- [ ] 60 Hz determinism holds. No `randf()` in gameplay logic. Use the section-seeded generator so ghosts and replays match.
- [ ] `godot --headless --path . res://tests/run_all.tscn` passes.
- [ ] The memory budget check passes.
- [ ] Lancer's gender is still unspecified, and Lancer still never speaks. Ilsa has pronouns; Lancer has none. No pronouns in Lancer's dialogue. No gendered voice direction. No gendered framing. This one is not negotiable. It is easy to break by accident.
- [ ] If you touched the cast, the arsenal, the roster or the player's numbers, the JSON changed. `GAME_DESIGN.md` changed together with it. The canon suite reads both.
- [ ] Every action except the two triggers and the stick look still has a keyboard binding. The triggers are still on the mouse buttons. `test_input_map.gd` fails the build otherwise.

## Landing a PR

Small PRs land fast. One thing per PR. A sentence about why. Tests green. A PR that touches movement numbers in `ws_tuning.gd` also touches `TECH_SPEC.md` §3. `test_tuning.gd` reads the Markdown and compares. Change one without the other and the build fails on purpose.

The input map is the same deal. It is not hand-written. `tools/setup_input_map.gd` writes it. A binding you change in `project.godot` gets undone the next time somebody runs the generator. Change the generator.

Not sure whether something is wanted? Open an issue first. I would rather talk it through for ten minutes than review a week of work that went the wrong way.
