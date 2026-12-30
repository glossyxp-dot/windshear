#!/usr/bin/env bash
# WindShear — the map editor launcher.
# SPDX-License-Identifier: GPL-2.0-or-later
#
# opens the self-contained GUI map editor on a section scene.
# set GODOT=/path/to/godot to use a binary that is not on PATH.

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

GODOT="${GODOT:-godot}"

usage() {
	cat <<'EOF'
usage: ./map_editor.sh [command] [scene]

  map [scene]   run the GUI map editor on a section scene (default)
  editor        open the map editor scene in the Godot editor
  help          show this message

the scene can be a res:// path, a project-relative path or a file on disk.
with no scene the map editor opens res://data/sandboxes/sSB_01.tscn.

in the map editor:
  LMB pick   RMB look   WASD QE fly   Shift fast   F focus   Home frame all
  Ctrl+Z undo   Ctrl+Y redo   Ctrl+D duplicate   Del delete   F5 save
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

command="${1:-map}"

case "$command" in
	map|"")
		ensure_import
		shift || true
		if [ "$#" -gt 0 ]; then
			exec "$GODOT" --path . res://studio/map_editor.tscn -- "$@"
		fi
		exec "$GODOT" --path . res://studio/map_editor.tscn
		;;
	editor)
		ensure_import
		shift
		if [ "$#" -gt 0 ]; then
			exec "$GODOT" --path . --editor res://studio/map_editor.tscn -- "$@"
		fi
		exec "$GODOT" --path . --editor res://studio/map_editor.tscn
		;;
	help|-h|--help)
		usage
		;;
	*)
		# a bare argument that looks like a scene is the scene to open.
		if [ "$#" -eq 1 ] && [[ "$command" == *.tscn || "$command" == *.scn ]]; then
			ensure_import
			exec "$GODOT" --path . res://studio/map_editor.tscn -- "$command"
		fi
		echo "unknown command: $command"
		usage
		exit 1
		;;
esac
