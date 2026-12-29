# WindShear — the studio: the movement sandbox with a speed HUD and live knobs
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
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the studio view. it is the first-person view pointed at the sandbox SB.01,
## with three things added on top:
##
## [br]- a readout of the current speed and the peak since the last reset;
## [br]- a movement panel built from the WsTweak table, live on the next frame;
## [br]- `P` for the panel, `R` back to the start checkpoint.
##
## the movement numbers on a fresh start are the documented ones. a saved
## profile is loaded from the user data folder when the studio opens, and a
## number is never canon until it is written into the code and the spec.
extends "res://world/fps/fps_view.gd"

## the speed meter.
const SpeedMeter := preload("res://addons/windshear/movement/speed_meter.gd")
## the movement numbers table.
const Tweak := preload("res://addons/windshear/core/ws_tweak.gd")
## the movement controller, for the wall-jump chain readout.
const PlayerController := preload("res://addons/windshear/movement/lancer_controller.gd")

## the width of the movement panel, in the 480 by 270 buffer.
const PANEL_WIDTH := 250.0
## the width of the knob name column.
const KNOB_LABEL_WIDTH := 74.0
## the width of the knob value column.
const KNOB_VALUE_WIDTH := 64.0
## the font size of the panel rows.
const PANEL_FONT := 8
## the font size of the HUD readout.
const HUD_FONT := 8

var _meter := SpeedMeter.new()
var _tweak: Tweak
var _speed_label: Label
var _info_label: Label
var _panel: PanelContainer
var _panel_open := false
var _status_label: Label
var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}


func _ready() -> void:
	_tweak = get_node_or_null("/root/WsTweak") as Tweak
	super._ready()
	respawned.connect(_on_respawned)
	_build_hud()
	_build_panel()
	_load_saved_profile()
	_apply_camera()
	_refresh_hud()


func _on_respawned() -> void:
	_meter.reset()
	_refresh_hud()


func _physics_process(_delta: float) -> void:
	_meter.sample(_player.velocity)
	_refresh_hud()


## updates the speed readout.
func _refresh_hud() -> void:
	if _speed_label == null:
		return
	var player := _player as PlayerController
	_speed_label.text = "speed %.1f m/s   peak %.1f m/s   wall chain %d/%d" % [
		_meter.current, _meter.peak,
		player.wall_kiss_count if player != null else 0,
		player.wall_kiss_cap if player != null else 0]


## the two labels at the top left and the hint along the bottom.
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StudioHUD"
	add_child(layer)

	var root := Control.new()
	root.name = "Readout"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_info_label = _make_label("SB.01   The Movement Room", 9)
	_info_label.position = Vector2(4.0, 2.0)
	root.add_child(_info_label)

	_speed_label = _make_label("", HUD_FONT)
	_speed_label.position = Vector2(4.0, 14.0)
	root.add_child(_speed_label)

	var hint := _make_label(
		"WASD move  Ctrl slide  Space jump  R reset  P movement panel  Esc mouse",
		HUD_FONT)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 4.0
	hint.offset_top = -13.0
	hint.offset_right = 476.0
	hint.offset_bottom = -1.0
	root.add_child(hint)


## a label with the small HUD look: white text, black outline, no mouse.
func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## the movement panel. hidden until `P` is pressed.
func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StudioPanelLayer"
	layer.layer = 2
	add_child(layer)

	_panel = PanelContainer.new()
	_panel.name = "MovementPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.10, 0.94)
	style.border_color = Color(0.35, 0.55, 0.80, 0.85)
	style.border_width_left = 1
	style.set_content_margin_all(4.0)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -PANEL_WIDTH
	_panel.offset_right = 0.0
	_panel.visible = false
	layer.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _make_label("movement", 10)
	title.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_button := _make_panel_button("close")
	close_button.pressed.connect(_on_close_pressed)
	top.add_child(close_button)

	if _tweak != null:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)

		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 1)
		scroll.add_child(rows)

		for group_name in Tweak.GROUPS:
			var heading := _make_label(str(group_name).to_upper(), PANEL_FONT)
			heading.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
			rows.add_child(heading)
			for key in Tweak.TUNABLES.keys():
				var entry: Dictionary = Tweak.TUNABLES[key]
				if str(entry.get("group", "")) != str(group_name):
					continue
				rows.add_child(_make_knob_row(str(key), entry))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	column.add_child(buttons)
	var reset_button := _make_panel_button("reset all")
	reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_button.pressed.connect(_on_reset_all)
	buttons.add_child(reset_button)
	var save_button := _make_panel_button("save")
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_button.pressed.connect(_on_save)
	buttons.add_child(save_button)
	var load_button := _make_panel_button("load")
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(_on_load)
	buttons.add_child(load_button)

	_status_label = _make_label("", PANEL_FONT)
	_status_label.add_theme_color_override("font_color", Color(0.7, 0.76, 0.84))
	column.add_child(_status_label)


func _make_panel_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", PANEL_FONT)
	return button


## one knob: name, slider, value, and a small reset button.
func _make_knob_row(key: String, entry: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var name_label := _make_label(str(entry.get("label", key)), PANEL_FONT)
	name_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	name_label.clip_text = true
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = float(entry.get("min", 0.0))
	slider.max_value = float(entry.get("max", 1.0))
	slider.step = float(entry.get("step", 0.01))
	slider.value = _tweak.value(key)
	slider.custom_minimum_size = Vector2(60.0, 0.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_on_knob_changed.bind(key))
	row.add_child(slider)
	_sliders[key] = slider

	var value_label := _make_label("", PANEL_FONT)
	value_label.custom_minimum_size = Vector2(KNOB_VALUE_WIDTH, 0.0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	_value_labels[key] = value_label
	_refresh_one(key)

	var reset_button := _make_panel_button("x")
	reset_button.tooltip_text = "reset to the documented number"
	reset_button.pressed.connect(_on_knob_reset.bind(key))
	row.add_child(reset_button)

	return row


## the text beside a knob, with its unit.
func _format_value(_key: String, entry: Dictionary, value: float) -> String:
	var number_text := ""
	if bool(entry.get("integer", false)):
		number_text = "%d" % int(round(value))
	elif float(entry.get("step", 0.01)) < 0.01:
		number_text = "%.4f" % value
	else:
		number_text = "%.2f" % value
	return "%s %s" % [number_text, str(entry.get("unit", ""))]


## repaints the value of one knob. a changed number turns amber.
func _refresh_one(key: String) -> void:
	if _tweak == null:
		return
	var entry: Dictionary = Tweak.TUNABLES[key]
	var label: Label = _value_labels.get(key)
	if label == null:
		return
	var value := _tweak.value(key)
	label.text = _format_value(key, entry, value)
	if _tweak.is_overridden(key):
		label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.40))
	else:
		label.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))


## pulls every slider back to the value the tweak table holds.
func _sync_sliders() -> void:
	if _tweak == null:
		return
	for key in _sliders.keys():
		var slider: HSlider = _sliders[key]
		slider.set_value_no_signal(_tweak.value(str(key)))
		_refresh_one(str(key))


func _refresh_status(message: String = "") -> void:
	if _status_label == null or _tweak == null:
		return
	if not message.is_empty():
		_status_label.text = message
		return
	var changed := _tweak.overrides.size()
	if changed == 0:
		_status_label.text = "documented numbers"
	else:
		_status_label.text = "%d changed, P closes" % changed


func _load_saved_profile() -> void:
	if _tweak == null:
		return
	if _tweak.load_profile():
		_sync_sliders()
		_refresh_status("loaded the saved profile")
	else:
		_refresh_status()


## pushes the camera overrides onto the view.
func _apply_camera() -> void:
	if _tweak == null:
		return
	if _camera != null:
		_camera.fov = _tweak.value("camera_base_fov")
	if _head != null:
		_head.position.y = _tweak.value("camera_eye_height") - _feet_to_origin()


func _on_knob_changed(value: float, key: String) -> void:
	if _tweak == null:
		return
	_tweak.set_override(key, value)
	_refresh_one(key)
	if key.begins_with("camera_"):
		_apply_camera()
	_refresh_status()


func _on_knob_reset(key: String) -> void:
	if _tweak == null:
		return
	_tweak.clear_override(key)
	var entry: Dictionary = Tweak.TUNABLES[key]
	var slider: HSlider = _sliders[key]
	slider.set_value_no_signal(float(entry.get("default", 0.0)))
	_refresh_one(key)
	if key.begins_with("camera_"):
		_apply_camera()
	_refresh_status()


func _on_reset_all() -> void:
	if _tweak == null:
		return
	_tweak.clear_all()
	_sync_sliders()
	_apply_camera()
	_refresh_status()


func _on_save() -> void:
	if _tweak == null:
		return
	if _tweak.save_profile():
		_refresh_status("saved to %s" % Tweak.PROFILE_PATH)
	else:
		_refresh_status("could not save the profile")


func _on_load() -> void:
	if _tweak == null:
		return
	if _tweak.load_profile():
		_sync_sliders()
		_apply_camera()
		_refresh_status("loaded the saved profile")
	else:
		_refresh_status("there is no saved profile yet")


func _on_close_pressed() -> void:
	_set_panel_open(false)


## opens or closes the movement panel. the mouse is handed back while it is up.
func _set_panel_open(open: bool) -> void:
	if _panel == null:
		return
	_panel_open = open
	_panel.visible = open
	_head.set("look_enabled", not open)
	if open:
		_release_mouse()
	else:
		_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _panel_open:
			_set_panel_open(false)
		else:
			_release_mouse()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("reset_to_checkpoint"):
		respawn_at_start()
		get_viewport().set_input_as_handled()
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo \
			and key_event.physical_keycode == KEY_P:
		_set_panel_open(not _panel_open)
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and not _panel_open:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse()
