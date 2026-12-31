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
