# WindShear — a conversation shown one line at a time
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
## a dialog is a conversation played out one line at a time. you write the
## lines by hand, each one something a speaker says or simply narrates, and the
## dialog shows them in order at the foot of the screen. a signal opens it, the
## reader moves it forward with another signal or it moves itself on a timer,
## and when the last line is read it announces its end so the map can carry on.
## a shopkeeper, a quest giver and a tutorial are all built from this one piece.
## nothing is preset; the lines, the pacing and the signals are set by hand.
##
## each line is written on its own line of text. put a name and a colon in
## front to give it a speaker, like this:
## [code]Elder: The tower is sealed.
## only a key held by the keeper can open it.
## [/code]
##
## like the rest of the studio's logic, a dialog only speaks while the play tool
## says a map is live, so editing a map never starts a conversation. it sits on
## the map like any other piece so you can place it, though its words draw on a
## canvas above the world wherever it stands.
@tool
extends Node3D
class_name WSKitDialog

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach it.
const GROUP := "ws_behavior"
## the canvas layer the conversation draws on, above the world and the HUD.
const UI_LAYER := 65
## how tall the conversation box is, in pixels.
const BOX_HEIGHT := 120.0

## the lines of the conversation, one per line, optionally "Speaker: words".
@export_multiline var lines_text := "":
	set(value):
		lines_text = value
		_parse()
## a signal that opens the conversation.
@export var start_signal := "":
	set(value):
		start_signal = value
## a signal that moves the conversation to its next line.
@export var advance_signal := "":
	set(value):
		advance_signal = value
## a signal broadcast when the last line has been read.
@export var end_signal := "":
	set(value):
		end_signal = value
## seconds each line waits before moving on by itself. zero waits for a signal.
@export var auto_advance := 0.0:
	set(value):
		auto_advance = maxf(value, 0.0)
## the size of the conversation text, in points.
@export_range(8, 64, 1) var font_size := 20:
	set(value):
		font_size = value
		_refresh_style()
## the colour of the conversation text.
@export var text_color := Color(0.95, 0.95, 0.95, 1.0):
	set(value):
		text_color = value
		_refresh_style()
## the colour of a speaker's name.
@export var speaker_color := Color(1.0, 0.85, 0.4, 1.0):
	set(value):
		speaker_color = value
		_refresh_style()

var _lines: Array = []
var _index := -1
var _showing := false
var _line_timer := 0.0
var _layer: CanvasLayer
var _panel: Panel
var _label: Label


func _ready() -> void:
	add_to_group(GROUP)
	_parse()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not _showing or auto_advance <= 0.0:
		return
	_line_timer += delta
	if _line_timer >= auto_advance:
		_line_timer = 0.0
		advance()


## called by the signal bus; a signal opens the conversation or moves it on.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not start_signal.is_empty() and signal_name == start_signal:
		start()
	elif not advance_signal.is_empty() and signal_name == advance_signal:
		advance()


## true while a conversation is on screen.
func is_showing() -> bool:
	return _showing


## the text of the line on screen right now, empty when the dialog is closed.
func current_text() -> String:
	if not _showing or _index < 0 or _index >= _lines.size():
		return ""
	return _display_text(_lines[_index])


## the number of lines parsed from the text.
func line_count() -> int:
	return _lines.size()


## opens the conversation at its first line.
func start() -> void:
	_parse()
	if _lines.is_empty():
		return
	_index = 0
	_showing = true
	_line_timer = 0.0
	_build_ui()
	_show_line()


## moves to the next line, or closes the conversation after the last one.
func advance() -> void:
	if not _showing:
		return
	_index += 1
	_line_timer = 0.0
	if _index >= _lines.size():
		_close()
	else:
		_show_line()


## turns the lines text into a list of speaker and words pairs.
func _parse() -> void:
	_lines.clear()
	for raw_line in lines_text.split("\n"):
		var line := str(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var speaker := ""
		var words := line
		var colon := line.find(": ")
		if colon > 0:
			speaker = line.substr(0, colon).strip_edges()
			words = line.substr(colon + 2).strip_edges()
		_lines.append({"speaker": speaker, "words": words})


## how a line reads on screen: the speaker's name, then their words.
func _display_text(line: Dictionary) -> String:
	var speaker := str(line.get("speaker", ""))
	var words := str(line.get("words", ""))
	if speaker.is_empty():
		return words
	return speaker + ": " + words


## writes the current line onto the conversation box.
func _show_line() -> void:
	_refresh_style()
	if _label != null:
		_label.text = current_text()


## builds the conversation box the first time it is needed.
func _build_ui() -> void:
	if Engine.is_editor_hint():
		return
	if _layer != null and is_instance_valid(_layer):
		return
	_layer = CanvasLayer.new()
	_layer.name = "DialogLayer"
	_layer.layer = UI_LAYER
	add_child(_layer)
	_panel = Panel.new()
	_panel.name = "DialogBox"
	var panel_material := StyleBoxFlat.new()
	panel_material.bg_color = Color(0.05, 0.05, 0.08, 0.85)
	_panel.add_theme_stylebox_override("panel", panel_material)
	_layer.add_child(_panel)
	_label = Label.new()
	_label.name = "DialogText"
	_panel.add_child(_label)
	_place()


## lays the conversation box across the foot of the screen.
func _place() -> void:
	if _panel == null:
		return
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE, false)
	_panel.offset_top = -BOX_HEIGHT
	_panel.offset_bottom = 0.0
	if _label == null:
		return
	_label.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	_label.offset_left = 24.0
	_label.offset_right = -24.0
	_label.offset_top = 12.0
	_label.offset_bottom = -12.0
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## keeps the text style in step with the chosen size and colours.
func _refresh_style() -> void:
	if _label == null:
		return
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", text_color)


## closes the conversation and announces its end.
func _close() -> void:
	_showing = false
	_index = -1
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	_panel = null
	_label = null
	if not end_signal.is_empty():
		_broadcast(end_signal)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)