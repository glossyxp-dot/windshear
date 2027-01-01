# WindShear — saved-map homepage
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
## the saved-map home screen. every map the creator made is a scene in
## user://windshear_cloud_maps; click one to open it again or rename/delete it.
extends Control

const StudioTheme := preload("res://studio/studio_theme.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
const CLOUD_DIR := "user://windshear_cloud_maps"

var _theme: Theme
var _list: ItemList
var _name_edit: LineEdit
var _paths: Array = []


func _ready() -> void:
	_theme = StudioTheme.build()
	theme = _theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.025, 0.032, 0.045)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	StudioWidgets.add_workspace_bar(self, "Map")
	# the home screen has no splash, so consume a transition marker left over
	# from opening it; it must not swallow the next tool's splash.
	StudioWidgets.wants_splash()
	_build_ui()
	_refresh_list()


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.theme = _theme
	panel.anchor_left = 0.24
	panel.anchor_right = 0.76
	panel.anchor_top = 0.16
	panel.anchor_bottom = 0.86
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var title := Label.new()
	title.text = "WINDSHEAR MAPS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(title)
	var sub := Label.new()
	sub.text = "your autosaved maps"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 7)
	sub.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88))
	column.add_child(sub)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 8)
	_list.item_selected.connect(_on_map_selected)
	_list.item_activated.connect(_on_map_activated)
	column.add_child(_list)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "map name"
	_name_edit.add_theme_font_size_override("font_size", 7)
	column.add_child(_name_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	column.add_child(row)
	var open_button := _button("open")
	open_button.pressed.connect(_open_selected)
	row.add_child(open_button)
	var play_button := _button("play")
	play_button.tooltip_text = "open the map straight in the Play workspace"
	play_button.pressed.connect(_play_selected)
	row.add_child(play_button)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 2)
	column.add_child(action_row)
	var rename_button := _button("rename")
	rename_button.pressed.connect(_rename_selected)
	action_row.add_child(rename_button)
	var duplicate_button := _button("duplicate")
	duplicate_button.pressed.connect(_duplicate_selected)
	action_row.add_child(duplicate_button)
	var delete_button := _button("delete")
	delete_button.pressed.connect(_delete_selected)
	action_row.add_child(delete_button)
	var new_button := _button("new map")
	new_button.pressed.connect(_new_map)
	column.add_child(new_button)


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 7)
	return button


func _refresh_list(select_name: String = "") -> void:
	_list.clear()
	_paths.clear()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CLOUD_DIR))
	var dir := DirAccess.open(CLOUD_DIR)
	if dir == null:
		return
	var names: Array = []
	for raw in dir.get_files():
		var file_name := str(raw)
		if file_name.ends_with(".tscn"):
			names.append(file_name)
	names.sort()
	var select_index := -1
	for file_name in names:
		_paths.append(CLOUD_DIR.path_join(str(file_name)))
		_list.add_item(str(file_name).get_basename())
		if str(file_name).get_basename() == select_name:
			select_index = _list.item_count - 1
	if select_index >= 0:
		_list.select(select_index)
		_name_edit.text = select_name


func _selected_index() -> int:
	if _list == null:
		return -1
	return _list.get_selected_items()[0] if _list.get_selected_items().size() > 0 else -1


func _on_map_selected(index: int) -> void:
	if index >= 0 and index < _paths.size():
		_name_edit.text = str(_paths[index]).get_file().get_basename()


func _on_map_activated(index: int) -> void:
	_on_map_selected(index)
	_open_selected()


func _open_selected() -> void:
	var index := _selected_index()
	if index < 0 or index >= _paths.size():
		return
	Engine.set_meta("ws_open_map", str(_paths[index]))
	StudioWidgets.skip_next_splash()
	get_tree().change_scene_to_file("res://studio/map_editor.tscn")


## jumps straight from the homepage into the Play workspace on this map.
func _play_selected() -> void:
	var index := _selected_index()
	if index < 0 or index >= _paths.size():
		return
	Engine.set_meta("ws_play_map", str(_paths[index]))
	StudioWidgets.skip_next_splash()
	get_tree().change_scene_to_file("res://studio/studio.tscn")


## copies the selected map to a fresh name so a design can branch safely.
func _duplicate_selected() -> void:
	var index := _selected_index()
	if index < 0 or index >= _paths.size():
		return
	var old_path := str(_paths[index])
	var base_name := old_path.get_file().get_basename()
	var new_name := base_name + "_copy"
	var suffix := 2
	while FileAccess.file_exists(
			ProjectSettings.globalize_path(CLOUD_DIR.path_join(new_name + ".tscn"))):
		new_name = "%s_copy%d" % [base_name, suffix]
		suffix += 1
	var new_path := CLOUD_DIR.path_join(new_name + ".tscn")
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(old_path),
			ProjectSettings.globalize_path(new_path)) != OK:
		return
	_refresh_list(new_name)


func _rename_selected() -> void:
	var index := _selected_index()
	if index < 0 or index >= _paths.size() or _name_edit.text.strip_edges().is_empty():
		return
	var new_name := _name_edit.text.strip_edges().validate_filename()
	if new_name.is_empty():
		return
	var old_path := str(_paths[index])
	var new_path := CLOUD_DIR.path_join(new_name + ".tscn")
	if old_path == new_path:
		return
	if FileAccess.file_exists(ProjectSettings.globalize_path(new_path)):
		return
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(old_path),
			ProjectSettings.globalize_path(new_path)) == OK:
		_name_edit.text = new_name
		_refresh_list(new_name)


func _delete_selected() -> void:
	var index := _selected_index()
	if index < 0 or index >= _paths.size():
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(_paths[index])))
	_name_edit.text = ""
	_refresh_list()


func _new_map() -> void:
	if Engine.has_meta("ws_open_map"):
		Engine.remove_meta("ws_open_map")
	StudioWidgets.skip_next_splash()
	get_tree().change_scene_to_file("res://studio/map_editor.tscn")
