<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# sandbox rooms

the campaign is a grid of 25 chapters with 12 sections each: 300 sections in
all that grid is canon n it does not grow :D

a sandbox is a test rig it is a room u build to try the movement out teh
point is to find out whether teh movement is fun none of it is dressed up yet
it is not part of the campaign it is not in the index it never sits between
two sections of the campaign

## naming

a sandbox id is `PREFIX.NN`, where the prefix is capital letters n the number
is two digits the prefix may not be a campaign chapter a sandbox n a
campaign section must never share an id

```text
SB.01        a sandbox
MOV.01       a sandbox
P1.01        a campaign section, never a sandbox
20.12        a campaign section, never a sandbox
```

the scene path follows from the id:

```text
res://data/sandboxes/s<prefix>_<number>.tscn
```

so `SB.01` is `res://data/sandboxes/sSB_01.tscn`, n the exported data sits
beside it as `sSB_01.json`

## the registry

`index.json` in this folder is the sandbox registry it holds the id, the
display name n the scene path of every sandbox it is written by the level
tools panel, never by hand

## making one

1. type the id, `SB.01` for example, in the **level tools** panel
2. press **create sandbox scene** the registry gets the entry, the scene
 appears in `data/sandboxes/`, n it opens in front of u
3. lay the room out with teh pieces in `world/kit/` drag one in, type its
 size in the Inspector, move it
4. press **export sections** in the dock

the same thing runs from a terminal, which is handy when the editor is not
open:

```bash
godot --headless --path . --script res://tools/create_sandbox.gd -- SB.01
```

**update the index** copies the name out of the scene root n into the
registry it does the same way for a campaign section

## playing one

open `world/fps/fps_view.tscn`, put the sandbox id in the view's
`section_id`, n press **F6** the view loads the sandbox n drops the
player at its start checkpoint :)
