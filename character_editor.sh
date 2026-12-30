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
	if [ ! -d ".godot" ]; then
		echo "first run: importing the project, this takes a minute"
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
