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
## the panel exposes every knob in the table: ground, air, jump, slide,
## wall-jump, filament, camera, player body, engine, game settings and world
## lighting. the value fields are editable, so a number can be typed straight
## in, and the arrows beside the field step the knob.
##
## the look is the beveled grey kit from the UI reference sheet, sliced at the
## screen's own pixel density: the HUD sits in a tabbed beveled panel with a
## glossy green speed bar, and the movement panel is a wrapping row of tabs
## over the same panel with steel knob sliders.
##
## the movement numbers on a fresh start are the documented ones. a saved
## profile is loaded from the user data folder when the studio opens, and a
## number is never canon until it is written into the code and the spec.
extends "res://world/fps/fps_view.gd"

## a slider whose grabber is the kit's steel knob, drawn at full screen density.
class StudioSlider extends HSlider:
	var knob_texture: Texture2D
	var knob_size := 10.0

	func _ready() -> void:
		value_changed.connect(_on_value_changed)
		resized.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _on_value_changed(_value: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if knob_texture == null:
			return
		var span := max_value - min_value
		var ratio := 0.0
		if span > 0.0:
			ratio = clampf((value - min_value) / span, 0.0, 1.0)
		var x := knob_size * 0.5 + ratio * (size.x - knob_size)
		var rect := Rect2(x - knob_size * 0.5, (size.y - knob_size) * 0.5,
			knob_size, knob_size)
		draw_texture_rect(knob_texture, rect, false, Color.WHITE)

## the speed meter.
const SpeedMeter := preload("res://addons/windshear/movement/speed_meter.gd")
## the movement numbers table.
const Tweak := preload("res://addons/windshear/core/ws_tweak.gd")
## the movement controller, for the wall-jump chain readout.
const PlayerController := preload("res://addons/windshear/movement/lancer_controller.gd")
## the beveled grey theme from the UI reference sheet.
const StudioTheme := preload("res://studio/studio_theme.gd")
## the studio-only camera rig: action offsets and user-authored bobbing.
const CameraFX := preload("res://studio/camera_fx.gd")
## the startup splash.
const ToolSplash := preload("res://studio/tool_splash.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
## the kit nodes the live map tools pick and edit.
const KitBlock := preload("res://world/kit/ws_kit_block.gd")
const KitProp := preload("res://world/kit/ws_kit_prop.gd")
const KitTerrain := preload("res://world/kit/ws_kit_terrain.gd")
const KitParticles := preload("res://world/kit/ws_kit_particles.gd")
const KitDecal := preload("res://world/kit/ws_kit_decal.gd")
const KitVehicle := preload("res://world/kit/ws_kit_vehicle.gd")
const KitSkyActor := preload("res://world/kit/ws_kit_sky_actor.gd")
const KitSky := preload("res://world/kit/ws_kit_sky.gd")
## the surface helper, for validating saved skybox resources.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the default lighting resource used when a map has no sky of its own.
const DEFAULT_ENVIRONMENT_PATH := "res://assets/environments/act0_day_light.tres"
## the map the studio starts on when the map editor did not hand one over.
const BASEPLATE_PATH := "res://data/sandboxes/sBaseplate.tscn"

## the particle effects the live map tab can drop.
const FX_EFFECTS := ["dust", "sparks", "wind", "smoke", "fire", "artillery",
	"tracers", "rain"]
## the texture formats the studio can copy into the project.
const TEXTURE_EXTENSIONS := ["jpg", "jpeg", "png", "webp"]

## the width of the movement panel, in studio units.
const PANEL_WIDTH := 228.0
## the width of the speed HUD panel.
const HUD_WIDTH := 164.0
## the width of the knob name column.
const KNOB_LABEL_WIDTH := 50.0
## the width of the knob value field.
const KNOB_VALUE_WIDTH := 60.0
## the clickable arrow strip at the right of a value field.
const ARROW_ZONE_WIDTH := 14.0
## the size of the steel knob, in studio units.
const KNOB_SIZE := 10.0
## the font size of the panel rows.
const PANEL_FONT := 7
## the font size of panel titles.
const TITLE_FONT := 8
## the font size of the HUD readout.
const HUD_FONT := 7
## the font size of the small stats and hint text.
const STAT_FONT := 7
## the font size of the bottom hint strip.
const HINT_FONT := 6
## the font size inside the map file dialog.
const DIALOG_FONT := 7
## the height of the speed bar.
const SPEED_BAR_HEIGHT := 14.0
## the height of a tab, in studio units.
const TAB_HEIGHT := 16.0
## the height of a panel button.
const BUTTON_HEIGHT := 14.0
## the height of a knob value field.
const FIELD_HEIGHT := 16.0
## the height of a knob row.
const ROW_HEIGHT := 17.0

## short tab labels for the groups, so the whole strip fits on one row.
const TAB_LABELS := {
	"wall-jump": "wall",
	"filament": "fil",
	"camera": "cam",
	"player": "body",
	"engine": "eng",
}

## the tunable keys that drive the player body.
const PLAYER_KEYS := ["player_radius", "player_height", "floor_max_angle",
	"floor_snap_length", "wall_min_slide_angle", "safe_margin"]
## the tunable keys that change the crouched posture live.
const CROUCH_POSTURE_KEYS := ["crouch_height", "crouch_eye_height"]
## the tunable keys that drive the engine clock.
const ENGINE_KEYS := ["time_scale", "physics_tick", "max_fps"]
## the tunable keys that drive the game settings.
const GAME_KEYS := ["invert_y", "master_volume"]
## the tunable keys that drive the world lighting.
const WORLD_KEYS := ["sun_energy", "sun_pitch", "sun_yaw", "ambient_energy",
	"fog_density"]

var _theme: Theme
var _meter := SpeedMeter.new()
var _tweak: Tweak
var _speed_label: Label
var _stats_label: Label
var _info_label: Label
var _tab_label: Label
var _speed_bar: ProgressBar
var _file_dialog: FileDialog
var _hud_root: Control
var _panel_root: Control
var _panel: PanelContainer
var _panel_open := false
var _scroll: ScrollContainer
var _status_label: Label
var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}
var _bob_edits: Dictionary = {}
var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := ""
var _dialog_action := "import_map"
var _map_target: Node3D = null
var _map_target_label: Label
var _map_tile_edit: LineEdit
var _map_tint_edit: LineEdit
var _studio_fx_opt: OptionButton
var _studio_fx: Array = []
var _skybox_opt: OptionButton
var _skybox_paths: Array = []
var _preset_name_edit: LineEdit



func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_tweak = get_node_or_null("/root/WsTweak") as Tweak
	_theme = StudioTheme.build()
	super._ready()
	var start_manager := get_node_or_null("/root/WsSections")
	if start_manager != null:
		var start_path := BASEPLATE_PATH
		if Engine.has_meta("ws_play_map"):
			start_path = str(Engine.get_meta("ws_play_map"))
			Engine.remove_meta("ws_play_map")
		var loaded := bool(start_manager.call("load_scene_path", start_path, ""))
		if not loaded and start_path != BASEPLATE_PATH:
			loaded = bool(start_manager.call("load_scene_path", BASEPLATE_PATH, ""))
		if loaded and has_method("respawn_at_start"):
			call("respawn_at_start")
	respawned.connect(_on_respawned)
	_build_hud()
	_build_panel()
	_build_file_dialog()
	_load_saved_profile()
	_adopt_map_environment()
	_apply_all()
	_refresh_section_labels()
	_refresh_hud()
	_setup_camera_fx()
	_refresh_skybox_list()
	if Engine.has_meta("ws_play_here") and _player != null:
		var play_tf := Engine.get_meta("ws_play_here") as Transform3D
		Engine.remove_meta("ws_play_here")
		_player.global_position = play_tf.origin + Vector3(0.0, 1.2, 0.0)
		var head := get_node_or_null("Player/Head") as Node3D
		if head != null:
			head.rotation.y = play_tf.basis.get_euler().y
	_run_map_script()
	StudioWidgets.add_workspace_bar(self, "Play")
	if StudioWidgets.wants_splash():
		add_child(ToolSplash.new())


## the studio loads its own starting map in _ready, after the panel exists.
func _start_the_section() -> void:
	pass


## wires the studio-only camera rig onto the view camera.
func _setup_camera_fx() -> void:
	if _tweak == null:
		return
	var cam := get_node_or_null("Player/Head/Camera3D") as Camera3D
	if cam == null:
		return
	var fx := CameraFX.new()
	fx.name = "CameraFX"
	fx.set_targets(cam, _player as Node3D, _tweak)
	cam.add_child(fx)


func _on_respawned() -> void:
	_meter.reset()
	_refresh_hud()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_meter.sample(_player.velocity)
	_refresh_hud()


## updates the speed readout and the green speed bar.
func _refresh_hud() -> void:
	if _speed_label == null:
		return
	var player := _player as PlayerController
	_speed_label.text = "speed %.1f m/s" % _meter.current
	if _stats_label != null:
		var state := "run"
		if player != null:
			if player.sliding:
				state = "slide"
			elif player.crouching:
				state = "crouch"
			elif player.sprinting:
				state = "sprint"
			elif not player.is_on_floor():
				state = "air"
		_stats_label.text = "%s  peak %.1f  wall %d/%d" % [
			state,
			_meter.peak,
			player.wall_kiss_count if player != null else 0,
			player.wall_kiss_cap if player != null else 0]
	if _speed_bar != null and _tweak != null:
		var ceiling := maxf(_tweak.value("wall_kiss_speed_ceiling"),
			maxf(_tweak.value("sprint_speed"), 1.0))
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
	_hud_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud_root)
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# top left: a dark tab sitting on the beveled panel with the speed bar.
	var box := VBoxContainer.new()
	box.position = Vector2(3.0, 24.0)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(box)

	var tab := Label.new()
	tab.text = "Baseplate"
	tab.theme_type_variation = ""
	tab.add_theme_stylebox_override("normal",
		_theme.get_stylebox("pressed", "StudioTab"))
	tab.add_theme_font_size_override("font_size", TITLE_FONT)
	tab.add_theme_color_override("font_color", Color.WHITE)
	tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	tab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tab)
	_tab_label = tab

	var hud_panel := PanelContainer.new()
	hud_panel.name = "SpeedPanel"
	hud_panel.custom_minimum_size = Vector2(HUD_WIDTH, 0.0)
	hud_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hud_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.add_child(column)

	_info_label = _make_label("Baseplate", TITLE_FONT)
	_info_label.clip_text = true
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
	_stats_label.clip_text = true
	column.add_child(_stats_label)

	# the hint strip along the bottom edge.
	var hint_panel := PanelContainer.new()
	hint_panel.name = "HintStrip"
	hint_panel.theme_type_variation = "StudioHint"
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 1.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 3.0
	hint_panel.offset_right = -3.0
	hint_panel.offset_top = -20.0
	hint_panel.offset_bottom = -3.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(hint_panel)

	var hint := _make_label(
		"WASD move   Shift sprint   Ctrl crouch   Q slide at speed   Space jump   R reset   P panel   Esc mouse",
		HINT_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.clip_text = true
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
	_panel_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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

	# the group tabs sit on the top edge of the panel and wrap onto a new row.
	var tabs := HFlowContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("h_separation", 1)
	tabs.add_theme_constant_override("v_separation", 2)
	shell.add_child(tabs)

	if Tweak.GROUPS.size() > 0:
		_active_group = str(Tweak.GROUPS[0])
	var tab_group := ButtonGroup.new()
	for group_name in Tweak.GROUPS:
		var tab := Button.new()
		tab.text = str(TAB_LABELS.get(str(group_name), str(group_name)))
		tab.tooltip_text = str(group_name)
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
	column.add_theme_constant_override("separation", 2)
	_panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _make_label("movement", TITLE_FONT)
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
		rows_root.add_theme_constant_override("separation", 2)
		_scroll.add_child(rows_root)

		for group_name in Tweak.GROUPS:
			var group_rows := VBoxContainer.new()
			group_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			group_rows.add_theme_constant_override("separation", 2)
			group_rows.visible = str(group_name) == _active_group
			rows_root.add_child(group_rows)
			_group_rows[str(group_name)] = group_rows
			for key in Tweak.TUNABLES.keys():
				var entry: Dictionary = Tweak.TUNABLES[key]
				if str(entry.get("group", "")) != str(group_name):
					continue
				group_rows.add_child(_make_knob_row(str(key), entry))
			if str(group_name) == "camera":
				group_rows.add_child(_make_bob_row("x", "bob x"))
				group_rows.add_child(_make_bob_row("y", "bob y"))
				group_rows.add_child(_make_bob_row("roll", "bob rotate"))

		_build_map_group(rows_root)
		var map_tab := Button.new()
		map_tab.text = "map"
		map_tab.tooltip_text = "live map tools: pick a piece, edit its texture and add particles"
		map_tab.theme_type_variation = "StudioTab"
		map_tab.toggle_mode = true
		map_tab.button_group = tab_group
		map_tab.focus_mode = Control.FOCUS_NONE
		map_tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
		map_tab.button_pressed = _active_group == "map"
		map_tab.pressed.connect(_on_group_tab.bind("map"))
		tabs.add_child(map_tab)
		_group_tabs["map"] = map_tab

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

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 2)
	column.add_child(preset_row)
	_preset_name_edit = LineEdit.new()
	_preset_name_edit.text = "default"
	_preset_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preset_name_edit.custom_minimum_size = Vector2(0.0, 14.0)
	_preset_name_edit.add_theme_font_size_override("font_size", 7)
	preset_row.add_child(_preset_name_edit)
	var save_preset := _make_panel_button("save preset")
	save_preset.pressed.connect(_on_save_named_preset)
	preset_row.add_child(save_preset)
	var load_preset := _make_panel_button("load preset")
	load_preset.pressed.connect(_on_load_named_preset)
	preset_row.add_child(load_preset)

	var map_buttons := HBoxContainer.new()
	map_buttons.add_theme_constant_override("separation", 2)
	column.add_child(map_buttons)
	var import_button := _make_panel_button("import map")
	import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_button.tooltip_text = "load a Godot scene from disk into the studio"
	import_button.pressed.connect(_on_import_map_pressed)
	map_buttons.add_child(import_button)
	var sandbox_button := _make_panel_button("Baseplate")
	sandbox_button.tooltip_text = "load the baseplate again"
	sandbox_button.pressed.connect(_on_load_sandbox_pressed)
	map_buttons.add_child(sandbox_button)

	_status_label = _make_label("", STAT_FONT)
	_status_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	column.add_child(_status_label)


## the live map tab: pick a piece in the running room, edit its texture and
## drop particle effects into the map while it plays.
func _build_map_group(rows_root: VBoxContainer) -> void:
	var group_rows := VBoxContainer.new()
	group_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_rows.add_theme_constant_override("separation", 2)
	group_rows.visible = _active_group == "map"
	rows_root.add_child(group_rows)
	_group_rows["map"] = group_rows

	_map_target_label = _make_label("target: none", PANEL_FONT)
	_map_target_label.clip_text = true
	group_rows.add_child(_map_target_label)
	group_rows.add_child(_make_label(
		"look at a block, model, terrain or particle, then pick", STAT_FONT))

	var pick_row := HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 2)
	group_rows.add_child(pick_row)
	var pick_button := _make_panel_button("pick target")
	pick_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick_button.tooltip_text = "select the piece under the crosshair"
	pick_button.pressed.connect(_pick_map_target)
	pick_row.add_child(pick_button)
	var texture_button := _make_panel_button("texture...")
	texture_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_button.pressed.connect(_open_texture_dialog)
	pick_row.add_child(texture_button)
	var clear_texture_button := _make_panel_button("clear")
	clear_texture_button.tooltip_text = "remove the override texture from the target"
	clear_texture_button.pressed.connect(_clear_map_texture)
	pick_row.add_child(clear_texture_button)

	var tile_row := HBoxContainer.new()
	group_rows.add_child(tile_row)
	var tile_label := _make_label("tile", PANEL_FONT)
	tile_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	tile_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile_row.add_child(tile_label)
	_map_tile_edit = _make_map_field(tile_row, "1.00")
	var tint_label := _make_label("tint", PANEL_FONT)
	tint_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	tint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile_row.add_child(tint_label)
	_map_tint_edit = _make_map_field(tile_row, "ffffff")
	var apply_texture_button := _make_panel_button("apply texture look")
	apply_texture_button.pressed.connect(_apply_map_texture_look)
	group_rows.add_child(apply_texture_button)

	group_rows.add_child(_make_label("particles", TITLE_FONT))
	var fx_row := HBoxContainer.new()
	fx_row.add_theme_constant_override("separation", 2)
	group_rows.add_child(fx_row)
	var fx_label := _make_label("effect", PANEL_FONT)
	fx_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	fx_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fx_row.add_child(fx_label)
	_studio_fx_opt = OptionButton.new()
	_studio_fx_opt.focus_mode = Control.FOCUS_NONE
	_studio_fx_opt.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	_studio_fx_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_studio_fx_opt.add_theme_font_size_override("font_size", PANEL_FONT)
	for effect_name in FX_EFFECTS:
		_studio_fx_opt.add_item(str(effect_name))
	fx_row.add_child(_studio_fx_opt)
	var fx_buttons := HBoxContainer.new()
	fx_buttons.add_theme_constant_override("separation", 2)
	group_rows.add_child(fx_buttons)
	var add_fx_button := _make_panel_button("add particles")
	add_fx_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_fx_button.pressed.connect(_add_studio_particles)
	fx_buttons.add_child(add_fx_button)
	var clear_fx_button := _make_panel_button("clear fx")
	clear_fx_button.pressed.connect(_clear_studio_particles)
	fx_buttons.add_child(clear_fx_button)

	var sky_row := HBoxContainer.new()
	sky_row.add_theme_constant_override("separation", 2)
	group_rows.add_child(sky_row)
	_skybox_opt = OptionButton.new()
	_skybox_opt.focus_mode = Control.FOCUS_NONE
	_skybox_opt.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	_skybox_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skybox_opt.add_theme_font_size_override("font_size", PANEL_FONT)
	sky_row.add_child(_skybox_opt)
	var apply_sky := _make_panel_button("skybox")
	apply_sky.tooltip_text = "apply a saved skybox to the running map"
	apply_sky.pressed.connect(_apply_studio_skybox)
	sky_row.add_child(apply_sky)
	var refresh_sky := _make_panel_button("refresh")
	refresh_sky.pressed.connect(_refresh_skybox_list)
	sky_row.add_child(refresh_sky)


## shows the saved skyboxes from the skybox creator.
func _refresh_skybox_list() -> void:
	if _skybox_opt == null:
		return
	_skybox_opt.clear()
	_skybox_paths.clear()
	_skybox_opt.add_item("default")
	_skybox_paths.append("")
	var dir := DirAccess.open("res://data/skyboxes")
	if dir != null:
		var files: Array = Array(dir.get_files())
		files.sort()
		for raw_file in files:
			var file_name := str(raw_file)
			if not file_name.ends_with(".tres"):
				continue
			_skybox_opt.add_item(file_name.get_basename())
			_skybox_paths.append("res://data/skyboxes/" + file_name)
	_sync_skybox_choice(_map_skybox_path())


## the current map's root node, when a map is loaded.
func _current_map_section() -> Node:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return null
	return manager.get("current_section") as Node


## collects every WSKitSky node under a map root.
func _collect_map_skies(parent: Node, skies: Array) -> void:
	for child in parent.get_children():
		if child is KitSky:
			skies.append(child)
		_collect_map_skies(child, skies)


## the first WSKitSky in the running map, or null when the map has none.
func _find_map_sky() -> KitSky:
	var section := _current_map_section()
	if section == null:
		return null
	var skies: Array = []
	_collect_map_skies(section, skies)
	for raw_sky in skies:
		var sky := raw_sky as KitSky
		if sky == null:
			continue
		if not sky.skybox_path.is_empty():
			return sky
	if skies.is_empty():
		return null
	return skies[0] as KitSky


## the saved skybox path the running map currently uses.
func _map_skybox_path() -> String:
	var sky := _find_map_sky()
	return sky.skybox_path if sky != null else ""


## selects a saved skybox in the panel dropdown without applying it.
func _sync_skybox_choice(path: String) -> void:
	if _skybox_opt == null:
		return
	var index := _skybox_paths.find(path)
	_skybox_opt.select(index if index >= 0 else 0)


## a private copy of the default lighting so the studio knobs never mutate the
## shared project resource.
func _make_default_environment() -> Environment:
	var shared := load(DEFAULT_ENVIRONMENT_PATH) as Environment
	if shared != null:
		var copy := shared.duplicate() as Environment
		if copy != null:
			copy.fog_enabled = false
			return copy
	var fresh := Environment.new()
	fresh.background_mode = Environment.BG_SKY
	fresh.sky = _make_procedural_sky()
	fresh.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fresh.ambient_light_color = Color(0.72, 0.8, 0.92)
	fresh.ambient_light_energy = 0.35
	return fresh


## a plain day gradient used when no default environment file is readable.
func _make_procedural_sky() -> Sky:
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color(0.38, 0.56, 0.75)
	gradient.sky_horizon_color = Color(0.78, 0.82, 0.86)
	gradient.ground_bottom_color = Color(0.16, 0.18, 0.2)
	gradient.ground_horizon_color = Color(0.5, 0.54, 0.58)
	var sky := Sky.new()
	sky.sky_material = gradient
	return sky


## makes the studio's Environment the one active environment for the map.
##
## a map can carry a WSKitSky node that builds its own WorldEnvironment. the
## studio takes that environment onto its own Environment node and turns off
## the sky node's internal one, so the map sky is drawn and the panel knobs
## keep editing the environment that is actually active.
func _adopt_map_environment() -> void:
	var world_env := get_node_or_null("Environment") as WorldEnvironment
	if world_env == null:
		return
	var section := _current_map_section()
	var skies: Array = []
	if section != null:
		_collect_map_skies(section, skies)
	var chosen: KitSky = null
	for raw_sky in skies:
		var sky := raw_sky as KitSky
		if sky == null or not is_instance_valid(sky):
			continue
		sky.take_environment()
		if chosen == null \
				or (chosen.skybox_path.is_empty() and not sky.skybox_path.is_empty()):
			chosen = sky
	var adopted: Environment = null
	if chosen != null:
		adopted = chosen.current_environment()
	if adopted == null or (adopted.background_mode == Environment.BG_SKY \
			and not Surface.sky_is_usable(adopted.sky)):
		adopted = _make_default_environment()
	world_env.environment = adopted
	if _skybox_opt != null and not _skybox_paths.is_empty():
		_sync_skybox_choice(_map_skybox_path())


## applies a skybox made by the skybox creator to the running world.
func _apply_studio_skybox() -> void:
	if _skybox_opt == null or _skybox_paths.is_empty():
		return
	var index := _skybox_opt.selected
	if index < 0 or index >= _skybox_paths.size():
		_refresh_status("pick a saved skybox first")
		return
	if index == 0:
		# back to the map's own sky (or the bright day sky when it has none).
		var map_sky := _find_map_sky()
		if map_sky != null and is_instance_valid(map_sky):
			map_sky.skybox_path = ""
		_adopt_map_environment()
		_refresh_status("default sky")
		return
	var path := str(_skybox_paths[index])
	var loaded := Surface.load_usable_sky(path)
	if loaded == null:
		_refresh_status("skybox %s is broken or missing its picture"
			% path.get_file().get_basename())
		return
	var world_env := get_node_or_null("Environment") as WorldEnvironment
	if world_env == null:
		_refresh_status("no environment to put the skybox on")
		return
	# remember the choice on the running map as well, so a map sky node and
	# the active studio environment always describe the same sky.
	var section := _current_map_section()
	var sky := _find_map_sky()
	if section != null and sky == null:
		var created := KitSky.new()
		created.name = "Sky"
		created.supplies_environment = false
		section.add_child(created)
		sky = created
	if sky != null and is_instance_valid(sky):
		if sky.supplies_environment:
			sky.supplies_environment = false
		sky.skybox_path = path
		# the sky node rebuilt its environment around the new sky. adopt that
		# rebuilt environment so the studio keeps exactly one active one.
		_adopt_map_environment()
	else:
		if world_env.environment == null:
			world_env.environment = _make_default_environment()
		world_env.environment.background_mode = Environment.BG_SKY
		world_env.environment.sky = loaded as Sky
	_refresh_status("skybox " + path.get_file().get_basename())


## one small value field in the map tab.
func _make_map_field(parent: Control, text: String) -> LineEdit:
	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(42.0, FIELD_HEIGHT)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(field)
	var edit := LineEdit.new()
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.caret_blink = true
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	edit.text = text
	edit.add_theme_font_size_override("font_size", PANEL_FONT)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("font_selected_color", Color.BLACK)
	edit.add_theme_color_override("selection_color", Color(1.0, 1.0, 1.0, 0.35))
	edit.add_theme_color_override("caret_color", Color.WHITE)
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("read_only", StyleBoxEmpty.new())
	edit.add_theme_constant_override("minimum_character_width", 0)
	field.add_child(edit)
	return edit


func _make_panel_button(text: String, font_size: int = PANEL_FONT) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	return button


## the file picker used to import a Godot map scene into the studio.
func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	_file_dialog.title = "import map"
	_file_dialog.filters = PackedStringArray(["*.tscn, *.scn ; godot maps"])
	var sandbox_dir := ProjectSettings.globalize_path("res://data/sandboxes")
	if DirAccess.dir_exists_absolute(sandbox_dir):
		_file_dialog.current_dir = sandbox_dir
	else:
		_file_dialog.current_dir = ProjectSettings.globalize_path("res://")
	add_child(_file_dialog)
	_file_dialog.file_selected.connect(_on_dialog_file_selected)
	_file_dialog.theme = _build_dialog_theme()


## the dialog's theme: the engine's normal dialog styling, scaled down to the
## studio's text size and wearing the same Verdana face as the panels.
func _build_dialog_theme() -> Theme:
	var dialog_theme := ThemeDB.get_default_theme().duplicate() as Theme
	if dialog_theme == null or _theme == null:
		return _theme
	var font: Font = _theme.default_font
	var types: Array = dialog_theme.get_type_list()
	for raw_type in types:
		var type_name := StringName(str(raw_type))
		if dialog_theme.has_font_size("font_size", type_name):
			dialog_theme.set_font_size("font_size", type_name, DIALOG_FONT)
		if font != null and dialog_theme.has_font("font", type_name):
			dialog_theme.set_font("font", type_name, font)
	if font != null:
		dialog_theme.set_font("title_font", "Window", font)
	dialog_theme.set_font_size("title_font_size", "Window", TITLE_FONT)
	dialog_theme.default_font = font
	dialog_theme.default_font_size = DIALOG_FONT
	return dialog_theme


## opens the map picker.
func _open_import_map_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "import_map"
	_file_dialog.title = "import map"
	_file_dialog.filters = PackedStringArray(["*.tscn, *.scn ; godot maps"])
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.popup_centered_ratio(0.8)


## opens the texture picker for the live map target.
func _open_texture_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "texture"
	_file_dialog.title = "set texture"
	_file_dialog.filters = PackedStringArray([
		"*.jpg, *.jpeg, *.png, *.webp ; textures",
	])
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.popup_centered_ratio(0.8)


## the file picker answered for whichever action opened it.
func _on_dialog_file_selected(path: String) -> void:
	if _dialog_action == "texture":
		_apply_map_texture_file(path)
	else:
		_on_map_file_selected(path)


func _on_import_map_pressed() -> void:
	_open_import_map_dialog()


## the file picker answered with a scene file.
func _on_map_file_selected(path: String) -> void:
	_import_map_file(path)


## true when the current live map target is still in the tree.
func _has_map_target() -> bool:
	return _map_target != null and is_instance_valid(_map_target)


## clears the live map target and its label.
func _forget_map_target() -> void:
	_map_target = null
	_refresh_map_target_label()


## updates the selected live map target label.
func _refresh_map_target_label() -> void:
	if _map_target_label == null:
		return
	if _has_map_target():
		_map_target_label.text = "target: %s" % str(_map_target.name)
	else:
		_map_target_label.text = "target: none"


## picks the piece under the crosshair in the running map.
func _pick_map_target() -> void:
	if _camera == null:
		_refresh_status("no camera")
		return
	var center := get_viewport().get_visible_rect().size * 0.5
	var from := _camera.project_ray_origin(center)
	var direction := _camera.project_ray_normal(center)
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 500.0)
	query.collision_mask = 1
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	var hit_node: Node3D = null
	var hit_distance := 500.0
	if not hit.is_empty():
		hit_distance = from.distance_to(hit["position"])
		var node := hit["collider"] as Node
		while node != null:
			if node is KitBlock or node is KitProp or node is KitTerrain:
				hit_node = node as Node3D
				break
			node = node.get_parent()
	var particle := _particle_near_crosshair(center, hit_distance)
	if particle != null:
		_map_target = particle
		_refresh_map_target_label()
		_refresh_status("target " + str(particle.name))
		return
	if hit_node != null:
		_map_target = hit_node
		_refresh_map_target_label()
		_refresh_status("target " + str(hit_node.name))
		return
	if hit.is_empty():
		_refresh_status("nothing under the crosshair")
	else:
		_refresh_status("that is not a textured piece")


## returns the particle effect closest to the crosshair in the running map.
func _particle_near_crosshair(center: Vector2, max_distance: float) -> KitParticles:
	if _camera == null:
		return null
	var section: Node = null
	var manager := get_node_or_null("/root/WsSections")
	if manager != null:
		section = manager.get("current_section") as Node
	var found: Array = []
	if section != null:
		_collect_particles(section, found)
	for raw_fx in _studio_fx:
		var fx := raw_fx as KitParticles
		if fx != null and is_instance_valid(fx) and not found.has(fx):
			found.append(fx)
	var best: KitParticles = null
	var best_screen := 44.0
	for raw_node in found:
		var particles := raw_node as KitParticles
		if particles == null or not particles.is_visible_in_tree():
			continue
		var world_pos := particles.global_position
		if _camera.is_position_behind(world_pos):
			continue
		var distance := _camera.global_position.distance_to(world_pos)
		if distance > max_distance:
			continue
		var screen := _camera.unproject_position(world_pos)
		var offset := center.distance_to(screen)
		if offset < best_screen:
			best_screen = offset
			best = particles
	return best


## collects every particle node below a map root.
func _collect_particles(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is KitParticles:
			out.append(child)
		_collect_particles(child, out)


## copies a texture file into the project and returns its res:// path.
func _copy_texture_into_project(source: String) -> String:
	var ext := source.get_extension().to_lower()
	if not TEXTURE_EXTENSIONS.has(ext):
		return ""
	var abs_source := ProjectSettings.globalize_path(source)
	if not FileAccess.file_exists(abs_source):
		abs_source = source
	if not FileAccess.file_exists(abs_source):
		return ""
	var dir_abs := ProjectSettings.globalize_path("res://assets/textures")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var target_abs := dir_abs.path_join(source.get_file())
	var dest := "res://assets/textures/" + source.get_file()
	if abs_source == target_abs:
		return dest
	if FileAccess.file_exists(target_abs):
		DirAccess.remove_absolute(target_abs)
	if DirAccess.copy_absolute(abs_source, target_abs) != OK:
		return ""
	return dest


## puts a texture on the live map target.
func _apply_map_texture_file(source: String) -> void:
	if not _has_map_target():
		_refresh_status("pick a piece first")
		return
	var ext := source.get_extension().to_lower()
	if not TEXTURE_EXTENSIONS.has(ext):
		_refresh_status("texture must be .jpg, .png or .webp")
		return
	var dest := _copy_texture_into_project(source)
	if dest.is_empty():
		_refresh_status("could not read " + source.get_file())
		return
	if _map_target is KitBlock:
		(_map_target as KitBlock).texture_path = dest
	elif _map_target is KitProp:
		(_map_target as KitProp).texture_path = dest
	elif _map_target is KitTerrain:
		(_map_target as KitTerrain).texture_path = dest
	elif _map_target is KitParticles:
		(_map_target as KitParticles).texture_path = dest
	_refresh_status("texture " + dest.get_file())


## removes the texture override from the live map target.
func _clear_map_texture() -> void:
	if not _has_map_target():
		_refresh_status("pick a piece first")
		return
	if _map_target is KitBlock:
		(_map_target as KitBlock).texture_path = ""
	elif _map_target is KitProp:
		(_map_target as KitProp).texture_path = ""
	elif _map_target is KitTerrain:
		(_map_target as KitTerrain).texture_path = ""
	elif _map_target is KitParticles:
		(_map_target as KitParticles).texture_path = ""
	_refresh_status("cleared the texture")


## parses a colour typed as hex or a name.
func _parse_studio_color(text: String, fallback: Color) -> Color:
	var clean := text.strip_edges()
	if clean.is_empty():
		return fallback
	if not clean.begins_with("#"):
		clean = "#" + clean
	if not Color.html_is_valid(clean):
		return fallback
	return Color.html(clean)


## applies the tile and tint fields to the live map target.
func _apply_map_texture_look() -> void:
	if not _has_map_target():
		_refresh_status("pick a piece first")
		return
	var tile := 1.0
	if _map_tile_edit != null and _map_tile_edit.text.strip_edges().is_valid_float():
		tile = clampf(float(_map_tile_edit.text.strip_edges()), 0.01, 64.0)
	if _map_target is KitBlock:
		var block: KitBlock = _map_target as KitBlock
		block.texture_tiling = tile
		if _map_tint_edit != null:
			block.texture_tint = _parse_studio_color(_map_tint_edit.text,
				block.texture_tint)
	elif _map_target is KitProp:
		var prop: KitProp = _map_target as KitProp
		prop.texture_tiling = tile
		if _map_tint_edit != null:
			prop.texture_tint = _parse_studio_color(_map_tint_edit.text,
				prop.texture_tint)
	elif _map_target is KitTerrain:
		var terrain: KitTerrain = _map_target as KitTerrain
		terrain.texture_tiling = tile
		if _map_tint_edit != null:
			terrain.texture_tint = _parse_studio_color(_map_tint_edit.text,
				terrain.texture_tint)
	elif _map_target is KitParticles:
		var particles: KitParticles = _map_target as KitParticles
		if _map_tint_edit != null:
			particles.color = _parse_studio_color(_map_tint_edit.text,
				particles.color)
	else:
		_refresh_status("this target has no texture scale")
		return
	_refresh_status("applied texture look")


## drops a particle effect in the running map at the target or the player.
func _add_studio_particles() -> void:
	var manager := get_node_or_null("/root/WsSections")
	var section: Node = null
	if manager != null:
		section = manager.get("current_section") as Node
	if section == null:
		section = get_node_or_null("Player") as Node
	if section == null:
		_refresh_status("no map to add particles to")
		return
	var fx := KitParticles.new()
	fx.name = "StudioParticles_%02d" % (_studio_fx.size() + 1)
	var effect_index := 0
	if _studio_fx_opt != null:
		effect_index = _studio_fx_opt.selected
	fx.set("effect", effect_index)
	var defaults := KitParticles.defaults_for(effect_index)
	for key in defaults.keys():
		fx.set(str(key), defaults[key])
	if _has_map_target():
		fx.position = _map_target.global_position
		fx.position.y += 0.3
	else:
		fx.position = (_player as Node3D).global_position + Vector3(0.0, 0.5, 0.0)
	section.add_child(fx)
	_studio_fx.append(fx)
	_map_target = fx
	_refresh_map_target_label()
	_refresh_status("added %s particles" % str(FX_EFFECTS[effect_index]))


## removes every particle effect the studio dropped into the map.
func _clear_studio_particles() -> void:
	var removed := 0
	for raw_fx in _studio_fx:
		var fx := raw_fx as Node
		if fx != null and is_instance_valid(fx):
			var parent := fx.get_parent()
			if parent != null:
				parent.remove_child(fx)
			fx.queue_free()
			removed += 1
	_studio_fx.clear()
	_refresh_status("cleared %d particle effects" % removed)


## loads one Godot scene from disk as the map being played.
##
## the scene can be a map editor save or any other Godot scene. when it cannot
## be opened the map that is already running stays where it is.
func _import_map_file(path: String) -> bool:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		_refresh_status("no section manager")
		return false
	if not bool(manager.call("load_scene_path", path, "")):
		_refresh_status("could not import " + path.get_file())
		return false
	_studio_fx.clear()
	_forget_map_target()
	_adopt_map_environment()
	_apply_world()
	respawn_at_start()
	_run_map_script()
	_refresh_section_labels()
	_refresh_hud()
	_refresh_status("imported " + path.get_file())
	return true


## puts the baseplate map back.
func _on_load_sandbox_pressed() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	if not bool(manager.call("load_scene_path", BASEPLATE_PATH, "")):
		_refresh_status("could not load Baseplate")
		return
	_studio_fx.clear()
	_forget_map_target()
	_adopt_map_environment()
	_apply_world()
	respawn_at_start()
	_run_map_script()
	_refresh_section_labels()
	_refresh_hud()
	_refresh_status("loaded Baseplate")


## puts the running map's id and name in the HUD.
func _refresh_section_labels() -> void:
	var section_name := str(section_id)
	var title := ""
	var manager := get_node_or_null("/root/WsSections")
	if manager != null:
		var live_id: String = str(manager.get("current_section_id"))
		if not live_id.is_empty():
			section_name = live_id
		var live_name: String = str(manager.get("current_display_name"))
		if not live_name.is_empty():
			title = live_name
	if title.is_empty():
		title = "Baseplate" if section_name == "baseplate" else section_name
	if _tab_label != null:
		_tab_label.text = section_name
	if _info_label != null:
		_info_label.text = title


## runs the loaded map's saved script once, so it affects the running map.
func _run_map_script() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	var world := manager.get("current_section") as Node3D
	if world == null:
		return
	var source := str(world.get_meta("ws_script", ""))
	if source.strip_edges().is_empty():
		return
	for raw_line in source.split("\n"):
		var line := str(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		var command := str(parts[0]).to_lower()
		if command == "print":
			continue
		if parts.size() < 2:
			continue
		var node := world.find_child(str(parts[1]), true, false) as Node3D
		if node == null:
			continue
		match command:
			"hide":
				node.visible = false
			"show":
				node.visible = true
			"emit":
				if parts.size() >= 3 and node is KitParticles:
					(node as KitParticles).emitting = str(parts[2]).to_lower() != "off"
			"move":
				if parts.size() >= 5:
					node.position = Vector3(float(parts[2]), float(parts[3]), float(parts[4]))
			"rotate":
				if parts.size() >= 5:
					node.rotation_degrees = Vector3(float(parts[2]), float(parts[3]), float(parts[4]))
			"color":
				if parts.size() >= 3:
					_apply_map_color(node, Color.from_string(str(parts[2]), Color.WHITE))
			"speed":
				if parts.size() >= 3:
					var value := float(parts[2])
					if node is KitVehicle:
						(node as KitVehicle).drive_speed = value
					elif node is KitSkyActor:
						(node as KitSkyActor).speed = value
					elif node is KitParticles:
						(node as KitParticles).speed = value


## recolors one map piece, matching the map editor's script command.
func _apply_map_color(node: Node3D, color: Color) -> void:
	if node is KitBlock:
		var block := node as KitBlock
		block.texture_tint = color
		if block.custom_material:
			block.material_color = color
	elif node is KitProp:
		(node as KitProp).texture_tint = color
	elif node is KitTerrain:
		(node as KitTerrain).texture_tint = color
	elif node is KitDecal:
		(node as KitDecal).texture_tint = color
	elif node is KitParticles:
		(node as KitParticles).color = color
	elif node is KitVehicle:
		(node as KitVehicle).color = color
	elif node is KitSkyActor:
		(node as KitSkyActor).color = color


## one knob: name, slider, editable value field with arrow strip, and a reset box.
func _make_knob_row(key: String, entry: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)

	var name_label := _make_label(str(entry.get("label", key)), PANEL_FONT)
	name_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	name_label.clip_text = true
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var slider := StudioSlider.new()
	slider.min_value = float(entry.get("min", 0.0))
	slider.max_value = float(entry.get("max", 1.0))
	slider.step = float(entry.get("step", 0.01))
	slider.value = _tweak.value(key)
	slider.knob_texture = _theme.get_icon("studio_knob", "HSlider")
	slider.knob_size = KNOB_SIZE
	slider.custom_minimum_size = Vector2(34.0, 12.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_on_knob_changed.bind(key))
	row.add_child(slider)
	_sliders[key] = slider

	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(KNOB_VALUE_WIDTH, FIELD_HEIGHT)
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	field.tooltip_text = "type a value, or click the arrows"
	field.gui_input.connect(_on_field_gui_input.bind(key, field))
	row.add_child(field)

	var edit := LineEdit.new()
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.caret_blink = true
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	edit.editable = true
	edit.add_theme_font_size_override("font_size", PANEL_FONT)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("font_selected_color", Color.BLACK)
	edit.add_theme_color_override("selection_color", Color(1.0, 1.0, 1.0, 0.35))
	edit.add_theme_color_override("caret_color", Color.WHITE)
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("read_only", StyleBoxEmpty.new())
	edit.add_theme_constant_override("minimum_character_width", 0)
	edit.text_submitted.connect(_on_field_submitted.bind(key))
	edit.focus_exited.connect(_on_field_focus_exited.bind(key))
	edit.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	field.add_child(edit)
	_value_labels[key] = edit
	_refresh_one(key)

	var reset_button := Button.new()
	reset_button.theme_type_variation = "StudioCheck"
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.custom_minimum_size = Vector2(9.0, 9.0)
	reset_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset_button.tooltip_text = "reset to the documented number"
	reset_button.pressed.connect(_on_knob_reset.bind(key))
	row.add_child(reset_button)

	return row


## one row for a camera bob value.
##
## a plain number is a bob amplitude: metres for x and y, degrees for the roll.
## any other text is a Godot expression evaluated by the camera rig every frame
## with phase, speed, ratio, slide and on_floor. the default "0" means no
## bobbing at all.
func _make_bob_row(axis: String, label: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)

	var name_label := _make_label(label, PANEL_FONT)
	name_label.custom_minimum_size = Vector2(KNOB_LABEL_WIDTH, 0.0)
	name_label.clip_text = true
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var edit := LineEdit.new()
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.caret_blink = true
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	edit.editable = true
	edit.add_theme_font_size_override("font_size", PANEL_FONT)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("read_only", StyleBoxEmpty.new())
	edit.text = String(_tweak.bob_expressions.get(axis, "0")) if _tweak != null else "0"
	if axis == "roll":
		edit.tooltip_text = "bob amplitude in degrees, or an expression using phase, speed, ratio, slide, on_floor"
	else:
		edit.tooltip_text = "bob amplitude in metres, or an expression using phase, speed, ratio, slide, on_floor"
	edit.text_submitted.connect(_on_bob_submitted.bind(axis))
	edit.focus_exited.connect(_on_bob_focus_exited.bind(axis))
	edit.text_changed.connect(_on_bob_text_changed.bind(axis))
	row.add_child(edit)
	_bob_edits[axis] = edit
	_refresh_bob_colors()

	var reset_button := Button.new()
	reset_button.theme_type_variation = "StudioCheck"
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.custom_minimum_size = Vector2(9.0, 9.0)
	reset_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset_button.tooltip_text = "reset to no bobbing"
	reset_button.pressed.connect(_on_bob_reset.bind(axis))
	row.add_child(reset_button)

	return row


## keeps a bob expression in the tuning table, live for the camera rig.
func _bob_expression_valid(text: String) -> bool:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return false
	if trimmed.is_valid_float():
		return true
	return CameraFX.expression_allowed(trimmed)


func _refresh_bob_colors() -> void:
	var valid_color := Color.WHITE
	var invalid_color := Color(1.0, 0.28, 0.28)
	for axis in _bob_edits.keys():
		var edit := _bob_edits[axis] as LineEdit
		if edit != null:
			edit.add_theme_color_override("font_color",
				valid_color if _bob_expression_valid(edit.text) else invalid_color)


func _on_bob_text_changed(_text: String, _axis: String) -> void:
	_refresh_bob_colors()


func _on_bob_submitted(text: String, axis: String) -> void:
	if _tweak == null:
		return
	_tweak.bob_expressions[axis] = text.strip_edges()
	_refresh_bob_colors()
	_refresh_status("bob %s saved" % axis)


## saves the text field when the player clicks away or closes the panel.
func _on_bob_focus_exited(axis: String) -> void:
	var edit: LineEdit = _bob_edits.get(axis)
	if edit != null:
		_on_bob_submitted(edit.text, axis)


## clears one bob expression back to no bobbing.
func _on_bob_reset(axis: String) -> void:
	if _tweak == null:
		return
	_tweak.bob_expressions[axis] = "0"
	var edit: LineEdit = _bob_edits.get(axis)
	if edit != null:
		edit.text = "0"
	_refresh_bob_colors()
	_refresh_status("bob %s reset" % axis)


## commits every bob text field, so a value left in a box is not lost when the
## panel closes or the profile is saved.
func _commit_bob_edits() -> void:
	if _tweak == null:
		return
	for axis in _bob_edits.keys():
		var edit: LineEdit = _bob_edits[axis]
		if edit != null:
			_tweak.bob_expressions[axis] = edit.text.strip_edges()


## pulls the bob text fields back to the tuning table after a profile load.
func _sync_bob_edits() -> void:
	if _tweak == null:
		return
	for axis in _bob_edits.keys():
		var edit: LineEdit = _bob_edits[axis]
		if edit != null:
			edit.text = String(_tweak.bob_expressions.get(axis, "0"))
	_refresh_bob_colors()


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
	if bool(entry.get("flag", false)):
		return "on" if value >= 0.5 else "off"
	var number_text := ""
	if bool(entry.get("integer", false)):
		number_text = "%d" % int(round(value))
	elif float(entry.get("step", 0.01)) < 0.01:
		number_text = "%.4f" % value
	else:
		number_text = "%.2f" % value
	var unit := str(entry.get("unit", ""))
	if unit.is_empty():
		return number_text
	return "%s %s" % [number_text, unit]


## repaints the value of one knob. a changed number turns amber.
func _refresh_one(key: String) -> void:
	if _tweak == null:
		return
	var entry: Dictionary = Tweak.TUNABLES[key]
	var edit: LineEdit = _value_labels.get(key)
	if edit == null:
		return
	var value := _tweak.value(key)
	edit.text = _format_value(key, entry, value)
	if _tweak.is_overridden(key):
		edit.add_theme_color_override("font_color", Color(1.0, 0.84, 0.40))
	else:
		edit.add_theme_color_override("font_color", Color.WHITE)


## pulls every slider back to the value the tweak table holds.
func _sync_sliders() -> void:
	if _tweak == null:
		return
	for key in _sliders.keys():
		var entry: Dictionary = Tweak.TUNABLES.get(str(key), {})
		var slider: HSlider = _sliders[key]
		var value := _tweak.value(str(key))
		slider.set_block_signals(true)
		if not entry.is_empty():
			slider.min_value = minf(float(entry.get("min", 0.0)), value)
			slider.max_value = maxf(float(entry.get("max", 1.0)), value)
		slider.set_value_no_signal(value)
		slider.set_block_signals(false)
		slider.queue_redraw()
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
		_sync_bob_edits()
		_refresh_status("loaded the saved profile")
	else:
		_refresh_status()


## pushes every live value onto the scene.
func _apply_all() -> void:
	_apply_player()
	_apply_camera()
	_apply_engine()
	_apply_game()
	_apply_world()


## applies only the side of the scene a changed knob drives.
func _apply_live(key: String) -> void:
	if key.begins_with("camera_"):
		_apply_camera()
	elif key in PLAYER_KEYS:
		_apply_player()
	elif key in CROUCH_POSTURE_KEYS:
		_update_posture(true)
	elif key in ENGINE_KEYS:
		_apply_engine()
	elif key in GAME_KEYS:
		_apply_game()
	elif key in WORLD_KEYS:
		_apply_world(key)


## pushes the camera overrides onto the view.
func _apply_camera() -> void:
	if _tweak == null:
		return
	if _camera != null:
		_camera.fov = _tweak.value("camera_base_fov")
	_update_posture(true)


## pushes the player body overrides onto the controller.
func _apply_player() -> void:
	if _tweak == null:
		return
	var body := _player as CharacterBody3D
	if body == null:
		return
	var collision := body.get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var capsule := collision.shape as CapsuleShape3D
		if capsule != null:
			capsule.radius = maxf(_tweak.value("player_radius"), 0.01)
	body.floor_max_angle = deg_to_rad(clampf(_tweak.value("floor_max_angle"), 0.0, 90.0))
	body.floor_snap_length = maxf(_tweak.value("floor_snap_length"), 0.0)
	body.wall_min_slide_angle = deg_to_rad(
		clampf(_tweak.value("wall_min_slide_angle"), 0.0, 90.0))
	body.safe_margin = maxf(_tweak.value("safe_margin"), 0.0)
	_update_posture(true)


## pushes the engine clock overrides onto the engine.
func _apply_engine() -> void:
	if _tweak == null:
		return
	Engine.time_scale = clampf(_tweak.value("time_scale"), 0.01, 10.0)
	Engine.physics_ticks_per_second = maxi(1, int(round(_tweak.value("physics_tick"))))
	Engine.max_fps = maxi(0, int(round(_tweak.value("max_fps"))))


## pushes the game setting overrides onto WsGame and the master bus.
func _apply_game() -> void:
	if _tweak == null:
		return
	var volume := clampf(_tweak.value("master_volume"), 0.0, 1.0)
	var game := get_node_or_null("/root/WsGame")
	if game != null:
		game.set("invert_y", _tweak.value("invert_y") > 0.5)
		game.set("master_volume", volume)
	AudioServer.set_bus_mute(0, volume <= 0.0001)
	if volume > 0.0001:
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))


## pushes the world lighting and fog overrides onto the view's sun and sky.
func _apply_world(key: String = "") -> void:
	if _tweak == null:
		return
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		if key.is_empty() or key == "sun_energy":
			sun.light_energy = maxf(_tweak.value("sun_energy"), 0.0)
		if key.is_empty() or key == "sun_pitch" or key == "sun_yaw":
			sun.rotation_degrees = Vector3(
				_tweak.value("sun_pitch"), _tweak.value("sun_yaw"), 0.0)
	var world_env := get_node_or_null("Environment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		if key.is_empty() or key == "ambient_energy":
			env.ambient_light_energy = maxf(_tweak.value("ambient_energy"), 0.0)
		if key.is_empty() or key == "fog_density":
			var fog := maxf(_tweak.value("fog_density"), 0.0)
			env.fog_enabled = fog > 0.0
			env.fog_density = maxf(fog, 0.0001)


func _on_knob_changed(value: float, key: String) -> void:
	if _tweak == null:
		return
	_tweak.set_override(key, value)
	_refresh_one(key)
	_apply_live(key)
	_refresh_status()


## steps a knob by one step, in the given direction.
func _step_knob(key: String, direction: float) -> void:
	if _tweak == null:
		return
	var entry: Dictionary = Tweak.TUNABLES[key]
	_set_knob_value(key, _tweak.value(key) + float(entry.get("step", 0.01)) * direction)


## writes an arbitrary typed or stepped value, widening the slider if needed.
func _set_knob_value(key: String, value: float) -> void:
	if _tweak == null:
		return
	var entry: Dictionary = Tweak.TUNABLES[key]
	if bool(entry.get("integer", false)):
		value = round(value)
	if bool(entry.get("flag", false)):
		value = 1.0 if value >= 0.5 else 0.0
	var slider: HSlider = _sliders.get(key)
	if slider != null:
		if value < slider.min_value:
			slider.min_value = value
		if value > slider.max_value:
			slider.max_value = value
		slider.set_value_no_signal(value)
	_tweak.set_override(key, value)
	_refresh_one(key)
	_apply_live(key)
	_refresh_status()


## the arrow strip of a value field steps the knob, and the wheel does too.
func _on_field_gui_input(event: InputEvent, key: String, field: Control) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		_step_knob(key, 1.0)
		field.accept_event()
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_step_knob(key, -1.0)
		field.accept_event()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.position.x < field.size.x - ARROW_ZONE_WIDTH:
		return
	if button.position.y < field.size.y * 0.5:
		_step_knob(key, 1.0)
	else:
		_step_knob(key, -1.0)
	field.accept_event()


func _on_field_submitted(text: String, key: String) -> void:
	if _tweak == null:
		return
	var entry: Dictionary = Tweak.TUNABLES[key]
	var raw := text.strip_edges().to_lower()
	if raw.is_empty():
		_refresh_one(key)
		return
	var parts := raw.split(" ", false)
	var token := parts[0] if parts.size() > 0 else ""
	if bool(entry.get("flag", false)):
		if token in ["on", "true", "yes"]:
			_set_knob_value(key, 1.0)
			return
		if token in ["off", "false", "no"]:
			_set_knob_value(key, 0.0)
			return
	if not token.is_valid_float():
		_refresh_one(key)
		return
	_set_knob_value(key, float(token))
	_refresh_one(key)


func _on_field_focus_exited(key: String) -> void:
	_refresh_one(key)


func _on_knob_reset(key: String) -> void:
	if _tweak == null:
		return
	_tweak.clear_override(key)
	var entry: Dictionary = Tweak.TUNABLES[key]
	var slider: HSlider = _sliders[key]
	slider.set_block_signals(true)
	slider.min_value = float(entry.get("min", 0.0))
	slider.max_value = float(entry.get("max", 1.0))
	slider.set_value_no_signal(float(entry.get("default", 0.0)))
	slider.set_block_signals(false)
	slider.queue_redraw()
	_refresh_one(key)
	_apply_live(key)
	_refresh_status()


func _on_reset_all() -> void:
	if _tweak == null:
		return
	_tweak.clear_all()
	_sync_sliders()
	_apply_all()
	_refresh_status()


func _on_save() -> void:
	if _tweak == null:
		return
	_commit_bob_edits()
	if _tweak.save_profile():
		_refresh_status("saved to %s" % Tweak.PROFILE_PATH)
	else:
		_refresh_status("could not save the profile")


func _on_load() -> void:
	if _tweak == null:
		return
	if _tweak.load_profile():
		_sync_sliders()
		_sync_bob_edits()
		_apply_all()
		_refresh_status("loaded the saved profile")
	else:
		_refresh_status("there is no saved profile yet")


func _preset_dir() -> String:
	return "user://movement_presets"


func _preset_path() -> String:
	var name_text := "default"
	if _preset_name_edit != null and not _preset_name_edit.text.strip_edges().is_empty():
		name_text = _preset_name_edit.text.strip_edges().validate_filename()
	return _preset_dir().path_join(name_text + ".json")


func _on_save_named_preset() -> void:
	if _tweak == null:
		return
	_commit_bob_edits()
	DirAccess.make_dir_recursive_absolute(_preset_dir())
	if not _tweak.save_profile():
		_refresh_status("could not save the profile")
		return
	var err := DirAccess.copy_absolute(_tweak.profile_file, _preset_path())
	_refresh_status("saved preset" if err == OK else "could not save the preset")


func _on_load_named_preset() -> void:
	if _tweak == null:
		return
	var path := _preset_path()
	if not FileAccess.file_exists(path):
		_refresh_status("no preset with that name")
		return
	var old_file := _tweak.profile_file
	_tweak.profile_file = path
	var ok := _tweak.load_profile()
	_tweak.profile_file = old_file
	if ok:
		_sync_sliders()
		_sync_bob_edits()
		_apply_all()
		_refresh_status("loaded preset")
	else:
		_refresh_status("could not load the preset")


func _on_close_pressed() -> void:
	_set_panel_open(false)


## opens or closes the movement panel. the mouse is handed back while it is up.
func _set_panel_open(open: bool) -> void:
	if _panel == null:
		return
	if not open:
		_commit_bob_edits()
	_panel_open = open
	_panel_root.visible = open
	_panel.visible = open
	_head.set("look_enabled", not open)
	if open:
		_release_mouse()
	else:
		get_viewport().gui_release_focus()
		_capture_mouse()


## true while a value field is being typed into.
func _editing_field() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit and focus.is_visible_in_tree()


func _unhandled_input(event: InputEvent) -> void:
	if _file_dialog != null and _file_dialog.visible:
		return
	if dead:
		if event.is_action_pressed("jump") \
				or event.is_action_pressed("reset_to_checkpoint"):
			respawn_at_start()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_cancel"):
			_release_mouse()
			get_viewport().set_input_as_handled()
		return
	if _editing_field():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().gui_release_focus()
			get_viewport().set_input_as_handled()
		return
	if not _panel_open and event.is_action_pressed("interact"):
		try_pick_or_drop()
		get_viewport().set_input_as_handled()
		return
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
