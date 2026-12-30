# WindShear — the studio: the movement sandbox with a speed HUD and live knobs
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
## the studio view. it is the first-person view pointed at the sandbox SB.01,
## with three things added on top:
##
## [br]- a readout of the current speed and the peak since the last reset;
## [br]- a movement panel built from the WsTweak table, live on the next frame;
## [br]- `P` for the panel, `R` back to the start checkpoint.
##
## the look is the beveled grey kit from the UI reference sheet: the HUD sits
## in a tabbed beveled panel with a glossy green speed bar, and the movement
## panel is a row of tabs over the same panel with steel knob sliders.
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
## the beveled grey theme from the UI reference sheet.
const StudioTheme := preload("res://studio/studio_theme.gd")

## the width of the movement panel, in the 480 by 270 buffer.
const PANEL_WIDTH := 240.0
## the width of the speed HUD panel.
const HUD_WIDTH := 180.0
## the width of the knob name column.
const KNOB_LABEL_WIDTH := 58.0
## the width of the knob value field.
const KNOB_VALUE_WIDTH := 70.0
## the font size of the panel rows.
const PANEL_FONT := 8
## the font size of the HUD readout.
const HUD_FONT := 8
## the font size of the small stats and hint text.
const STAT_FONT := 7
## the height of the speed bar.
const SPEED_BAR_HEIGHT := 18.0
## the height of a tab, in buffer pixels.
const TAB_HEIGHT := 20.0
## the height of a panel button.
const BUTTON_HEIGHT := 18.0
## the height of a knob value field.
const FIELD_HEIGHT := 21.0

var _theme: Theme
var _meter := SpeedMeter.new()
var _tweak: Tweak
var _speed_label: Label
var _stats_label: Label
var _info_label: Label
var _speed_bar: ProgressBar
var _hud_root: Control
var _panel_root: Control
var _panel: PanelContainer
var _panel_open := false
var _scroll: ScrollContainer
var _status_label: Label
var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}
var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := ""


func _ready() -> void:
	_tweak = get_node_or_null("/root/WsTweak") as Tweak
	_theme = StudioTheme.build()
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


## updates the speed readout and the green speed bar.
func _refresh_hud() -> void:
	if _speed_label == null:
		return
	var player := _player as PlayerController
	_speed_label.text = "speed %.1f m/s" % _meter.current
	if _stats_label != null:
		_stats_label.text = "peak %.1f m/s   wall chain %d/%d" % [
			_meter.peak,
			player.wall_kiss_count if player != null else 0,
			player.wall_kiss_cap if player != null else 0]
	if _speed_bar != null and _tweak != null:
		var ceiling := maxf(_tweak.value("wall_kiss_speed_ceiling"), 1.0)
		_speed_bar.max_value = ceiling
		_speed_bar.value = _meter.current


## the top left speed panel and the hint strip along the bottom.
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StudioHUD"
	add_child(layer)

	_hud_root = Control.new()
	_hud_root.name = "Readout"
	_hud_root.theme = _theme
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud_root)
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# top left: a dark tab sitting on the beveled panel with the speed bar.
	var box := VBoxContainer.new()
	box.position = Vector2(4.0, 4.0)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(box)

	var tab := Label.new()
	tab.text = "SB.01"
	tab.theme_type_variation = ""
	tab.add_theme_stylebox_override("normal",
		_theme.get_stylebox("pressed", "StudioTab"))
	tab.add_theme_font_size_override("font_size", PANEL_FONT + 1)
	tab.add_theme_color_override("font_color", Color.WHITE)
	tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	tab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tab)

	var hud_panel := PanelContainer.new()
	hud_panel.name = "SpeedPanel"
	hud_panel.custom_minimum_size = Vector2(HUD_WIDTH, 0.0)
	hud_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hud_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.add_child(column)

	_info_label = _make_label("The Movement Room", PANEL_FONT + 1)
	column.add_child(_info_label)

	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(0.0, SPEED_BAR_HEIGHT)
	bar_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bar_holder)

	_speed_bar = ProgressBar.new()
	_speed_bar.name = "SpeedBar"
	_speed_bar.show_percentage = false
	_speed_bar.min_value = 0.0
	_speed_bar.max_value = 14.0
	_speed_bar.value = 0.0
	_speed_bar.focus_mode = Control.FOCUS_NONE
	_speed_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(_speed_bar)
	_speed_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_speed_label = _make_label("", HUD_FONT, true)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar_holder.add_child(_speed_label)
	_speed_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_stats_label = _make_label("", STAT_FONT)
	_stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_stats_label)

	# the hint strip along the bottom edge.
	var hint_panel := PanelContainer.new()
	hint_panel.name = "HintStrip"
	hint_panel.theme_type_variation = "StudioHint"
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 1.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 4.0
	hint_panel.offset_right = -4.0
	hint_panel.offset_top = -24.0
	hint_panel.offset_bottom = -4.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(hint_panel)

	var hint := _make_label(
		"WASD move   Ctrl slide   Space jump   R reset   P movement panel   Esc mouse",
		STAT_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_panel.add_child(hint)


## a label in the theme's white, optionally with a faint outline so it stays
## readable over the green speed bar.
func _make_label(text: String, font_size: int, outlined := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	if outlined:
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.55))
		label.add_theme_constant_override("outline_size", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## the movement panel. hidden until `P` is pressed.
func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StudioPanelLayer"
	layer.layer = 2
	add_child(layer)

	_panel_root = Control.new()
	_panel_root.name = "PanelRoot"
	_panel_root.theme = _theme
	_panel_root.anchor_left = 1.0
	_panel_root.anchor_right = 1.0
	_panel_root.anchor_top = 0.0
	_panel_root.anchor_bottom = 1.0
	_panel_root.offset_left = -PANEL_WIDTH
	_panel_root.offset_right = 0.0
	_panel_root.offset_top = 0.0
	_panel_root.offset_bottom = 0.0
	_panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_root.visible = false
	layer.add_child(_panel_root)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 0)
	_panel_root.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# the group tabs sit on the top edge of the panel.
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 2)
	shell.add_child(tabs)

	if Tweak.GROUPS.size() > 0:
		_active_group = str(Tweak.GROUPS[0])
	var tab_group := ButtonGroup.new()
	for group_name in Tweak.GROUPS:
		var tab := Button.new()
		tab.text = str(group_name)
		tab.theme_type_variation = "StudioTab"
		tab.toggle_mode = true
		tab.button_group = tab_group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
		tab.button_pressed = str(group_name) == _active_group
		tab.pressed.connect(_on_group_tab.bind(str(group_name)))
		tabs.add_child(tab)
		_group_tabs[str(group_name)] = tab

	_panel = PanelContainer.new()
	_panel.name = "MovementPanel"
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.visible = false
	shell.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _make_label("movement", PANEL_FONT + 1)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	var close_button := _make_panel_button("close")
	close_button.pressed.connect(_on_close_pressed)
	top.add_child(close_button)

	if _tweak != null:
		_scroll = ScrollContainer.new()
		_scroll.name = "Knobs"
		_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(_scroll)

		var rows_root := VBoxContainer.new()
		rows_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows_root.add_theme_constant_override("separation", 4)
		_scroll.add_child(rows_root)

		for group_name in Tweak.GROUPS:
			var group_rows := VBoxContainer.new()
			group_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			group_rows.add_theme_constant_override("separation", 4)
			group_rows.visible = str(group_name) == _active_group
			rows_root.add_child(group_rows)
			_group_rows[str(group_name)] = group_rows
			for key in Tweak.TUNABLES.keys():
				var entry: Dictionary = Tweak.TUNABLES[key]
				if str(entry.get("group", "")) != str(group_name):
					continue
				group_rows.add_child(_make_knob_row(str(key), entry))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 3)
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

	_status_label = _make_label("", STAT_FONT)
	_status_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	column.add_child(_status_label)


func _make_panel_button(text: String, font_size: int = PANEL_FONT) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	return button


## one knob: name, slider, value field, and a small reset box.
func _make_knob_row(key: String, entry: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)

	var name_label := _make_label(str(entry.get("label", key)), PANEL_FONT)
	name_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	name_label.clip_text = true
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = float(entry.get("min", 0.0))
	slider.max_value = float(entry.get("max", 1.0))
	slider.step = float(entry.get("step", 0.01))
	slider.value = _tweak.value(key)
	slider.custom_minimum_size = Vector2(46.0, 14.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_on_knob_changed.bind(key))
	row.add_child(slider)
	_sliders[key] = slider

	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(KNOB_VALUE_WIDTH, FIELD_HEIGHT)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(field)
	var value_label := _make_label("", 7)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.add_child(value_label)
	_value_labels[key] = value_label
	_refresh_one(key)

	var reset_button := Button.new()
	reset_button.theme_type_variation = "StudioCheck"
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.custom_minimum_size = Vector2(11.0, 11.0)
	reset_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset_button.tooltip_text = "reset to the documented number"
	reset_button.pressed.connect(_on_knob_reset.bind(key))
	row.add_child(reset_button)

	return row


## switches the panel to one group of knobs.
func _on_group_tab(group_name: String) -> void:
	_active_group = group_name
	for name in _group_rows.keys():
		(_group_rows[name] as Control).visible = str(name) == group_name
	var tab: Button = _group_tabs.get(group_name)
	if tab != null:
		tab.button_pressed = true
	if _scroll != null:
		_scroll.scroll_vertical = 0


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
		label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.40))
	else:
		label.add_theme_color_override("font_color", Color.WHITE)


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
	_panel_root.visible = open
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
