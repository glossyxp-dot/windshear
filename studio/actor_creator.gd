# WindShear — the actor creator workspace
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
## the dedicated actor maker. start from a blank actor every time and build
## any behavior from scratch: flyby, gunfire, explosion or orbit.
##
## [br]- pick a behavior, then choose model, sound and texture files by hand;
## [br]- tune every number live in the 3D preview and orbit around it;
## [br]- save the actor as a small JSON definition in user://windshear_actors;
## [br]- load saved definitions back or delete them;
## [br]- the map editor loads the same definition files as sky actor pieces.
extends Node3D

const StudioTheme := preload("res://studio/studio_theme.gd")
const ToolSplash := preload("res://studio/tool_splash.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
const KitSkyActor := preload("res://world/kit/ws_kit_sky_actor.gd")
const DEFAULT_ENVIRONMENT_PATH := "res://assets/environments/act0_day_light.tres"

## the actor definition folder shared with the map editor.
const ACTOR_DIR := "user://windshear_actors"
## the optional shared actor folder shipped with the project.
const SHARED_ACTOR_DIR := "res://data/actors"
const PANEL_WIDTH := 228.0
const PANEL_FONT := 7
const TITLE_FONT := 8
const STAT_FONT := 7
const BUTTON_HEIGHT := 14.0
const ROW_HEIGHT := 17.0
const FIELD_HEIGHT := 16.0
const LABEL_WIDTH := 42.0
const TAB_HEIGHT := 15.0
const HUD_WIDTH := 126.0
const FIELD_STEP := 0.1
const ROT_STEP := 1.0
const TAB_GROUPS := ["actor", "motion", "fx", "gunfire", "sound", "file"]

## every editable actor property, grouped into the panel tabs. types:
## note, option, toggle, float, int, text, file, color and vec.
const FIELD_DEFS := [
	{"type": "note", "tab": "actor",
		"text": "new actors start blank. pick a behavior, then choose model, sound and texture files by hand."},
	{"key": "kind", "label": "behavior", "tab": "actor", "type": "option",
		"options": KitSkyActor.KIND_NAMES,
		"tooltip": "flyby, gunfire, explosion or orbit"},
	{"key": "playing", "label": "playing", "tab": "actor", "type": "toggle"},
	{"key": "model_path", "label": "model", "tab": "actor", "type": "file",
		"file_kind": "model", "title": "actor model",
		"filters": "*.glb, *.gltf, *.obj ; models"},
	{"key": "model_scale", "label": "scale", "tab": "actor", "type": "float",
		"step": 0.05},
	{"key": "model_rotation_degrees", "label": "model rot", "tab": "actor",
		"type": "vec", "step": 1.0},
	{"key": "color", "label": "tint", "tab": "actor", "type": "color"},
	{"type": "note", "tab": "actor",
		"text": "gunfire and explosion need no model: their tracers, muzzle flash and particles are built from the fields on their tabs."},

	{"type": "note", "tab": "motion", "text": "flyby path and timing"},
	{"key": "travel", "label": "travel", "tab": "motion", "type": "float",
		"step": 1.0},
	{"key": "travel_duration", "label": "duration", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "interval", "label": "delay", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "arc_height", "label": "arc", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "swing_enabled", "label": "swing", "tab": "motion", "type": "toggle"},
	{"key": "swing_height", "label": "swing h", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "swing_width", "label": "swing w", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "swing_speed", "label": "swing spd", "tab": "motion", "type": "float",
		"step": 0.1},
	{"type": "note", "tab": "motion", "text": "orbit path"},
	{"key": "orbit_radius", "label": "radius", "tab": "motion", "type": "float",
		"step": 0.5},
	{"key": "orbit_height", "label": "height", "tab": "motion", "type": "float",
		"step": 0.1},
	{"key": "orbit_speed", "label": "deg/s", "tab": "motion", "type": "float",
		"step": 5.0},
	{"type": "note", "tab": "motion",
		"text": "explosion uses delay as the seconds between bursts"},

	{"type": "note", "tab": "fx",
		"text": "afterburner plume: needs a model and the afterburner switch"},
	{"key": "afterburner_enabled", "label": "burner", "tab": "fx",
		"type": "toggle"},
	{"key": "afterburner_texture_path", "label": "burner tex", "tab": "fx",
		"type": "file", "file_kind": "texture", "title": "afterburner texture",
		"filters": "*.jpg, *.jpeg, *.png, *.webp ; textures"},
	{"key": "afterburner_color", "label": "burner col", "tab": "fx",
		"type": "color"},
	{"key": "afterburner_amount", "label": "burner amt", "tab": "fx",
		"type": "int", "step": 1.0},
	{"key": "afterburner_lifetime", "label": "burner life", "tab": "fx",
		"type": "float", "step": 0.05},
	{"key": "afterburner_speed", "label": "burner spd", "tab": "fx",
		"type": "float", "step": 0.25},
	{"key": "afterburner_size", "label": "burner size", "tab": "fx",
		"type": "float", "step": 0.05},
	{"key": "afterburner_spread", "label": "burner cone", "tab": "fx",
		"type": "float", "step": 1.0},
	{"key": "afterburner_radius", "label": "burner rad", "tab": "fx",
		"type": "float", "step": 0.05},
	{"key": "afterburner_offset", "label": "burner pos", "tab": "fx",
		"type": "vec", "step": 0.1},
	{"key": "afterburner_gravity", "label": "burner grav", "tab": "fx",
		"type": "vec", "step": 0.1},
	{"type": "note", "tab": "fx",
		"text": "explosion burst: used by the explosion behavior"},
	{"key": "blast_texture_path", "label": "blast tex", "tab": "fx",
		"type": "file", "file_kind": "texture", "title": "explosion texture",
		"filters": "*.jpg, *.jpeg, *.png, *.webp ; textures"},
	{"key": "blast_color", "label": "blast col", "tab": "fx", "type": "color"},
	{"key": "blast_amount", "label": "blast amt", "tab": "fx", "type": "int",
		"step": 1.0},
	{"key": "blast_lifetime", "label": "blast life", "tab": "fx",
		"type": "float", "step": 0.05},
	{"key": "blast_speed", "label": "blast spd", "tab": "fx", "type": "float",
		"step": 0.5},
	{"key": "blast_size", "label": "blast size", "tab": "fx", "type": "float",
		"step": 0.1},
	{"key": "blast_spread", "label": "blast cone", "tab": "fx", "type": "float",
		"step": 5.0},
	{"key": "blast_radius", "label": "blast rad", "tab": "fx", "type": "float",
		"step": 0.05},
	{"key": "blast_gravity", "label": "blast grav", "tab": "fx", "type": "vec",
		"step": 0.1},

	{"type": "note", "tab": "gunfire",
		"text": "tracers fire along the actor's local -Z axis. no model is required."},
	{"key": "fire_mode", "label": "mode", "tab": "gunfire", "type": "option",
		"options": KitSkyActor.FIRE_MODE_NAMES},
	{"key": "rate_of_fire", "label": "rate/s", "tab": "gunfire", "type": "float",
		"step": 0.5},
	{"key": "burst_count", "label": "burst", "tab": "gunfire", "type": "int",
		"step": 1.0},
	{"key": "burst_pause", "label": "pause", "tab": "gunfire", "type": "float",
		"step": 0.1},
	{"key": "gunfire_range", "label": "range", "tab": "gunfire", "type": "float",
		"step": 2.0},
	{"key": "tracer_speed", "label": "speed", "tab": "gunfire", "type": "float",
		"step": 2.0},
	{"key": "tracer_length", "label": "length", "tab": "gunfire", "type": "float",
		"step": 0.1},
	{"key": "tracer_width", "label": "thick", "tab": "gunfire", "type": "float",
		"step": 0.01},
	{"key": "tracer_spread", "label": "spread", "tab": "gunfire", "type": "float",
		"step": 0.5},
	{"key": "tracer_color", "label": "color", "tab": "gunfire", "type": "color"},
	{"key": "tracer_texture_path", "label": "tracer tex", "tab": "gunfire",
		"type": "file", "file_kind": "texture", "title": "tracer texture",
		"filters": "*.jpg, *.jpeg, *.png, *.webp ; textures"},
	{"key": "muzzle_flash_enabled", "label": "muzzle flash", "tab": "gunfire",
		"type": "toggle"},

	{"type": "note", "tab": "sound",
		"text": "an optional audio file. gunfire plays it per round, explosion per burst, and flyby and orbit loop it."},
	{"key": "sound_path", "label": "sound", "tab": "sound", "type": "file",
		"file_kind": "sound", "title": "actor sound",
		"filters": "*.ogg, *.wav, *.mp3 ; sounds"},
	{"key": "sound_volume_db", "label": "volume db", "tab": "sound",
		"type": "float", "step": 0.5},
	{"key": "sound_pitch", "label": "pitch", "tab": "sound", "type": "float",
		"step": 0.05},
	{"key": "sound_loop", "label": "loop", "tab": "sound", "type": "toggle"},
]

var _theme: Theme
var _camera: Camera3D
var _subviewport: SubViewport
var _viewport_container: TextureRect
var _preview_root: Node3D
var _actor: KitSkyActor
var _values: Dictionary = {}
var _actor_name := ""
var _field_defs: Dictionary = {}
var _field_types: Dictionary = {}
var _field_widgets: Dictionary = {}
var _vector_widgets: Dictionary = {}
var _syncing := false
var _orbiting := false
var _cam_target := Vector3.ZERO
var _cam_yaw := 0.0
var _cam_pitch := 0.18
var _cam_distance := 34.0
var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := "actor"
var _tab_label: Label
var _hud_title: Label
var _hud_stats: Label
var _hud_detail: Label
var _status: Label
var _name_edit: LineEdit
var _library_opt: OptionButton
var _library_paths: Array = []
var _file_dialog: FileDialog
var _dialog_action := ""
var _last_kind := -1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().set("gui_embed_subwindows", false)
	_build_view()
	_build_camera()
	_build_environment()
	_build_guides()
	_build_ui()
	_build_file_dialog()
	if _file_dialog != null and _theme != null:
		_file_dialog.theme = _build_dialog_theme()
	_refresh_library()
	_new_blank_actor()
	StudioWidgets.add_workspace_bar(self, "Actors")
	if StudioWidgets.wants_splash():
		add_child(ToolSplash.new())


func _exit_tree() -> void:
	if Engine.has_meta("ws_skip_splash"):
		Engine.remove_meta("ws_skip_splash")


func _build_view() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ViewLayer"
	layer.layer = 0
	add_child(layer)
	_viewport_container = TextureRect.new()
	_viewport_container.name = "ViewportContainer"
	_viewport_container.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_viewport_container.stretch_mode = TextureRect.STRETCH_SCALE
	_viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport_container.anchor_left = 0.0
	_viewport_container.anchor_top = 0.0
	_viewport_container.anchor_right = 1.0
	_viewport_container.anchor_bottom = 1.0
	_viewport_container.offset_left = 0.0
	_viewport_container.offset_top = 0.0
	_viewport_container.offset_right = -PANEL_WIDTH
	_viewport_container.offset_bottom = 0.0
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_viewport_container)
	_subviewport = SubViewport.new()
	_subviewport.name = "ActorViewport"
	_subviewport.own_world_3d = false
	_subviewport.handle_input_locally = false
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.add_child(_subviewport)
	_viewport_container.texture = _subviewport.get_texture()
	_preview_root = Node3D.new()
	_preview_root.name = "PreviewRoot"
	_subviewport.add_child(_preview_root)
	get_window().size_changed.connect(_sync_viewport_size)
	_sync_viewport_size.call_deferred()


## keeps the 3D subviewport at the exact pixel resolution of its part of the
## window, so the picture is not blurred by a fixed guess at the window scale.
func _sync_viewport_size() -> void:
	if _viewport_container == null or _subviewport == null:
		return
	var base := _viewport_container.size
	if base.x <= 1.0 or base.y <= 1.0:
		base = get_viewport().get_visible_rect().size
	var visible := get_viewport().get_visible_rect().size
	var factor := 1.0
	if visible.x > 0.0 and visible.y > 0.0:
		factor = maxf(1.0, maxf(
			float(get_window().size.x) / visible.x,
			float(get_window().size.y) / visible.y))
	_subviewport.size = Vector2i(
		maxi(int(round(base.x * factor)), 1),
		maxi(int(round(base.y * factor)), 1))


## builds the preview camera and frames it on the actor.
func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "PreviewCamera"
	_camera.current = true
	_camera.fov = 70.0
	_camera.near = 0.05
	_camera.far = 600.0
	_subviewport.add_child(_camera)
	_update_camera()


## points the orbit camera at its target from the yaw, pitch and distance.
func _update_camera() -> void:
	if _camera == null:
		return
	var cp := Vector3(
		sin(_cam_yaw) * cos(_cam_pitch),
		sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)) * _cam_distance
	_camera.position = _cam_target + cp
	_camera.look_at(_cam_target, Vector3.UP)


## picks a camera angle that shows the chosen behavior clearly.
func _frame_for_kind(kind_value: int, force: bool = false) -> void:
	if not force and kind_value == _last_kind:
		return
	_last_kind = kind_value
	match clampi(kind_value, 0, KitSkyActor.KIND_NAMES.size() - 1):
		KitSkyActor.Kind.GUNFIRE:
			_cam_target = Vector3(0.0, 0.0, -8.0)
			_cam_yaw = 0.55
			_cam_pitch = 0.2
			_cam_distance = 28.0
		KitSkyActor.Kind.EXPLOSION:
			_cam_target = Vector3.ZERO
			_cam_yaw = 0.55
			_cam_pitch = 0.16
			_cam_distance = 22.0
		KitSkyActor.Kind.ORBIT:
			_cam_target = Vector3.ZERO
			_cam_yaw = 0.0
			_cam_pitch = 0.45
			_cam_distance = 36.0
		_:
			_cam_target = Vector3.ZERO
			_cam_yaw = 0.0
			_cam_pitch = 0.18
			_cam_distance = 34.0
	_update_camera()


## the preview sun and sky, copied from the shared day environment.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "PreviewSun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 0.75
	_subviewport.add_child(sun)
	var environment := _make_actor_environment()
	if environment == null:
		return
	var world_environment := WorldEnvironment.new()
	world_environment.name = "PreviewEnvironment"
	world_environment.environment = environment
	_subviewport.add_child(world_environment)


## a private copy of the day lighting so actor previews never alter shared data.
func _make_actor_environment() -> Environment:
	var shared := load(DEFAULT_ENVIRONMENT_PATH) as Environment
	if shared != null:
		var copy := shared.duplicate() as Environment
		if copy != null:
			copy.fog_enabled = false
			return copy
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


## an editor-only ring and axis cross marking the actor origin.
func _build_guides() -> void:
	var guides := Node3D.new()
	guides.name = "Guides"
	_preview_root.add_child(guides)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.05
	ring_mesh.outer_radius = 1.15
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 6
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.albedo_color = Color(0.45, 0.85, 1.0, 0.45)
	var ring := MeshInstance3D.new()
	ring.name = "OriginRing"
	ring.mesh = ring_mesh
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guides.add_child(ring)
	var axes := [
		[Vector3(1.6, 0.03, 0.03), Vector3(0.8, 0.0, 0.0), Color(1.0, 0.32, 0.28, 0.8)],
		[Vector3(0.03, 1.6, 0.03), Vector3(0.0, 0.8, 0.0), Color(0.36, 1.0, 0.45, 0.8)],
		[Vector3(0.03, 0.03, 1.6), Vector3(0.0, 0.0, 0.8), Color(0.35, 0.58, 1.0, 0.8)],
	]
	for entry in axes:
		var box := BoxMesh.new()
		box.size = entry[0]
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = entry[2]
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.material_override = material
		mesh.position = entry[1]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		guides.add_child(mesh)


func _build_ui() -> void:
	_theme = StudioTheme.build()
	var layer := CanvasLayer.new()
	layer.name = "ActorUI"
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.name = "Root"
	root.theme = _theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_build_readout(root)
	_build_hint_strip(root)
	_build_panel(root)


func _build_readout(root: Control) -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(3.0, 24.0)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	_tab_label = Label.new()
	_tab_label.text = "ACTOR"
	_tab_label.add_theme_stylebox_override("normal",
		_theme.get_stylebox("pressed", "StudioTab"))
	_tab_label.add_theme_font_size_override("font_size", TITLE_FONT)
	_tab_label.add_theme_color_override("font_color", Color.WHITE)
	_tab_label.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	_tab_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tab_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tab_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_tab_label)
	var panel := PanelContainer.new()
	panel.name = "ReadoutPanel"
	panel.custom_minimum_size = Vector2(HUD_WIDTH, 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	_hud_title = _label("blank actor", TITLE_FONT)
	_hud_title.clip_text = true
	column.add_child(_hud_title)
	_hud_stats = _label("flyby  no model", STAT_FONT)
	_hud_stats.clip_text = true
	column.add_child(_hud_stats)
	_hud_detail = _label("", STAT_FONT)
	_hud_detail.clip_text = true
	_hud_detail.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	column.add_child(_hud_detail)


func _build_hint_strip(root: Control) -> void:
	var hint_panel := PanelContainer.new()
	hint_panel.name = "HintStrip"
	hint_panel.theme_type_variation = "StudioHint"
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 1.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 3.0
	hint_panel.offset_right = -PANEL_WIDTH - 3.0
	hint_panel.offset_top = -20.0
	hint_panel.offset_bottom = -3.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_panel)
	var hint := _label(
		"RMB drag orbit   wheel zoom   F frame   Enter commits fields",
		STAT_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_panel.add_child(hint)


func _build_panel(root: Control) -> void:
	var panel_root := Control.new()
	panel_root.name = "PanelRoot"
	panel_root.anchor_left = 1.0
	panel_root.anchor_right = 1.0
	panel_root.anchor_top = 0.0
	panel_root.anchor_bottom = 1.0
	panel_root.offset_left = -PANEL_WIDTH
	panel_root.offset_right = 0.0
	panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel_root)
	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 0)
	panel_root.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tabs := HFlowContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("h_separation", 1)
	tabs.add_theme_constant_override("v_separation", 2)
	shell.add_child(tabs)
	var tab_group := ButtonGroup.new()
	for group_name in TAB_GROUPS:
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
	var panel := PanelContainer.new()
	panel.name = "ActorPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label("actor maker", TITLE_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "Rows"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var rows_root := VBoxContainer.new()
	rows_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_root.add_theme_constant_override("separation", 2)
	scroll.add_child(rows_root)
	for group_name in TAB_GROUPS:
		var group_rows := VBoxContainer.new()
		group_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group_rows.add_theme_constant_override("separation", 2)
		group_rows.visible = str(group_name) == _active_group
		rows_root.add_child(group_rows)
		_group_rows[str(group_name)] = group_rows
	for def in FIELD_DEFS:
		var tab_name := str((def as Dictionary).get("tab", "actor"))
		var group_rows: VBoxContainer = _group_rows.get(tab_name) as VBoxContainer
		if group_rows != null:
			_build_field_widget(group_rows, def as Dictionary)
	_build_file_group(_group_rows["file"] as VBoxContainer)
	_status = _label("", STAT_FONT)
	_status.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	column.add_child(_status)


## builds one row for a field definition.
func _build_field_widget(col: VBoxContainer, def: Dictionary) -> void:
	var type := str(def.get("type", "float"))
	var key := str(def.get("key", ""))
	var label := str(def.get("label", key))
	if type == "note":
		col.add_child(_note_label(str(def.get("text", ""))))
		return
	_field_defs[key] = def
	_field_types[key] = type
	match type:
		"option":
			var option := _make_option(def.get("options", []))
			option.item_selected.connect(_on_option_changed.bind(key))
			col.add_child(_labeled_row(label, option))
			_field_widgets[key] = option
		"toggle":
			var button := _button("off")
			button.toggle_mode = true
			button.toggled.connect(_on_toggle_changed.bind(button, key))
			col.add_child(_labeled_row(label, button))
			_field_widgets[key] = button
		"float", "int":
			var step := float(def.get("step", FIELD_STEP))
			var edit := _labeled_field_row(col, label, "", step)
			edit.text_submitted.connect(func(_text: String) -> void:
				_commit_field(key))
			edit.focus_exited.connect(_commit_field.bind(key))
			_field_widgets[key] = edit
		"text", "file", "color":
			var edit := _labeled_field_row(col, label, "", 0.0)
			edit.text_submitted.connect(func(_text: String) -> void:
				_commit_field(key))
			edit.focus_exited.connect(_commit_field.bind(key))
			_field_widgets[key] = edit
			if type == "file":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 2)
				col.add_child(row)
				var pick := _button("pick file...")
				pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pick.pressed.connect(_pick_file.bind(key))
				row.add_child(pick)
				var clear := _button("clear")
				clear.pressed.connect(_clear_file_field.bind(key))
				row.add_child(clear)
		"vec":
			var triple := _make_vector_widget(col, label, def)
			_vector_widgets[key] = triple
			_field_widgets[key] = triple


## builds a labeled triple of number fields and wires their commits.
func _make_vector_widget(col: VBoxContainer,
		label: String, def: Dictionary) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := str(def.get("key", ""))
	var step := float(def.get("step", FIELD_STEP))
	var edits := {}
	for axis in ["x", "y", "z"]:
		var edit := _add_field(row, "0.00", step)
		edit.text_submitted.connect(func(_text: String) -> void:
			_commit_vector(key))
		edit.focus_exited.connect(_commit_vector.bind(key))
		edits[str(axis)] = edit
	col.add_child(_labeled_row(label, row))
	return edits


## the custom file tab: actor name, new/save/load and the saved actor library.
func _build_file_group(col: VBoxContainer) -> void:
	col.add_child(_note_label(
		"save actors as JSON in user://windshear_actors. the map editor loads the same files as sky actor pieces."))
	_name_edit = _labeled_field_row(col, "name", "", 0.0)
	_name_edit.tooltip_text = "file name used by save actor"
	_name_edit.text_changed.connect(_on_actor_name_changed)
	col.add_child(_button("new blank actor", _new_blank_actor))
	col.add_child(_button("save actor", _save_actor_to_library))
	col.add_child(_button("save actor as...", _open_save_actor_dialog))
	col.add_child(_button("load actor file...", _open_load_actor_dialog))
	_library_opt = _make_option(["none"])
	col.add_child(_labeled_row("saved", _library_opt))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	col.add_child(row)
	var load_button := _button("load saved")
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(_load_library_actor)
	row.add_child(load_button)
	var delete_button := _button("delete")
	delete_button.pressed.connect(_delete_library_actor)
	row.add_child(delete_button)
	col.add_child(_button("refresh list", _refresh_library))
	col.add_child(_note_label(
		"every new actor starts blank with no model, sound or texture. choose those files by hand on the actor, fx, gunfire and sound tabs."))


func _on_group_tab(group_name: String) -> void:
	_active_group = group_name
	for name in _group_rows.keys():
		(_group_rows[name] as Control).visible = str(name) == group_name
	var tab: Button = _group_tabs.get(group_name)
	if tab != null:
		tab.button_pressed = true


## replaces the preview actor with a fresh, entirely blank actor.
func _new_blank_actor() -> void:
	if _actor != null and is_instance_valid(_actor):
		if _actor.get_parent() != null:
			_actor.get_parent().remove_child(_actor)
		_actor.queue_free()
	_actor = KitSkyActor.new()
	_actor.name = "PreviewActor"
	_preview_root.add_child(_actor)
	_values = _actor.to_dict()
	_actor_name = ""
	if _name_edit != null and _name_edit.text != "":
		_name_edit.text = ""
	_last_kind = -1
	_sync_widgets_from_values()
	_frame_for_kind(int(_values.get("kind", 0)), true)
	_refresh_summary()
	_set_status("new blank actor ready")


## pushes every committed value onto the preview actor.
func _apply_values_to_actor() -> void:
	if _actor == null or not is_instance_valid(_actor):
		return
	_actor.apply_dict(_values)
	_values = _actor.to_dict()
	_refresh_summary()


## calls one of the two-argument edit commits from a LineEdit signal.
func _commit_field(key: String) -> void:
	if _syncing:
		return
	var widget: Control = _field_widgets.get(key) as Control
	if widget == null:
		return
	var type := str(_field_types.get(key, "text"))
	match type:
		"float":
			var raw := (widget as LineEdit).text.strip_edges()
			var fallback := _native_float(_values.get(key), 0.0)
			_values[key] = float(raw) if raw.is_valid_float() else fallback
		"int":
			var raw_int := (widget as LineEdit).text.strip_edges()
			var fallback_int := _native_float(_values.get(key), 0.0)
			_values[key] = int(round(float(raw_int) if raw_int.is_valid_float() else fallback_int))
		"color":
			var text := (widget as LineEdit).text.strip_edges()
			var current := _native_color(_values.get(key), Color.WHITE)
			if text.is_empty():
				_values[key] = current
			else:
				var parsed := Color.from_string(text, current)
				if text.length() <= 6 and not text.begins_with("00000000"):
					parsed.a = current.a
				_values[key] = parsed
		_:
			_values[key] = (widget as LineEdit).text.strip_edges()
	_apply_values_to_actor()
	_sync_widgets_from_values()
	_set_status(str(key).replace("_", " ") + " applied")


func _commit_vector(key: String) -> void:
	if _syncing:
		return
	var edits := _vector_widgets.get(key, {}) as Dictionary
	if edits.is_empty():
		return
	var current := _native_vec(_values.get(key), Vector3.ZERO)
	var result := current
	for i in 3:
		var axis := ["x", "y", "z"][i] as String
		var edit := edits.get(axis) as LineEdit
		if edit == null:
			continue
		var text := edit.text.strip_edges()
		if text.is_valid_float():
			result[i] = float(text)
	_values[key] = result
	_apply_values_to_actor()
	_sync_widgets_from_values()
	_set_status(str(key).replace("_", " ") + " applied")


func _on_option_changed(index: int, key: String) -> void:
	if _syncing:
		return
	_values[key] = index
	_apply_values_to_actor()
	if key == "kind":
		_frame_for_kind(index, true)
	_sync_widgets_from_values()
	_set_status(str(key).replace("_", " ") + " set")


func _on_toggle_changed(pressed: bool, button: Button, key: String) -> void:
	if _syncing:
		return
	button.text = "on" if pressed else "off"
	_values[key] = pressed
	_apply_values_to_actor()
	_set_status(str(key).replace("_", " ") + " " + ("on" if pressed else "off"))


## opens a file picker for one file field.
func _pick_file(key: String) -> void:
	var def := _field_defs.get(key, {}) as Dictionary
	if def.is_empty() or _file_dialog == null:
		return
	_open_dialog("field:" + key, str(def.get("title", key)),
		PackedStringArray([str(def.get("filters", "*.* ; files"))]))


## clears one file field back to blank.
func _clear_file_field(key: String) -> void:
	_values[key] = ""
	_apply_values_to_actor()
	_sync_widgets_from_values()
	_set_status(str(key).replace("_", " ") + " cleared")


## copies a chosen file into the project and writes its path onto the field.
func _apply_picked_file(key: String, path: String) -> void:
	var def := _field_defs.get(key, {}) as Dictionary
	var kind := str(def.get("file_kind", "texture"))
	var dest := _import_asset(path, kind)
	if dest.is_empty():
		_set_status("could not use " + path.get_file() + " for " + key)
		return
	_values[key] = dest
	_apply_values_to_actor()
	_sync_widgets_from_values()
	_set_status(str(key).replace("_", " ") + " set to " + dest.get_file())


## validates and imports a file into the matching project asset folder.
func _import_asset(source: String, kind: String) -> String:
	var ext := source.get_extension().to_lower()
	match kind:
		"model":
			if ext != "glb" and ext != "gltf" and ext != "obj":
				return ""
		"sound":
			if ext != "ogg" and ext != "wav" and ext != "mp3":
				return ""
		_:
			if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
				return ""
	var localized := ProjectSettings.localize_path(source)
	if localized.begins_with("res://") and FileAccess.file_exists(localized):
		return localized
	var target_dir := "res://assets/textures"
	if kind == "model":
		target_dir = "res://assets/models"
	elif kind == "sound":
		target_dir = "res://assets/sounds"
	var dest := _copy_into_dir(source, target_dir)
	if dest.is_empty():
		return ""
	if kind == "model":
		if ext == "obj":
			_copy_obj_companions(source)
		elif ext == "gltf":
			_copy_gltf_companions(source)
	return dest


## updates every widget from the native or file-style value dictionary.
func _sync_widgets_from_values() -> void:
	_syncing = true
	for key in _field_widgets.keys():
		var widget: Variant = _field_widgets[key]
		var type := str(_field_types.get(key, "text"))
		var value: Variant = _values.get(key)
		match type:
			"option":
				var option := widget as OptionButton
				if option != null:
					option.select(clampi(int(value), 0,
						maxi(option.item_count - 1, 0)))
			"toggle":
				var button := widget as Button
				if button != null:
					var on := bool(value)
					button.set_pressed_no_signal(on)
					button.text = "on" if on else "off"
			"float":
				var edit := widget as LineEdit
				if edit != null:
					edit.text = "%.2f" % _native_float(value, 0.0)
			"int":
				var edit_int := widget as LineEdit
				if edit_int != null:
					edit_int.text = str(int(round(_native_float(value, 0.0))))
			"color":
				var edit_color := widget as LineEdit
				if edit_color != null:
					edit_color.text = _native_color(value, Color.WHITE).to_html(false)
			"text", "file":
				var edit_text := widget as LineEdit
				if edit_text != null:
					edit_text.text = str(value) if value != null else ""
			"vec":
				var edits := widget as Dictionary
				var vec := _native_vec(value, Vector3.ZERO)
				for i in 3:
					var axis := ["x", "y", "z"][i] as String
					var edit_vec := edits.get(axis) as LineEdit
					if edit_vec != null:
						edit_vec.text = "%.2f" % vec[i]
	_syncing = false


func _native_float(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		return float(value)
	if value is String and (value as String).is_valid_float():
		return float(value)
	return fallback


func _native_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value as Color
	if value is Array:
		var arr: Array = value
		if arr.size() >= 3:
			var alpha := float(arr[3]) if arr.size() >= 4 else 1.0
			return Color(float(arr[0]), float(arr[1]), float(arr[2]), alpha)
	if value is String:
		return Color.from_string(str(value), fallback)
	return fallback


func _native_vec(value: Variant, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value as Vector3
	if value is Array:
		var arr: Array = value
		if arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


func _refresh_summary() -> void:
	var kind_index := clampi(int(_values.get("kind", 0)), 0,
		KitSkyActor.KIND_NAMES.size() - 1)
	var kind_name := str(KitSkyActor.KIND_NAMES[kind_index])
	var model := str(_values.get("model_path", ""))
	var sound := str(_values.get("sound_path", ""))
	if _hud_title != null:
		_hud_title.text = _actor_name if not _actor_name.is_empty() else "blank actor"
	if _hud_stats != null:
		var model_text := "no model"
		if not model.is_empty():
			model_text = model.get_file()
		_hud_stats.text = "%s  %s" % [kind_name, model_text]
	if _hud_detail != null:
		var detail := PackedStringArray()
		match kind_index:
			KitSkyActor.Kind.GUNFIRE:
				var mode_index := clampi(int(_values.get("fire_mode", 0)), 0, 1)
				detail.append("%s %s/s" % [
					str(KitSkyActor.FIRE_MODE_NAMES[mode_index]),
					_format_number(_native_float(_values.get("rate_of_fire"), 8.0))])
			KitSkyActor.Kind.EXPLOSION:
				detail.append("every %ss" % _format_number(
					_native_float(_values.get("interval"), 3.0)))
			KitSkyActor.Kind.ORBIT:
				detail.append("r %sm" % _format_number(
					_native_float(_values.get("orbit_radius"), 18.0)))
			_:
				detail.append("travel %sm" % _format_number(
					_native_float(_values.get("travel"), 90.0)))
		if not sound.is_empty():
			detail.append("sound " + sound.get_file())
		if _actor != null and _actor.has_model():
			detail.append("model loaded")
		_hud_detail.text = "  ".join(detail)


func _format_number(value: float) -> String:
	if absf(value - round(value)) < 0.005:
		return str(int(round(value)))
	return "%.2f" % value


func _on_actor_name_changed(text: String) -> void:
	_actor_name = text.strip_edges()
	_refresh_summary()


## commits every edit field before a save, so no typed change is left behind.
func _commit_all_fields() -> void:
	if _syncing:
		return
	for key in _field_types.keys():
		var type := str(_field_types[key])
		if type == "vec":
			_commit_vector(str(key))
		elif type == "float" or type == "int" or type == "color" \
				or type == "text" or type == "file":
			_commit_field(str(key))


func _saved_actor_name_from_widgets() -> String:
	var raw := _name_edit.text.strip_edges() if _name_edit != null else _actor_name
	var clean := raw.validate_filename().strip_edges()
	if clean.is_empty():
		clean = "actor"
	_actor_name = clean
	return clean


## saves the current actor into the shared user actor folder.
func _save_actor_to_library() -> void:
	_commit_all_fields()
	var clean := _saved_actor_name_from_widgets()
	_apply_values_to_actor()
	var target := ACTOR_DIR.path_join(clean + ".json")
	if _actor.save_actor_file(target, clean):
		_refresh_library()
		_set_status("saved " + target.get_file())
	else:
		_set_status("could not save " + target.get_file())


## opens the save dialog for an actor file somewhere else.
func _open_save_actor_dialog() -> void:
	_commit_all_fields()
	_saved_actor_name_from_widgets()
	_open_dialog("save_actor_as", "save actor as",
		PackedStringArray(["*.json ; actor files"]),
		FileDialog.FILE_MODE_SAVE_FILE)
	if _file_dialog != null:
		_file_dialog.current_file = _actor_name + ".json"
		DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(ACTOR_DIR))
		_file_dialog.current_dir = ProjectSettings.globalize_path(ACTOR_DIR)


## opens the picker for an actor JSON file.
func _open_load_actor_dialog() -> void:
	_open_dialog("load_actor_file", "load actor file",
		PackedStringArray(["*.json ; actor files"]))
	if _file_dialog != null:
		DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(ACTOR_DIR))
		_file_dialog.current_dir = ProjectSettings.globalize_path(ACTOR_DIR)


## pops the shared file picker.
func _open_dialog(action: String, title: String,
		filters: PackedStringArray, mode: int = FileDialog.FILE_MODE_OPEN_FILE) -> void:
	if _file_dialog == null:
		return
	_dialog_action = action
	_file_dialog.title = title
	_file_dialog.filters = filters
	_file_dialog.file_mode = mode
	_file_dialog.popup_centered_ratio(0.8)


func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = false
	_file_dialog.current_dir = ProjectSettings.globalize_path("res://")
	add_child(_file_dialog)
	_file_dialog.file_selected.connect(_on_file_selected)


func _build_dialog_theme() -> Theme:
	var dialog_theme := ThemeDB.get_default_theme().duplicate() as Theme
	if dialog_theme == null or _theme == null:
		return _theme
	var font: Font = _theme.default_font
	for raw_type in dialog_theme.get_type_list():
		var type_name := StringName(str(raw_type))
		if dialog_theme.has_font_size("font_size", type_name):
			dialog_theme.set_font_size("font_size", type_name, 8)
		if font != null and dialog_theme.has_font("font", type_name):
			dialog_theme.set_font("font", type_name, font)
	if font != null:
		dialog_theme.set_font("title_font", "Window", font)
	dialog_theme.set_font_size("title_font_size", "Window", TITLE_FONT)
	dialog_theme.default_font = font
	dialog_theme.default_font_size = 8
	return dialog_theme


func _on_file_selected(path: String) -> void:
	if _dialog_action.begins_with("field:"):
		_apply_picked_file(_dialog_action.substr(6), path)
	elif _dialog_action == "save_actor_as":
		_save_actor_to_path(path)
	elif _dialog_action == "load_actor_file":
		_load_actor_from_path(path)


## writes the actor file chosen in the save dialog.
func _save_actor_to_path(path: String) -> bool:
	var clean := path.strip_edges()
	if clean.is_empty():
		return false
	if not clean.begins_with("res://") and not clean.begins_with("user://"):
		clean = ProjectSettings.localize_path(clean)
	if clean.get_extension().to_lower() != "json":
		clean += ".json"
	_commit_all_fields()
	var actor_name := _saved_actor_name_from_widgets()
	_apply_values_to_actor()
	if not _actor.save_actor_file(clean, actor_name):
		_set_status("could not save " + clean.get_file())
		return false
	_refresh_library()
	_set_status("saved " + clean.get_file())
	return true


## loads an actor file into the preview and the panel.
func _load_actor_from_path(path: String) -> bool:
	if _actor == null:
		return false
	if not _actor.load_actor_file(path):
		_set_status("could not read actor " + path.get_file())
		return false
	_values = _actor.to_dict()
	var parsed_name := ""
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		parsed_name = str((parsed as Dictionary).get("name", ""))
	if parsed_name.strip_edges().is_empty():
		parsed_name = path.get_file().get_basename()
	_actor_name = parsed_name
	if _name_edit != null:
		_name_edit.text = _actor_name
	_last_kind = -1
	_sync_widgets_from_values()
	_frame_for_kind(int(_values.get("kind", 0)), true)
	_refresh_summary()
	_set_status("loaded actor " + path.get_file())
	return true


## rescans both actor folders for saved JSON definitions.
func _refresh_library() -> void:
	if _library_opt == null:
		return
	_library_opt.clear()
	_library_paths.clear()
	_library_opt.add_item("none")
	_library_paths.append("")
	var seen := {}
	for directory in [ACTOR_DIR, SHARED_ACTOR_DIR]:
		var dir := DirAccess.open(str(directory))
		if dir == null:
			continue
		var files: Array = Array(dir.get_files())
		files.sort()
		for raw_file in files:
			var file_name := str(raw_file)
			if not file_name.to_lower().ends_with(".json"):
				continue
			var full := str(directory).path_join(file_name)
			if seen.has(full):
				continue
			seen[full] = true
			_library_opt.add_item(file_name.get_basename())
			_library_paths.append(full)


## loads the actor picked in the saved dropdown.
func _load_library_actor() -> void:
	if _library_opt == null or _library_paths.is_empty():
		return
	var index := _library_opt.selected
	if index <= 0 or index >= _library_paths.size():
		_set_status("pick a saved actor first")
		return
	_load_actor_from_path(str(_library_paths[index]))


## removes the picked actor file from the user actor folder.
func _delete_library_actor() -> void:
	if _library_opt == null or _library_paths.is_empty():
		return
	var index := _library_opt.selected
	if index <= 0 or index >= _library_paths.size():
		_set_status("pick a saved actor to delete first")
		return
	var path := str(_library_paths[index])
	var absolute := ProjectSettings.globalize_path(path)
	var allowed := ProjectSettings.globalize_path(ACTOR_DIR)
	if not absolute.begins_with(allowed):
		_set_status("shared actors cannot be deleted here")
		return
	if DirAccess.remove_absolute(absolute) != OK:
		_set_status("could not delete " + path.get_file())
		return
	_refresh_library()
	_set_status("deleted " + path.get_file())


## handles orbit camera input and the frame shortcut.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = button.pressed
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_distance = maxf(_cam_distance * 0.9, 2.0)
			_update_camera()
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_distance = minf(_cam_distance * 1.1, 300.0)
			_update_camera()
	elif event is InputEventMouseMotion and _orbiting:
		var motion := event as InputEventMouseMotion
		_cam_yaw -= motion.relative.x * 0.008
		_cam_pitch = clampf(_cam_pitch + motion.relative.y * 0.006, -1.2, 1.4)
		_update_camera()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and key.keycode == KEY_F:
			_frame_for_kind(int(_values.get("kind", 0)), true)


func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.tooltip_text = message


func _label(text: String, font_size: int = PANEL_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _row_label(text: String) -> Label:
	var label := _label(text, PANEL_FONT)
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


func _note_label(text: String) -> Label:
	var label := _label(text, STAT_FONT)
	label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _labeled_row(text: String, content: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(text))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	return row


func _button(text: String, callback: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", PANEL_FONT)
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


func _make_option(items: Array) -> OptionButton:
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", PANEL_FONT)
	for item in items:
		option.add_item(str(item))
	return option


func _add_field(parent: Control, text: String, step: float) -> LineEdit:
	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(0.0, FIELD_HEIGHT)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	field.tooltip_text = "type a value, or click the arrows" if step > 0.0 \
		else "type a value"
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
	edit.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	field.add_child(edit)
	field.gui_input.connect(_on_field_gui_input.bind(edit, step, field))
	return edit


func _on_field_gui_input(event: InputEvent, edit: LineEdit, step: float,
		field: Control) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or step <= 0.0:
		return
	if button.position.x < field.size.x - 14.0:
		return
	var direction := 0.0
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		direction = 1.0
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		direction = -1.0
	elif button.button_index == MOUSE_BUTTON_LEFT:
		direction = 1.0 if button.position.y < field.size.y * 0.5 else -1.0
	else:
		return
	var value := _parse_float_edit(edit, 0.0) + step * direction
	edit.text = "%.2f" % value
	edit.text_submitted.emit(edit.text)
	field.accept_event()


func _labeled_field_row(col: VBoxContainer, label: String, text: String,
		step: float) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(label))
	var edit := _add_field(row, text, step)
	col.add_child(row)
	return edit


func _parse_float_edit(edit: LineEdit, fallback: float) -> float:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if not text.is_valid_float():
		return fallback
	return float(text)


## copies a source file into a project folder, returning its res:// path.
func _copy_into_dir(source: String, target_dir: String) -> String:
	return _copy_relative(source, target_dir, source.get_file())


## turns a relative path from a model file into one that stays inside the
## target folder.
func _safe_relative(rel: String) -> String:
	var clean := rel.replace("\\", "/")
	if clean.is_absolute_path() or clean.contains(":"):
		return clean.get_file()
	clean = clean.simplify_path()
	while clean.begins_with("../"):
		clean = clean.substr(3)
	if clean == "." or clean == ".." or clean.is_empty():
		return ""
	if clean.begins_with("/"):
		return clean.get_file()
	return clean


## copies a source file into the target folder and creates folders along the way.
func _copy_relative(source: String, target_dir: String, rel: String) -> String:
	var clean := _safe_relative(rel)
	if clean.is_empty():
		return ""
	var target := target_dir.path_join(clean)
	var abs_source := ProjectSettings.globalize_path(source)
	var abs_target := ProjectSettings.globalize_path(target)
	if abs_source == abs_target:
		return target
	if not FileAccess.file_exists(abs_source):
		return ""
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(target.get_base_dir()))
	if FileAccess.file_exists(abs_target):
		DirAccess.remove_absolute(abs_target)
	var err := DirAccess.copy_absolute(abs_source, abs_target)
	if err != OK:
		return ""
	return target


## brings an obj's .mtl and its diffuse texture along into assets/models.
func _copy_obj_companions(source: String) -> void:
	var text := FileAccess.get_file_as_string(source)
	if text.is_empty():
		return
	var source_dir := source.get_base_dir()
	var seen_mtl := {}
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if not line.begins_with("mtllib "):
			continue
		var mtl_name := line.substr(7).strip_edges()
		if mtl_name.is_empty():
			continue
		var clean_mtl := _safe_relative(mtl_name)
		if clean_mtl.is_empty() or seen_mtl.has(clean_mtl):
			continue
		seen_mtl[clean_mtl] = true
		var mtl_source := mtl_name if mtl_name.is_absolute_path() \
			else source_dir.path_join(mtl_name)
		if not FileAccess.file_exists(mtl_source):
			continue
		_copy_relative(mtl_source, "res://assets/models", clean_mtl)
		var mtl_dir := clean_mtl.get_base_dir()
		var mtl_text := FileAccess.get_file_as_string(mtl_source)
		for raw_tex in mtl_text.split("\n"):
			var tex_line := raw_tex.strip_edges()
			if not tex_line.begins_with("map_Kd"):
				continue
			var parts := tex_line.split(" ", false)
			if parts.size() < 2:
				continue
			var tex_name := " ".join(PackedStringArray(parts.slice(1))).strip_edges()
			if tex_name.begins_with("\"") and tex_name.ends_with("\"") \
					and tex_name.length() >= 2:
				tex_name = tex_name.substr(1, tex_name.length() - 2)
			var clean_tex := _safe_relative(tex_name)
			if clean_tex.is_empty():
				continue
			var tex_source := tex_name if tex_name.is_absolute_path() \
				else mtl_source.get_base_dir().path_join(tex_name)
			if not FileAccess.file_exists(tex_source):
				continue
			var target_rel := clean_tex
			if not mtl_dir.is_empty() and not mtl_dir.begins_with("."):
				target_rel = mtl_dir.path_join(clean_tex)
			_copy_relative(tex_source, "res://assets/models", target_rel)


## brings a gltf's external buffers and images along into assets/models.
func _copy_gltf_companions(source: String) -> void:
	var text := FileAccess.get_file_as_string(source)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	var source_dir := source.get_base_dir()
	for section in ["buffers", "images"]:
		var entries: Variant = data.get(section, [])
		if not (entries is Array):
			continue
		for entry in (entries as Array):
			if not (entry is Dictionary):
				continue
			var uri: Variant = (entry as Dictionary).get("uri", "")
			if not (uri is String):
				continue
			var uri_text := uri as String
			if uri_text.is_empty() or uri_text.begins_with("data:"):
				continue
			var decoded := uri_text.uri_decode()
			var clean := _safe_relative(decoded)
			if clean.is_empty():
				continue
			var companion := source_dir.path_join(decoded)
			if FileAccess.file_exists(companion):
				_copy_relative(companion, "res://assets/models", clean)
