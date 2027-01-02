# WindShear — save and load a running map's game state
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
# for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the save and load half of the game logic. behaviors read and write one shared
## game-state dictionary; this helper copies that dictionary in and out of a
## small JSON file, so a run's flags, counters and unlocks survive a quit. the
## file format is tagged and versioned, and the state is a plain dictionary, so
## anything a game tracks can be saved without changing this file.
class_name WSGameSave

## the format tag written into every save file.
const FORMAT := "windshear_save"
## the file format version, so a future change can read old files.
const VERSION := 1
## the world metadata key the shared game state lives under. it matches the key
## behaviors and UI elements use, so a save captures exactly what they read.
const STATE_KEY := "ws_game_state"


## wraps a state dictionary in the save-file envelope.
static func capture(state: Dictionary) -> Dictionary:
	return {
		"format": FORMAT,
		"version": VERSION,
		"state": state.duplicate(true),
	}


## reads the state dictionary back out of a save envelope, or an empty state.
static func state_from_data(data: Dictionary) -> Dictionary:
	var state: Variant = data.get("state", {})
	if state is Dictionary:
		return (state as Dictionary).duplicate(true)
	return {}


## copies the live game state off a world into a plain dictionary.
static func capture_world(world: Node) -> Dictionary:
	if world != null:
		var live: Variant = world.get_meta(STATE_KEY)
		if live is Dictionary:
			return (live as Dictionary).duplicate(true)
	return {}


## writes a state dictionary back onto a world as its live game state.
static func apply_world(world: Node, state: Dictionary) -> void:
	if world != null:
		world.set_meta(STATE_KEY, state.duplicate(true))


## writes the state to a JSON file and returns true on success.
static func save_to_file(path: String, state: Dictionary) -> bool:
	var clean := _resolve(path)
	if clean.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(clean.get_base_dir()))
	var file := FileAccess.open(clean, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(capture(state), "\t"))
	file.close()
	return true


## reads a state dictionary from a JSON file, or an empty state on any problem.
static func load_state_from_file(path: String) -> Dictionary:
	var clean := _resolve(path)
	if clean.is_empty() or not FileAccess.file_exists(clean):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(clean))
	if not (parsed is Dictionary):
		return {}
	return state_from_data(parsed as Dictionary)


## normalizes a path to a res:// or user:// path with a .json extension.
static func _resolve(path: String) -> String:
	var clean := path.strip_edges()
	if clean.is_empty():
		return ""
	if not clean.begins_with("res://") and not clean.begins_with("user://"):
		clean = ProjectSettings.localize_path(clean)
	if clean.get_extension().to_lower() != "json":
		clean += ".json"
	return clean
