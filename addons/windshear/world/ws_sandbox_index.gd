# WindShear — the sandbox registry: the rooms that are not in the campaign
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General
# Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program.  If not, see <https://www.gnu.org/licenses/>.
##
## the sandbox rooms: the test rigs outside the campaign.
##
## the campaign is a fixed grid of twenty-five chapters of twelve sections. that
## grid is canon. a sandbox is not part of it. a sandbox is a room the designer
## builds to try the movement out. it lives in its own registry, with its own ids
## and its own folder.
##
## a sandbox id is `PREFIX.NN`, where the prefix is capital letters and the number
## is two digits. the prefix may not be a campaign chapter. a sandbox and a
## campaign section must never share an id. `SB.01` is a sandbox. `P1.01` is not.
extends RefCounted
class_name WSSandboxIndex

## where the registry lives.
const INDEX_PATH := "res://data/sandboxes/index.json"

## where the sandbox scenes live.
const SCENE_FOLDER := "res://data/sandboxes/"

## the schema the registry carries, so a reader knows what it is.
const SCHEMA := "windshear.sandbox-index.v1"

## where the registry is read from. a test points this somewhere else.
var index_path := INDEX_PATH

## the parsed registry.
var _registry: Dictionary = {}

## every sandbox id, in registry order.
var _order: PackedStringArray = PackedStringArray()

## the registry entries, by id.
var _entries: Dictionary = {}


## reads the registry from disk.
##
## a registry that is not there is not a failure. there are no sandboxes
## until the designer makes one.
func read(path: String = "") -> void:
	if not path.is_empty():
		index_path = path

	_registry = blank_registry()
	_order = PackedStringArray()
	_entries = {}

	if not FileAccess.file_exists(index_path):
		return
	var file := FileAccess.open(index_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	_registry = parsed
	if not _registry.has("sandboxes"):
		_registry["sandboxes"] = []
	# JSON gives every number back as a float. a frame is a frame and a
	# difficulty is a whole number, so they are put back the way they were
	# written and the file keeps the same bytes every time.
	_registry["version"] = int(_registry.get("version", 1))
	for entry in _registry.get("sandboxes", []):
		entry["difficulty"] = int(entry.get("difficulty", 0))
		entry["par_time_frames"] = int(entry.get("par_time_frames", 0))
		var sandbox_id := str(entry.get("id", ""))
		if sandbox_id.is_empty():
			continue
		_order.append(sandbox_id)
		_entries[sandbox_id] = entry


## every sandbox id, in registry order.
func ids() -> PackedStringArray:
	return _order


## whether the registry has a sandbox with that id.
func has(sandbox_id: String) -> bool:
	return _entries.has(sandbox_id)


## what the registry says about a sandbox.
##
## an empty dictionary means the registry has no sandbox with that id.
func entry(sandbox_id: String) -> Dictionary:
	return _entries.get(sandbox_id, {})


## where the scene of a sandbox lives.
func scene_path(sandbox_id: String) -> String:
	return str(entry(sandbox_id).get("scene_path", ""))


## puts a sandbox in the registry and writes it.
##
## a sandbox that is already there is left alone. a button in a dock cannot throw
## a room away.
##
## returns false when the id is not a sandbox id. it also returns false when the
## sandbox is already there. and when the file could not be written.
func add(sandbox_id: String, display_name: String) -> bool:
	if not is_allowed_id(sandbox_id):
		return false
	if has(sandbox_id):
		return false

	var entry := {
		"id": sandbox_id,
		"display_name": display_name,
		"scene_path": scene_path_for_id(sandbox_id),
		"difficulty": 0,
		"par_time_frames": 0,
	}
	var sandboxes: Array = _registry.get("sandboxes", [])
	sandboxes.append(entry)
	_registry["sandboxes"] = sandboxes
	_entries[sandbox_id] = entry
	_order.append(sandbox_id)
	return write()


## writes what the scene says back into the registry.
##
## the scene is the source of truth for the name. the registry is brought into
## line with it.
##
## returns false when the registry has no such sandbox. it also returns false when
## the file could not be written.
func update(sandbox_id: String, display_name: String, difficulty: int,
		par_time_frames: int) -> bool:
	if not has(sandbox_id):
		return false

	var sandboxes: Array = []
	for entry in _registry.get("sandboxes", []):
		if str(entry.get("id", "")) == sandbox_id:
			entry["display_name"] = display_name
			entry["difficulty"] = difficulty
			entry["par_time_frames"] = par_time_frames
		sandboxes.append(entry)
	_registry["sandboxes"] = sandboxes
	return write()


## writes the registry to disk.
##
## the keys are sorted, so the same registry always gives the same bytes.
func write() -> bool:
	var file := FileAccess.open(index_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_registry, "\t") + "\n")
	file.close()
	return true


## a registry with nothing in it.
static func blank_registry() -> Dictionary:
	return {
		"_meta": {
			"spdx": "CC-BY-SA-4.0",
			"spdx_file_copyright_text": "2026 the WINDSHEAR contributors",
			"license": "CC-BY-SA-4.0",
			"schema": SCHEMA,
			"description": "The sandbox rooms: test rigs outside the campaign grid.",
			"status": "active",
			"section_id_format": "PREFIX.number, outside the campaign grid",
		},
		"version": 1,
		"sandboxes": [],
	}


## whether an id may be a sandbox id.
##
## the shape is `PREFIX.NN`: capital letters and two digits. the prefix may not be
## a campaign chapter. a sandbox and a campaign section must never share an id.
static func is_allowed_id(section_id: String) -> bool:
	var parts := section_id.split(".")
	if parts.size() != 2:
		return false

	var prefix := str(parts[0])
	var number := str(parts[1])
	if prefix.is_empty() or prefix.length() > 4:
		return false
	for letter in prefix:
		if not (letter >= "A" and letter <= "Z"):
			return false
	if number.length() != 2 or number == "00":
		return false
	for digit in number:
		if not (digit >= "0" and digit <= "9"):
			return false
	return not is_campaign_prefix(prefix)


## whether a prefix is one of the campaign chapters.
##
## the prequel chapters are P1 to P5 and the present day is 1 to 20. a prefix that
## looks like one of them is refused. a sandbox can never be mistaken for a
## section of the campaign.
static func is_campaign_prefix(prefix: String) -> bool:
	if prefix.length() == 2 and prefix.begins_with("P"):
		var prequel := int(prefix.substr(1))
		return prequel >= 1 and prequel <= 5
	if prefix.is_valid_int():
		var chapter := int(prefix)
		return chapter >= 1 and chapter <= 20
	return false


## the name a sandbox scene has, for example "ssb_01".
static func scene_name_for_id(section_id: String) -> String:
	var parts := section_id.split(".")
	if parts.size() != 2:
		return section_id
	return "s%s_%s" % [parts[0], parts[1]]


## where the scene of a sandbox lives.
static func scene_path_for_id(section_id: String) -> String:
	return SCENE_FOLDER + scene_name_for_id(section_id) + ".tscn"
