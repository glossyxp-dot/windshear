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
## The sandbox rooms: the test rigs outside the campaign.
##
## The campaign is a fixed grid of twenty-five chapters of twelve sections,
## and that grid is canon. A sandbox is not part of it. A sandbox is a room
## the designer builds to try the movement out, so it lives in its own
## registry, with its own ids and its own folder.
##
## A sandbox id is `PREFIX.NN`, where the prefix is capital letters and the
## number is two digits. The prefix may not be a campaign chapter, because a
## sandbox and a campaign section must never share an id. `SB.01` is a
## sandbox. `P1.01` is not.
extends RefCounted
class_name WSSandboxIndex

## Where the registry lives.
const INDEX_PATH := "res://data/sandboxes/index.json"

## Where the sandbox scenes live.
const SCENE_FOLDER := "res://data/sandboxes/"

## The schema the registry carries, so a reader knows what it is.
const SCHEMA := "windshear.sandbox-index.v1"

## Where the registry is read from. A test points this somewhere else.
var index_path := INDEX_PATH

## The parsed registry.
var _registry: Dictionary = {}

## Every sandbox id, in registry order.
var _order: PackedStringArray = PackedStringArray()

## The registry entries, by id.
var _entries: Dictionary = {}


## Reads the registry from disk.
##
## A registry that is not there is not a failure. There are no sandboxes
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
	# JSON gives every number back as a float. A frame is a frame and a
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


## Every sandbox id, in registry order.
func ids() -> PackedStringArray:
	return _order


## Whether the registry has a sandbox with that id.
func has(sandbox_id: String) -> bool:
	return _entries.has(sandbox_id)


## What the registry says about a sandbox.
##
## An empty dictionary means the registry has no sandbox with that id.
func entry(sandbox_id: String) -> Dictionary:
	return _entries.get(sandbox_id, {})


## Where the scene of a sandbox lives.
func scene_path(sandbox_id: String) -> String:
	return str(entry(sandbox_id).get("scene_path", ""))


## Puts a sandbox in the registry and writes it.
##
## A sandbox that is already there is left alone, so a button in a dock
## cannot throw a room away.
##
## Returns false when the id is not a sandbox id, when the sandbox is
## already there, or when the file could not be written.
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


## Writes what the scene says back into the registry.
##
## The scene is the source of truth for the name, so the registry is brought
## into line with it.
##
## Returns false when the registry has no such sandbox or when the file
## could not be written.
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


## Writes the registry to disk.
##
## The keys are sorted, so the same registry always gives the same bytes.
func write() -> bool:
	var file := FileAccess.open(index_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_registry, "\t") + "\n")
	file.close()
	return true


## A registry with nothing in it.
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


## Whether an id may be a sandbox id.
##
## The shape is `PREFIX.NN`: capital letters and two digits. The prefix may
## not be a campaign chapter, because a sandbox and a campaign section must
## never share an id.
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


## Whether a prefix is one of the campaign chapters.
##
## The prequel chapters are P1 to P5 and the present day is 1 to 20. A
## prefix that looks like one of them is refused, so a sandbox can never be
## mistaken for a section of the campaign.
static func is_campaign_prefix(prefix: String) -> bool:
	if prefix.length() == 2 and prefix.begins_with("P"):
		var prequel := int(prefix.substr(1))
		return prequel >= 1 and prequel <= 5
	if prefix.is_valid_int():
		var chapter := int(prefix)
		return chapter >= 1 and chapter <= 20
	return false


## The name a sandbox scene has, for example "sSB_01".
static func scene_name_for_id(section_id: String) -> String:
	var parts := section_id.split(".")
	if parts.size() != 2:
		return section_id
	return "s%s_%s" % [parts[0], parts[1]]


## Where the scene of a sandbox lives.
static func scene_path_for_id(section_id: String) -> String:
	return SCENE_FOLDER + scene_name_for_id(section_id) + ".tscn"
