#!/usr/bin/env bash
# WindShear — the character playermodel editor launcher.
# SPDX-License-Identifier: GPL-2.0-or-later
#
# opens the character tool: skeleton, posing, animations, the first-person
# camera placement and weapon attachments.
# set GODOT=/path/to/godot to use a binary that is not on PATH.

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

GODOT="${GODOT:-godot}"

usage() {
	cat <<'EOF'
usage: ./character_editor.sh [command]

  character   run the character playermodel tool (default)
  editor      open the character editor scene in the Godot editor
  help        show this message

in the character tool:
  open a glb/gltf/obj or scene; the rig tab lists every bone.
  WASD QE fly   RMB look   F/HOME focus the model
  the anim tab plays, pauses and scrubs clips and imports more clips.
  the camera tab places the first-person eye and previews through it.
  the weapon tab attaches a main and an offhand weapon to any bone.
EOF
}

ensure_import() {
	local stale=""
	if [ -d ".godot/imported" ]; then
		stale="$(find assets data -type f \( -name '*.jpg' -o -name '*.png' -o -name '*.webp' -o -name '*.glb' -o -name '*.gltf' -o -name '*.obj' \) -newer .godot/imported -print -quit 2>/dev/null || true)"
	fi
	if [ ! -d ".godot" ] || [ -n "$stale" ]; then
		echo "importing the project, this takes a moment"
		"$GODOT" --headless --editor --quit-after 20 --path . >/dev/null 2>&1 || true
	fi
}

command="${1:-character}"

case "$command" in
	character|"")
		ensure_import
		shift || true
		if [ "$#" -gt 0 ]; then
			exec "$GODOT" --path . res://studio/character_editor.tscn -- "$@"
		fi
		exec "$GODOT" --path . res://studio/character_editor.tscn
		;;
	editor)
		ensure_import
		exec "$GODOT" --path . --editor res://studio/character_editor.tscn
		;;
	help|-h|--help)
		usage
		;;
	*)
		echo "unknown command: $command"
		usage
		exit 1
		;;
esac
