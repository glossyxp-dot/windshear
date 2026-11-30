<!--
SPDX-FileCopyrightText: 2026 the WINDSHEAR contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Sandbox rooms

The campaign is a grid of 25 chapters with 12 sections each: 300 sections in
all. That grid is canon and it does not grow.

A sandbox is a test rig. It is a room you build to try the movement out, to
find out whether the movement is fun before any of it is dressed up. It is not
part of the campaign, it is not in the index, and it never sits between two
sections of the campaign.

## Naming

A sandbox id is `PREFIX.NN`, where the prefix is capital letters and the
number is two digits. The prefix may not be a campaign chapter, because a
sandbox and a campaign section must never share an id.

```text
SB.01        a sandbox
MOV.01       a sandbox
P1.01        a campaign section, never a sandbox
20.12        a campaign section, never a sandbox
```

The scene path follows from the id:

```text
res://data/sandboxes/s<prefix>_<number>.tscn
```

So `SB.01` is `res://data/sandboxes/sSB_01.tscn`, and the exported data sits
beside it as `sSB_01.json`.

## The registry

`index.json` in this folder is the sandbox registry. It holds the id, the
display name and the scene path of every sandbox, and it is written by the
Level Tools panel, never by hand.

## Making one

1. Type the id, `SB.01` for example, in the **Level Tools** panel.
2. Press **create sandbox scene**. The registry gets the entry, the scene
   appears in `data/sandboxes/`, and it opens in front of you.
3. Lay the room out with the pieces in `world/kit/`. Drag one in, type its
   size in the Inspector, move it.
4. Press **export sections** in the dock.

The same thing runs from a terminal, which is handy when the editor is not
open:

```bash
godot --headless --path . --script res://tools/create_sandbox.gd -- SB.01
```

**update the index** copies the name out of the scene root and into the
registry, the same way it does for a campaign section.

## Playing one

Open `world/fps/fps_view.tscn`, put the sandbox id in the view's
`section_id`, and press **F6**. The view loads the sandbox and drops the
player at its start checkpoint.
