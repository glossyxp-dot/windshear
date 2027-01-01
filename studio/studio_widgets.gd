# WindShear — shared studio widgets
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
## shared controls for every WindShear tool: scrub fields, colour buttons and
## searchable dropdowns. they keep the beveled studio theme and stay small
## enough to fit the centre panel.
extends RefCounted
class_name StudioWidgets

const StudioTheme := preload("res://studio/studio_theme.gd")

## a plain day gradient sky, built in code. every tool uses it as its fallback
## light so a viewport is always lit and skied, even in a project that has none
## of the WindShear art files.
static func procedural_day_environment() -> Environment:
	var fresh := Environment.new()
	fresh.background_mode = Environment.BG_SKY
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color(0.38, 0.56, 0.75)
	gradient.sky_horizon_color = Color(0.78, 0.82, 0.86)
	gradient.ground_bottom_color = Color(0.16, 0.18, 0.2)
	gradient.ground_horizon_color = Color(0.5, 0.54, 0.58)
	var sky := Sky.new()
	sky.sky_material = gradient
	fresh.sky = sky
	fresh.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fresh.ambient_light_color = Color(0.72, 0.8, 0.92)
	fresh.ambient_light_energy = 0.35
	return fresh


## returns a private daylight environment for a tool's preview. it prefers the
## given project file when that file is really present, and otherwise falls back
## to the procedural day sky, so no tool depends on WindShear's art to draw.
static func day_environment(preferred_path: String) -> Environment:
	if not preferred_path.is_empty() and ResourceLoader.exists(preferred_path):
		var shared := load(preferred_path) as Environment
		if shared != null:
			var copy := shared.duplicate() as Environment
			if copy != null:
				copy.fog_enabled = false
				return copy
	return procedural_day_environment()


## makes a numeric LineEdit with the studio look.
static func number_field(value: float, step: float = 0.1) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = "%.2f" % value
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_size_override("font_size", 7)
	edit.set_meta("ws_step", maxf(step, 0.0001))
	return edit


## makes a colour picker that matches the panel theme.
static func color_picker(color: Color) -> ColorPickerButton:
	var button := ColorPickerButton.new()
	button.color = color
	button.custom_minimum_size = Vector2(32.0, 14.0)
	button.edit_alpha = true
	button.add_theme_font_size_override("font_size", 7)
	return button


## makes a searchable dropdown: a filter field above a compact OptionButton.
## the returned dictionary carries both controls so callers can refresh items.
static func searchable_option(items: Array) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	var search := LineEdit.new()
	search.placeholder_text = "search..."
	search.add_theme_font_size_override("font_size", 7)
	box.add_child(search)
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.add_theme_font_size_override("font_size", 7)
	for item in items:
		option.add_item(str(item))
	box.add_child(option)
	var all_items: Array = items.duplicate()
	search.text_changed.connect(func(text: String) -> void:
		var needle := text.strip_edges().to_lower()
		option.clear()
		for item in all_items:
			if needle.is_empty() or str(item).to_lower().contains(needle):
				option.add_item(str(item))
		if option.item_count > 0:
			option.select(0))
	return {"box": box, "search": search, "option": option, "items": all_items}


## adds mouse-wheel scrubbing to a numeric field. holding Shift moves ten
## times faster, Ctrl ten times slower.
static func bind_scrub(edit: LineEdit) -> void:
	if edit == null:
		return
	var step := float(edit.get_meta("ws_step", 0.1))
	edit.gui_input.connect(func(event: InputEvent) -> void:
		var wheel := event as InputEventMouseButton
		if wheel == null or not wheel.pressed:
			return
		if wheel.button_index != MOUSE_BUTTON_WHEEL_UP \
				and wheel.button_index != MOUSE_BUTTON_WHEEL_DOWN:
			return
		var value := float(edit.text) if edit.text.is_valid_float() else 0.0
		var delta_step := step
		if Input.is_key_pressed(KEY_SHIFT):
			delta_step *= 10.0
		elif Input.is_key_pressed(KEY_CTRL):
			delta_step *= 0.1
		if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			delta_step = -delta_step
		edit.text = "%.2f" % (value + delta_step)
		edit.text_changed.emit(edit.text)
		edit.accept_event())


## marks the next workspace switch as a transition inside the studio, so the
## destination skips the startup splash card.
static func skip_next_splash() -> void:
	Engine.set_meta("ws_skip_splash", true)


## true when the opening workspace should show the startup splash card.
##
## reads and clears the transition marker so it applies to exactly one scene.
static func wants_splash() -> bool:
	if Engine.has_meta("ws_skip_splash"):
		Engine.remove_meta("ws_skip_splash")
		return false
	return true


## adds the shared top-left workspace bar to any tool. clicking a mode swaps
## to that tool's scene, keeping the same visual language everywhere.
static func add_workspace_bar(root: Node, current: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "WorkspaceBar"
	layer.layer = 2000
	root.add_child(layer)
	var panel := PanelContainer.new()
	panel.theme = StudioTheme.build()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = Vector2(4.0, 4.0)
	layer.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	panel.add_child(row)
	var destinations := [
		["Map", "res://studio/map_home.tscn"],
		["Play", "res://studio/studio.tscn"],
		["Character", "res://studio/character_editor.tscn"],
		["Skybox", "res://studio/skybox_creator.tscn"],
		["Actors", "res://studio/actor_creator.tscn"],
	]
	for item in destinations:
		var button := Button.new()
		button.text = str(item[0])
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0.0, 14.0)
		button.add_theme_font_size_override("font_size", 7)
		button.disabled = str(item[0]).to_lower() == current.to_lower()
		var target := str(item[1])
		button.pressed.connect(func() -> void:
			if root.is_inside_tree():
				skip_next_splash()
				root.get_tree().change_scene_to_file(target))
		row.add_child(button)
	return layer


## explores a directory for files with the given extensions and returns their
## paths sorted alphabetically.
static func scan_files(directory: String, extensions: PackedStringArray) -> PackedStringArray:
	var found := PackedStringArray()
	var dir := DirAccess.open(directory)
	if dir == null:
		return found
	for raw in dir.get_files():
		var file_name := str(raw)
		if extensions.has(file_name.get_extension().to_lower()):
			found.append(directory.path_join(file_name))
	found.sort()
	return found
