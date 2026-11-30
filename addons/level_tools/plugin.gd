# WindShear — the level tools dock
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
## The level tools, in the editor.
##
## Buttons and a box to type in. A section scene is made from the campaign
## index, so it starts out with the right ids and the right gates. A
## sandbox scene is made from the sandbox registry, so it starts out with
## its own id and no gates. The export writes the data the game loads, and
## the check says whether the data still matches the scenes.
##
## The panel lives at the bottom of the editor, next to Output and
## Debugger, where it has the whole width of the window to itself.
##
## Everything here does the same thing as the headless run does, so a
## section that passes in the editor passes in CI.
@tool
extends EditorPlugin

## The exporter.
const Exporter := preload("res://addons/level_tools/ws_section_exporter.gd")
## The builder that makes a new section scene.
const Builder := preload("res://addons/level_tools/ws_section_builder.gd")
## The sandbox registry. The rooms that are not in the campaign.
const SandboxIndex := preload("res://addons/windshear/world/ws_sandbox_index.gd")

## The dock the tools live in.
var _dock: VBoxContainer
## Where the section id is typed.
var _section_input: LineEdit
## What the tools said last.
var _status: Label


func _enter_tree() -> void:
	_build_the_dock()


func _exit_tree() -> void:
	if _dock == null:
		return
	remove_control_from_bottom_panel(_dock)
	_dock.queue_free()
	_dock = null


## Builds the dock and puts it in the editor.
func _build_the_dock() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "LevelTools"

	var heading := Label.new()
	heading.text = "Level Tools"
	_dock.add_child(heading)

	_section_input = LineEdit.new()
	_section_input.placeholder_text = "2.01"
	_section_input.tooltip_text = "The section to make, for example 2.01."
	_dock.add_child(_section_input)

	var create := Button.new()
	create.text = "create section scene"
	create.pressed.connect(_on_create)
	_dock.add_child(create)

	var sandbox := Button.new()
	sandbox.text = "create sandbox scene"
	sandbox.tooltip_text = "Make a test room with its own id, outside the campaign grid."
	sandbox.pressed.connect(_on_create_sandbox)
	_dock.add_child(sandbox)

	var export_button := Button.new()
	export_button.text = "export sections"
	export_button.pressed.connect(_on_export)
	_dock.add_child(export_button)

	var index_button := Button.new()
	index_button.text = "update the index"
	index_button.tooltip_text = "Write the name, the difficulty and the par time of the section into the campaign index, or into the sandbox registry, so a rename in the Inspector does not need a text editor."
	index_button.pressed.connect(_on_update_index)
	_dock.add_child(index_button)

	var check := Button.new()
	check.text = "check sections"
	check.pressed.connect(_on_check)
	_dock.add_child(check)

	_status = Label.new()
	_status.text = ""
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dock.add_child(_status)

	add_control_to_bottom_panel(_dock, "Level Tools")
	_show_the_panel.call_deferred()


## Opens the panel with the tools in it.
##
## The panel is a tab next to Output and Debugger, and a narrow window
## hides that tab behind an overflow arrow. Opening the panel means the
## tools are the first thing on the screen and nobody has to hunt for them.
func _show_the_panel() -> void:
	if _dock == null:
		return
	make_bottom_panel_item_visible(_dock)


## Makes the section scene, or opens it when it is already there.
func _on_create() -> void:
	var section_id := _section_input.text.strip_edges()
	if section_id.is_empty():
		_set_status("type a section id first, like 2.01")
		return

	var index := _read_json(Exporter.INDEX_PATH)
	var wanted := ""
	var entry: Dictionary = {}
	for section in index.get("sections", []):
		if str(section.get("id", "")) == section_id:
			wanted = str(section.get("scene_path", ""))
			entry = section
			break
	if wanted.is_empty():
		_set_status("the campaign index has no section called %s" % section_id)
		return

	if ResourceLoader.exists(wanted):
		EditorInterface.open_scene_from_path(wanted)
		_set_status("opened %s" % wanted)
		return

	if not _write_a_starter_scene(section_id, wanted, entry):
		return

	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(wanted)
	_set_status("made %s" % wanted)


## Writes a section scene with the ids and the gates the data expects.
func _write_a_starter_scene(section_id: String, scene_path: String,
		entry: Dictionary) -> bool:
	var builder := Builder.new()
	if not builder.build(section_id, scene_path, entry):
		if builder.last_problem.is_empty():
			_set_status("the section scene could not be written")
		else:
			_set_status(builder.last_problem)
		return false
	return true


## Makes a sandbox scene, or opens it when it is already there.
##
## A sandbox is a test room with its own id. It is not part of the
## campaign, so it goes into the sandbox registry and its own folder.
func _on_create_sandbox() -> void:
	var sandbox_id := _section_input.text.strip_edges()
	if sandbox_id.is_empty():
		_set_status("type a sandbox id first, like SB.01")
		return
	if not SandboxIndex.is_allowed_id(sandbox_id):
		_set_status("%s is not a sandbox id, use something like SB.01" % sandbox_id)
		return

	var registry := SandboxIndex.new()
	registry.read()

	var wanted := registry.scene_path(sandbox_id)
	if wanted.is_empty():
		if not registry.add(sandbox_id, "Sandbox %s" % sandbox_id):
			_set_status("the sandbox registry could not be written")
			return
		registry.read()
		wanted = registry.scene_path(sandbox_id)

	if ResourceLoader.exists(wanted):
		EditorInterface.open_scene_from_path(wanted)
		_set_status("opened %s" % wanted)
		return

	if not _write_a_starter_scene(sandbox_id, wanted, registry.entry(sandbox_id)):
		return

	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(wanted)
	_set_status("made %s" % wanted)


## The gates the schedule has for a section.
func _scheduled_gate_ids(section_id: String) -> PackedStringArray:
	var builder := Builder.new()
	return builder.scheduled_gate_ids(section_id)


## Writes the section data.
func _on_export() -> void:
	var exporter := Exporter.new()
	if exporter.write_all():
		EditorInterface.get_resource_filesystem().scan()
		_set_status("the section data was exported")
		return
	_set_status(_problem_text(exporter.problems))


## Writes the name, the difficulty and the par time of a section into the
## campaign index, or into the sandbox registry.
##
## The index is a JSON file and the designer should never have to open a
## text editor to rename a section. The scene is the source, so the scene
## wins and the index is brought into line.
func _on_update_index() -> void:
	var section_id := _section_input.text.strip_edges()
	if section_id.is_empty():
		_set_status("type a section id first, like 2.01")
		return

	var wanted := ""
	if SandboxIndex.is_allowed_id(section_id):
		var registry := SandboxIndex.new()
		registry.read()
		wanted = registry.scene_path(section_id)
		if wanted.is_empty():
			_set_status("the sandbox registry has no sandbox called %s" % section_id)
			return
	else:
		var index := _read_json(Exporter.INDEX_PATH)
		for section in index.get("sections", []):
			if str(section.get("id", "")) == section_id:
				wanted = str(section.get("scene_path", ""))
				break
		if wanted.is_empty():
			_set_status("the campaign index has no section called %s" % section_id)
			return
	if not ResourceLoader.exists(wanted):
		_set_status("there is no scene for %s yet" % section_id)
		return

	var exporter := Exporter.new()
	if not exporter.update_index(wanted, section_id):
		_set_status(_problem_text(exporter.problems))
		return
	EditorInterface.get_resource_filesystem().scan()
	_set_status("the index now says what %s says" % section_id)


## Checks the section data against the scenes.
func _on_check() -> void:
	var exporter := Exporter.new()
	if exporter.check_all():
		_set_status("the section data matches the scenes")
		return
	_set_status(_problem_text(exporter.problems))


## Says what happened in the dock.
func _set_status(message: String) -> void:
	_status.text = message
	print("level tools: %s" % message)


## The problems as one piece of text.
func _problem_text(problems: PackedStringArray) -> String:
	if problems.is_empty():
		return "something went wrong and nothing said why"
	var lines := PackedStringArray()
	for problem in problems:
		lines.append("problem: %s" % problem)
	return "\n".join(lines)


## Reads a JSON file into a dictionary.
func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
