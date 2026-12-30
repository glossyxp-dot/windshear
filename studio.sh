#!/usr/bin/env bash
# WindShear — the studio launcher.
# SPDX-License-Identifier: GPL-2.0-or-later
#
# one command for the loop: open the sandbox, play it, run the tests.
# set GODOT=/path/to/godot to use a binary that is not on PATH.

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

GODOT="${GODOT:-godot}"

usage() {
	cat <<'EOF'
usage: ./studio.sh [command]

  play     run the studio view in SB.01 with the speed HUD and the tuning panel (default)
  edit     open the SB.01 sandbox scene in the Godot editor
  studio   open studio/studio.tscn in the Godot editor
  map [scene]  run the self-contained GUI map editor on a section scene
  test     run the headless test suite
  export   write the section data from the scenes
  check    check the section data against the scenes

in play:
  WASD move, Shift sprint, Ctrl crouch, Q slide at speed, Space jump, mouse look
  R        back to the start checkpoint
  P        open or close the movement panel (live knobs, save, load, reset)
  Esc      give the mouse back, click the room to take it again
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

command="${1:-play}"

case "$command" in
	edit)
		ensure_import
		exec "$GODOT" --path . --editor res://data/sandboxes/sSB_01.tscn
		;;
	play)
		ensure_import
		exec "$GODOT" --path . res://studio/studio.tscn
		;;
	studio)
		ensure_import
		exec "$GODOT" --path . --editor res://studio/studio.tscn
		;;
	map)
		ensure_import
		shift
		if [ "$#" -gt 0 ]; then
			exec "$GODOT" --path . res://studio/map_editor.tscn -- "$@"
		fi
		exec "$GODOT" --path . res://studio/map_editor.tscn
		;;
	test)
		ensure_import
		exec "$GODOT" --headless --path . res://tests/run_all.tscn
		;;
	export)
		exec "$GODOT" --headless --path . --script res://tools/export_sections.gd -- --export
		;;
	check)
		exec "$GODOT" --headless --path . --script res://tools/export_sections.gd -- --check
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
