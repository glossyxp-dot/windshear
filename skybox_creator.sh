#!/usr/bin/env bash
# WindShear — the skybox creator launcher.
# SPDX-License-Identifier: GPL-2.0-or-later
#
# opens the dedicated skybox maker: import a panorama or cubic template image,
# preview it around a camera, and save it into data/skyboxes for every tool.

set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

GODOT="${GODOT:-godot}"

usage() {
	cat <<'EOF'
usage: ./skybox_creator.sh [command]

  skybox   run the skybox creator (default)
  editor   open the skybox creator scene in the Godot editor
  help     show this message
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

command="${1:-skybox}"
case "$command" in
	skybox|"")
		ensure_import
		exec "$GODOT" --path . res://studio/skybox_creator.tscn
		;;
	editor)
		ensure_import
		exec "$GODOT" --path . --editor res://studio/skybox_creator.tscn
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
