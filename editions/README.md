<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# community Editions

an Edition changes the story and keeps the world. same city, same movement,
same section grid, but different things happening in it.

an Edition is a data package. it isnt a plugin or private code, and the
player doesnt have to activate it. there are no accounts, no DRM and no
network requirement anywhere in this game, and there wont be.

## what a package looks like

```text
my-edition/
  edition.json
  story/
    endings.json
    dialogue/
      en.json
    beats/
      13.03.beat.json
  assets/
```

`story/` is optional. where a file exists, it overrides the official file at
the same relative path, as described in `data/story/README.md`. `assets/` is
optional too, for replacement art. changing world geometry or mechanics means
changing source, not writing an Edition.

## `edition.json`

| field | type | meaning |
| --- | --- | --- |
| `id` | string | stable identifier. pick one and keep it |
| `name` | string | what the Edition browser shows |
| `author` | string | a person or a collective |
| `story_path` | string | relative path to the story root. `story` is the normal answer |
| `description` | string | one or two sentences, plain text |
| `license` | string | SPDX identifier for the Edition's own work |
| `source_url` | string | where the corresponding source lives |

a complete data-only example:

```json
{
  "_meta": {
    "spdx": "CC-BY-SA-4.0",
    "spdx_file_copyright_text": "2026 The Afterlight Collective"
  },
  "id": "afterlight",
  "name": "Afterlight",
  "author": "The Afterlight Collective",
  "story_path": "story",
  "description": "A data-only Edition following the Quiet Line crew after the city loses its schedule.",
  "license": "CC-BY-SA-4.0",
  "source_url": "https://github.com/afterlight-collective/windshear-afterlight"
}
```

JSON has no comment syntax, so I kept the SPDX line in a top-level `_meta`
object next to the payload. every JSON file in this repository does it that
way. the `_meta` block in `edition.json` is optional and isnt one of the
manifest's required fields.

## open source and the index

every Edition has to be open source. code inherits `GPL-2.0-or-later` from
the game. a data-only Edition that reuses official story or art inherits
`CC-BY-SA 4.0` and stays share-alike.

the official index wont list an Edition when its licence is missing, closed,
proprietary or incompatible with whatever content it reuses. it also refuses
an Edition whose `source_url` is missing or doesnt point at the corresponding
source.

thats the whole list. its worth being clear about what the index is,
though: a distribution list, not a lock. an Edition somebody has installed
locally always loads, and being turned down by the index never stops anyone
from running it. theres no activation step to bypass, because there isnt
one.

I get asked about this more than any other rule in the repository, so the
short version is: the index curates, it doesnt gate. if your Edition is
open and its licence matches what it reuses, it goes in. if it isnt, it
still runs on your machine and nobody has to approve that either.
