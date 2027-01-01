# WindShear — the character playermodel editor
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
## the playermodel tool. one model, one panel, the same look as the studio and
## the map editor.
##
## [br]- open a model (glb, gltf, obj or any Godot scene) and see its skeleton;
## [br]- pose any bone and reset the pose;
## [br]- play, scrub and import animations;
## [br]- place the first-person camera on the model and preview through it;
## [br]- attach a main and an offhand weapon to any bone and pose them together;
## [br]- save and load the whole character setup as a small JSON file.
extends Node3D

## the studio theme, shared by every WindShear tool.
const StudioTheme := preload("res://studio/studio_theme.gd")
## the startup splash.
const ToolSplash := preload("res://studio/tool_splash.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
## the runtime model loader.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")
const CameraFX := preload("res://studio/camera_fx.gd")
## the surface helper, for validating saved skybox resources.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the bright day lighting copied for the preview.
const DEFAULT_ENVIRONMENT_PATH := "res://assets/environments/act0_day_light.tres"

## the panel width in studio units.
const PANEL_WIDTH := 228.0
## the width of the readout panel at the top left.
const HUD_WIDTH := 164.0
## the font size of panel rows.
const PANEL_FONT := 7
## the font size of titles.
const TITLE_FONT := 8
## the font size of readout text.
const STAT_FONT := 7
## the font size of the hint strip.
const HINT_FONT := 6
## the font size inside the file picker.
const DIALOG_FONT := 7
## the height of a tab.
const TAB_HEIGHT := 16.0
## the height of a panel button.
const BUTTON_HEIGHT := 14.0
## the height of a value field.
const FIELD_HEIGHT := 16.0
## the height of a row.
const ROW_HEIGHT := 17.0
## the label column width.
const LABEL_WIDTH := 36.0
## the step of a position field.
const FIELD_STEP := 0.05
## the step of a rotation field, in degrees.
const ROT_STEP := 5.0

## the tabs, in the order they sit on the panel.
const TAB_GROUPS := ["model", "rig", "anim", "camera", "weapon", "setup"]

## the weapon slots.
const WEAPON_SLOTS := ["main", "offhand"]

var _theme: Theme
var _camera: Camera3D
var _preview_cam: Camera3D
var _model: Node3D = null
var _model_path := ""
var _skeletons: Array = []
var _skeleton: Skeleton3D = null
var _anim_players: Array = []
var _anim_player: AnimationPlayer = null
var _anim_names: Array = []
var _animation_playing := false
var _overlay_timer := 0.0

var _status: Label
var _model_label: Label
var _hud_title: Label
var _hud_stats: Label
var _model_info: Label
var _rig_info: Label
var _hud_rig_label: Label
var _anim_info: Label
var _file_dialog: FileDialog
var _dialog_action := ""

# camera state
var _fp_pos := Vector3(0.0, 1.6, 0.0)
var _fp_rot := Vector3.ZERO
var _camera_marker: MeshInstance3D
var _camera_view_button: Button
var _world_environment: WorldEnvironment
var _skybox_opt: OptionButton
var _skybox_paths: Array = []

# rig controls
var _bone_opt: OptionButton
var _bone_rot_edits := {}
var _bone_pos_edits := {}
var _overlay: MeshInstance3D
var _bone_marker: MeshInstance3D
var _overlay_enabled := true

# animation controls
var _anim_opt: OptionButton
var _anim_speed_edit: LineEdit
var _anim_time_edit: LineEdit
var _key_easing_opt: OptionButton
var _key_loop_btn: Button
var _part_shape_opt: OptionButton
var _part_size_edits := {}
var _part_offset_edits := {}
var _part_color_edit: LineEdit
var _play_button: Button

# weapon controls
var _weapon_slot_opt: OptionButton
var _weapon_bone_opt: OptionButton
var _weapon_offset_edits := {}
var _weapon_rot_edits := {}
var _weapon_scale_edit: LineEdit
var _weapon_path_label: Label
var _weapons: Array = []

# model controls
var _model_scale_edit: LineEdit

# camera/fly
var _yaw := 0.6
var _pitch := -0.35
var _looking := false

var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := "model"
var _view_layer: CanvasLayer
var _viewport_container: TextureRect
var _subviewport: SubViewport



func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_build_view()
	_build_camera()
	_build_environment()
	_build_helpers()
	_build_model_root()
	_build_overlay()
	_build_ui()
	_build_file_dialog()
	if _file_dialog != null and _theme != null:
		_file_dialog.theme = _build_dialog_theme()
	_weapons = [
		_new_weapon_slot(),
		_new_weapon_slot(),
	]
	_refresh_ui()
	_refresh_skybox_list()
	StudioWidgets.add_workspace_bar(self, "Character")
	if StudioWidgets.wants_splash():
		add_child(ToolSplash.new())
	_set_status("open a model to begin")


## lists the skyboxes made by the skybox creator.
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


## applies a saved skybox to the character preview.
func _apply_character_skybox() -> void:
	if _skybox_opt == null or _skybox_paths.is_empty():
		return
	var index := _skybox_opt.selected
	if index < 0 or index >= _skybox_paths.size():
		_set_status("pick a saved skybox first")
		return
	if _world_environment == null:
		_set_status("no preview environment")
		return
	if index == 0:
		_world_environment.environment = _make_character_environment()
		_set_status("default preview sky")
		return
	var path := str(_skybox_paths[index])
	var loaded := Surface.load_usable_sky(path)
	if loaded == null or _world_environment.environment == null:
		_set_status("skybox %s is broken or missing its picture"
			% path.get_file().get_basename())
		return
	_world_environment.environment.background_mode = Environment.BG_SKY
	_world_environment.environment.sky = loaded
	_set_status("skybox " + path.get_file().get_basename())


## a fresh weapon slot record.
func _new_weapon_slot() -> Dictionary:
	return {
		"path": "",
		"bone": "",
		"offset": Vector3.ZERO,
		"rotation": Vector3.ZERO,
		"scale": 1.0,
		"node": null,
		"attachment": null,
	}


## the 3D view sits beside the panel instead of under it.
func _build_view() -> void:
	_view_layer = CanvasLayer.new()
	_view_layer.name = "ViewLayer"
	_view_layer.layer = 0
	add_child(_view_layer)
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
	_view_layer.add_child(_viewport_container)
	_subviewport = SubViewport.new()
	_subviewport.name = "CharacterViewport"
	_subviewport.own_world_3d = false
	_subviewport.handle_input_locally = false
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view_layer.add_child(_subviewport)
	_viewport_container.texture = _subviewport.get_texture()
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


## the free-flying editor camera.
func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "EditorCamera"
	_camera.current = true
	_camera.fov = 70.0
	_camera.far = 500.0
	_subviewport.add_child(_camera)
	_camera.global_position = Vector3(0.0, 1.8, 5.0)
	_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)

	_preview_cam = Camera3D.new()
	_preview_cam.name = "FirstPersonCamera"
	_preview_cam.fov = 110.0
	_preview_cam.near = 0.05
	_preview_cam.far = 500.0
	_preview_cam.current = false
	_preview_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_subviewport.add_child(_preview_cam)
	var fx := CameraFX.new()
	fx.name = "ViewmodelCameraFX"
	fx.camera = _preview_cam
	fx.set("tweak", get_node_or_null("/root/WsTweak"))
	_preview_cam.add_child(fx)
	_apply_camera_transform()


## the editor's sun and environment, not saved in any character model.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "EditorSun"
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	_subviewport.add_child(sun)

	var environment := _make_character_environment()
	if environment == null:
		return
	var world_environment := WorldEnvironment.new()
	world_environment.name = "EditorEnvironment"
	world_environment.environment = environment
	_world_environment = world_environment
	_subviewport.add_child(world_environment)


## a private copy of the bright day lighting so the skybox dropdown never
## changes the shared project environment. falls back to a procedural sky.
func _make_character_environment() -> Environment:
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


## editor-only helpers: ground disc, camera marker and the model holder.
func _build_helpers() -> void:
	var floor := MeshInstance3D.new()
	floor.name = "EditorFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	floor.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.19, 0.21, 1.0)
	material.roughness = 1.0
	floor.material_override = material
	floor.position = Vector3(0.0, -0.01, 0.0)
	_subviewport.add_child(floor)

	_camera_marker = MeshInstance3D.new()
	_camera_marker.name = "FirstPersonMarker"
	var box := BoxMesh.new()
	box.size = Vector3(0.22, 0.16, 0.22)
	_camera_marker.mesh = box
	var cam_material := StandardMaterial3D.new()
	cam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cam_material.albedo_color = Color(0.2, 1.0, 0.55, 1.0)
	_camera_marker.material_override = cam_material
	_subviewport.add_child(_camera_marker)
	_apply_camera_transform()


## where a loaded model lives. editor helpers never go in here.
func _build_model_root() -> void:
	pass


## builds the editor-only skeleton overlay and selected-bone marker.
func _build_overlay() -> void:
	_overlay = MeshInstance3D.new()
	_overlay.name = "SkeletonOverlay"
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(0.35, 0.9, 1.0, 1.0)
	line_material.vertex_color_use_as_albedo = true
	line_material.no_depth_test = true
	_overlay.material_override = line_material
	_subviewport.add_child(_overlay)

	_bone_marker = MeshInstance3D.new()
	_bone_marker.name = "SelectedBoneMarker"
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.07, 0.07)
	_bone_marker.mesh = box
	var marker_material := StandardMaterial3D.new()
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.albedo_color = Color(1.0, 0.85, 0.2, 1.0)
	_bone_marker.material_override = marker_material
	_bone_marker.visible = false
	_subviewport.add_child(_bone_marker)


func _build_ui() -> void:
	_theme = StudioTheme.build()
	var layer := CanvasLayer.new()
	layer.name = "CharacterUI"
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

	var tab := Label.new()
	tab.text = "CHARACTER"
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

	_hud_title = _label("no model", TITLE_FONT)
	_hud_title.clip_text = true
	column.add_child(_hud_title)
	_hud_rig_label = _label("rig: none", STAT_FONT)
	_hud_rig_label.clip_text = true
	column.add_child(_hud_rig_label)
	_hud_stats = _label("", STAT_FONT)
	_hud_stats.clip_text = true
	column.add_child(_hud_stats)


func _build_hint_strip(root: Control) -> void:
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
	root.add_child(hint_panel)

	var hint := _label(
		"WASD QE fly   RMB look   F focus   Home frame   arrows step fields",
		HINT_FONT)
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
	panel.name = "CharacterPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label("playermodel", TITLE_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	_model_label = _label("none", STAT_FONT)
	_model_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_model_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_model_label)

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

	_build_model_group(_group_rows["model"] as VBoxContainer)
	_build_rig_group(_group_rows["rig"] as VBoxContainer)
	_build_anim_group(_group_rows["anim"] as VBoxContainer)
	_build_camera_group(_group_rows["camera"] as VBoxContainer)
	_build_weapon_group(_group_rows["weapon"] as VBoxContainer)
	_build_setup_group(_group_rows["setup"] as VBoxContainer)

	_status = _label("", STAT_FONT)
	_status.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	column.add_child(_status)


func _build_model_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("glb, gltf, obj or a Godot scene with a skeleton"))
	col.add_child(_button("open model...", _open_model_dialog))
	col.add_child(_button("reload model", _reload_model))
	_model_info = _note_label("no model loaded")
	col.add_child(_model_info)
	_model_scale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	col.add_child(_button("apply scale", _apply_model_scale))
	col.add_child(_note_label(
		"the rig tab shows the bones and lets you pose them"))


func _build_rig_group(col: VBoxContainer) -> void:
	_rig_info = _note_label("no skeleton")
	col.add_child(_rig_info)
	_bone_opt = _make_option(["none"])
	_bone_opt.item_selected.connect(_on_bone_selected)
	col.add_child(_labeled_row("bone", _bone_opt))
	col.add_child(_labeled_row("rot",
		_make_triple(_bone_rot_edits, "rot", 0.0, ROT_STEP)))
	col.add_child(_labeled_row("move",
		_make_triple(_bone_pos_edits, "pos", 0.0, FIELD_STEP)))
	col.add_child(_button("pose bone", _apply_bone_pose))
	col.add_child(_button("reset bone", _reset_bone_pose))
	col.add_child(_button("reset all pose", _reset_all_poses))
	col.add_child(_note_label("primitive part builder"))
	_part_shape_opt = _make_option(["box", "sphere", "capsule", "cylinder", "wedge"])
	col.add_child(_labeled_row("shape", _part_shape_opt))
	col.add_child(_labeled_row("size",
		_make_triple(_part_size_edits, "size", 0.25, FIELD_STEP)))
	col.add_child(_labeled_row("offset",
		_make_triple(_part_offset_edits, "off", 0.0, FIELD_STEP)))
	_part_color_edit = _labeled_field_row(col, "color", "8a9bb0", 0.0)
	col.add_child(_button("add part to bone", _add_primitive_part))
	var overlay_button := _button("rig overlay on")
	overlay_button.toggle_mode = true
	overlay_button.button_pressed = true
	overlay_button.pressed.connect(_on_overlay_toggled.bind(overlay_button))
	col.add_child(overlay_button)
	col.add_child(_note_label(
		"the cyan lines are the skeleton; the yellow cube is the selected bone"))


func _build_anim_group(col: VBoxContainer) -> void:
	_anim_info = _note_label("no animations")
	col.add_child(_anim_info)
	_anim_opt = _make_option(["none"])
	_anim_opt.item_selected.connect(_on_animation_selected)
	col.add_child(_labeled_row("clip", _anim_opt))
	_anim_speed_edit = _labeled_field_row(col, "speed", "1.00", 0.1)
	_anim_time_edit = _labeled_field_row(col, "time", "0.00", 0.05)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	col.add_child(buttons)
	_play_button = _button("play")
	_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_button.pressed.connect(_on_play_pressed)
	buttons.add_child(_play_button)
	var pause_button := _button("pause")
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_button.pressed.connect(_on_pause_pressed)
	buttons.add_child(pause_button)
	var stop_button := _button("stop")
	stop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stop_button.pressed.connect(_on_stop_pressed)
	buttons.add_child(stop_button)
	col.add_child(_button("scrub to time", _apply_anim_time))
	col.add_child(_note_label("keyframe timeline"))
	_key_easing_opt = _make_option(["linear", "cubic"])
	col.add_child(_labeled_row("easing", _key_easing_opt))
	_key_loop_btn = _button("loop: off")
	_key_loop_btn.toggle_mode = true
	_key_loop_btn.pressed.connect(_on_key_loop_toggled)
	col.add_child(_key_loop_btn)
	col.add_child(_button("insert rotation key", _insert_rotation_key))
	col.add_child(_button("insert position key", _insert_position_key))
	col.add_child(_button("play custom clip", _play_custom_clip))
	col.add_child(_button("save custom clip", _save_custom_clip))
	col.add_child(_button("import animation...", _open_animation_dialog))
	col.add_child(_note_label(
		"animation files are glb/gltf with a clip; their clips are added to the model"))


func _build_camera_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("the first-person eye on the model"))
	col.add_child(_labeled_row("pos",
		_make_triple(_camera_edits, "pos", 0.0, FIELD_STEP)))
	col.add_child(_labeled_row("rot",
		_make_triple(_camera_edits, "rot", 0.0, ROT_STEP)))
	col.add_child(_button("apply camera", _apply_camera_from_fields))
	col.add_child(_button("snap to head bone", _snap_camera_to_head))
	_camera_view_button = _button("view through camera")
	_camera_view_button.toggle_mode = true
	_camera_view_button.pressed.connect(_on_camera_view_toggled)
	col.add_child(_camera_view_button)
	col.add_child(_note_label(
		"place the eye inside the model; preview looks from where the player will"))


func _build_weapon_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("attach weapons to a bone and pose them with the rig"))
	_weapon_slot_opt = _make_option(WEAPON_SLOTS)
	_weapon_slot_opt.item_selected.connect(_on_weapon_slot_selected)
	col.add_child(_labeled_row("slot", _weapon_slot_opt))
	col.add_child(_button("import weapon...", _open_weapon_dialog))
	_weapon_path_label = _note_label("no weapon")
	col.add_child(_weapon_path_label)
	_weapon_bone_opt = _make_option(["root"])
	_weapon_bone_opt.item_selected.connect(_on_weapon_bone_selected)
	col.add_child(_labeled_row("bone", _weapon_bone_opt))
	col.add_child(_labeled_row("offset",
		_make_triple(_weapon_offset_edits, "offset", 0.0, FIELD_STEP)))
	col.add_child(_labeled_row("rot",
		_make_triple(_weapon_rot_edits, "rot", 0.0, ROT_STEP)))
	_weapon_scale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	col.add_child(_button("apply weapon", _apply_weapon))
	col.add_child(_button("clear this weapon", _clear_weapon))


func _build_setup_group(col: VBoxContainer) -> void:
	col.add_child(_note_label(
		"save the model path, pose, camera and weapons as a small setup file"))
	col.add_child(_button("save setup...", _open_save_setup_dialog))
	col.add_child(_button("load setup...", _open_load_setup_dialog))
	col.add_child(_note_label("preview skybox"))
	var sky_row := HBoxContainer.new()
	sky_row.add_theme_constant_override("separation", 2)
	col.add_child(sky_row)
	_skybox_opt = OptionButton.new()
	_skybox_opt.focus_mode = Control.FOCUS_NONE
	_skybox_opt.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	_skybox_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skybox_opt.add_theme_font_size_override("font_size", PANEL_FONT)
	sky_row.add_child(_skybox_opt)
	var apply_sky := _button("apply")
	apply_sky.pressed.connect(_apply_character_skybox)
	sky_row.add_child(apply_sky)
	var refresh_sky := _button("refresh")
	refresh_sky.pressed.connect(_refresh_skybox_list)
	sky_row.add_child(refresh_sky)
	col.add_child(_note_label(
		"this file is the hand-off from the tool to the game"))


## the camera edit fields, stored here so the builder can create them first.
var _camera_edits := {}


## switches the panel tab.
func _on_group_tab(group_name: String) -> void:
	_active_group = group_name
	for name in _group_rows.keys():
		(_group_rows[name] as Control).visible = str(name) == group_name
	var tab: Button = _group_tabs.get(group_name)
	if tab != null:
		tab.button_pressed = true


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
	field.tooltip_text = "type a value, or use the arrows" if step > 0.0 \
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
	var value := _parse_edit(edit, 0.0) + step * direction
	edit.text = "%.3f" % value
	field.accept_event()


func _make_triple(store: Dictionary, prefix: String, value: float,
		step: float = FIELD_STEP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for axis in ["x", "y", "z"]:
		var edit := _add_field(row, "%.3f" % value, step)
		store["%s_%s" % [prefix, axis]] = edit
	return row


func _labeled_field_row(col: VBoxContainer, label: String, text: String,
		step: float) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(label))
	var edit := _add_field(row, text, step)
	col.add_child(row)
	return edit


func _parse_edit(edit: LineEdit, fallback: float) -> float:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if not text.is_valid_float():
		return fallback
	return float(text)


func _triple_from(store: Dictionary, prefix: String) -> Vector3:
	return Vector3(
		_parse_edit(store.get(prefix + "_x") as LineEdit, 0.0),
		_parse_edit(store.get(prefix + "_y") as LineEdit, 0.0),
		_parse_edit(store.get(prefix + "_z") as LineEdit, 0.0))


func _set_triple(store: Dictionary, prefix: String, value: Vector3) -> void:
	var axes := ["x", "y", "z"]
	for i in 3:
		var edit: LineEdit = store.get(prefix + "_" + str(axes[i])) as LineEdit
		if edit != null:
			edit.text = "%.3f" % value[i]


## the file picker.
func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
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
			dialog_theme.set_font_size("font_size", type_name, DIALOG_FONT)
		if font != null and dialog_theme.has_font("font", type_name):
			dialog_theme.set_font("font", type_name, font)
	if font != null:
		dialog_theme.set_font("title_font", "Window", font)
	dialog_theme.set_font_size("title_font_size", "Window", TITLE_FONT)
	dialog_theme.default_font = font
	dialog_theme.default_font_size = DIALOG_FONT
	return dialog_theme


func _open_model_dialog() -> void:
	_open_dialog("model", "open model",
		PackedStringArray(["*.glb, *.gltf, *.obj, *.tscn, *.scn ; models"]))


func _open_animation_dialog() -> void:
	_open_dialog("animation", "import animation",
		PackedStringArray(["*.glb, *.gltf ; animation clips"]))


func _open_weapon_dialog() -> void:
	_open_dialog("weapon", "import weapon",
		PackedStringArray(["*.glb, *.gltf, *.obj, *.tscn, *.scn ; weapons"]))


func _open_save_setup_dialog() -> void:
	_open_dialog("save_setup", "save character setup",
		PackedStringArray(["*.json ; character setups"]),
		FileDialog.FILE_MODE_SAVE_FILE)
	if _file_dialog != null:
		_file_dialog.current_file = "character_setup.json"


func _open_load_setup_dialog() -> void:
	_open_dialog("load_setup", "load character setup",
		PackedStringArray(["*.json ; character setups"]))


func _open_dialog(action: String, title: String, filters: PackedStringArray,
		mode: int = FileDialog.FILE_MODE_OPEN_FILE) -> void:
	if _file_dialog == null:
		return
	_dialog_action = action
	_file_dialog.title = title
	_file_dialog.filters = filters
	_file_dialog.file_mode = mode
	_file_dialog.popup_centered_ratio(0.8)


func _on_file_selected(path: String) -> void:
	match _dialog_action:
		"model":
			_load_model(path)
		"animation":
			_import_animation_file(path)
		"weapon":
			_import_weapon_file(path)
		"save_setup":
			_save_setup_file(path)
		"load_setup":
			_load_setup_file(path)


## loads a model and inspects its skeleton and animations.
func _load_model(path: String) -> bool:
	var model := ModelLoader.build(path)
	if model == null:
		_set_status("could not open " + path.get_file())
		return false
	if _model != null and is_instance_valid(_model):
		if _model.get_parent() != null:
			_model.get_parent().remove_child(_model)
		_model.queue_free()
	_model = model
	_model.name = "Playermodel"
	_subviewport.add_child(_model)
	_model_path = path
	_skeletons.clear()
	_anim_players.clear()
	_collect_skeletons(_model, _skeletons)
	_collect_anim_players(_model, _anim_players)
	_skeleton = null
	if _skeletons.size() > 0:
		_skeleton = _skeletons[0] as Skeleton3D
	_anim_player = null
	if _anim_players.size() > 0:
		_anim_player = _anim_players[0] as AnimationPlayer
	_refresh_bone_options()
	_refresh_weapon_bone_options()
	_refresh_animations()
	_restore_weapon_nodes()
	if _model_scale_edit != null:
		_model_scale_edit.text = "%.2f" % _model.scale.x
	_focus_model()
	_refresh_ui()
	_refresh_overlay()
	_set_status("loaded " + path.get_file())
	return true


func _reload_model() -> void:
	if _model_path.is_empty():
		_set_status("no model loaded")
		return
	_load_model(_model_path)


func _collect_skeletons(node: Node, out: Array) -> void:
	if node is Skeleton3D:
		out.append(node)
	for child in node.get_children(true):
		_collect_skeletons(child, out)


func _collect_anim_players(node: Node, out: Array) -> void:
	if node is AnimationPlayer:
		out.append(node)
	for child in node.get_children(true):
		_collect_anim_players(child, out)


func _refresh_bone_options() -> void:
	_bone_opt.clear()
	if _skeleton == null:
		_bone_opt.add_item("none")
		_update_bone_marker()
		return
	for i in _skeleton.get_bone_count():
		_bone_opt.add_item(_skeleton.get_bone_name(i))
	if _bone_opt.item_count > 0:
		_bone_opt.selected = 0
	_on_bone_selected(0)


func _refresh_weapon_bone_options() -> void:
	if _weapon_bone_opt == null:
		return
	var previous := _weapon_bone_opt.get_item_text(_weapon_bone_opt.selected) \
		if _weapon_bone_opt.item_count > 0 else "root"
	_weapon_bone_opt.clear()
	_weapon_bone_opt.add_item("root")
	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			_weapon_bone_opt.add_item(_skeleton.get_bone_name(i))
	for i in _weapon_bone_opt.item_count:
		if _weapon_bone_opt.get_item_text(i) == previous:
			_weapon_bone_opt.selected = i
			break


func _refresh_animations() -> void:
	_anim_opt.clear()
	_anim_names.clear()
	if _anim_player == null:
		_anim_opt.add_item("none")
		return
	for raw_name in _anim_player.get_animation_list():
		var anim_name := str(raw_name)
		if anim_name.is_empty() or anim_name == "RESET":
			continue
		_anim_names.append(anim_name)
	if _anim_names.is_empty():
		_anim_opt.add_item("none")
		return
	for anim_name in _anim_names:
		_anim_opt.add_item(str(anim_name))
	_anim_opt.selected = 0
	_on_animation_selected(0)


func _current_animation_name() -> String:
	if _anim_names.is_empty() or _anim_opt == null or _anim_opt.selected < 0:
		return ""
	return str(_anim_names[_anim_opt.selected])


func _on_animation_selected(index: int) -> void:
	if index < 0 or index >= _anim_names.size():
		return
	_animation_playing = false
	if _anim_player != null:
		_anim_player.stop()
	if _anim_time_edit != null:
		_anim_time_edit.text = "0.000"
	_refresh_ui()


func _on_play_pressed() -> void:
	if _anim_player == null:
		_set_status("no animation player")
		return
	var anim_name := _current_animation_name()
	if anim_name.is_empty():
		_set_status("no animation clip")
		return
	_anim_player.speed_scale = maxf(
		_parse_edit(_anim_speed_edit, 1.0), 0.01)
	_anim_player.play(anim_name)
	_animation_playing = true
	_play_button.text = "playing"
	_refresh_overlay()
	_set_status("playing " + anim_name)


func _on_pause_pressed() -> void:
	if _anim_player == null:
		return
	_anim_player.speed_scale = 0.0
	_animation_playing = false
	_play_button.text = "play"
	_set_status("paused")


func _on_stop_pressed() -> void:
	if _anim_player == null:
		return
	_anim_player.stop()
	_animation_playing = false
	_play_button.text = "play"
	_refresh_overlay()
	_set_status("stopped")


func _apply_anim_time() -> void:
	if _anim_player == null:
		_set_status("no animation player")
		return
	var anim_name := _current_animation_name()
	if anim_name.is_empty():
		return
	var animation := _anim_player.get_animation(anim_name)
	if animation == null:
		return
	var seconds := clampf(_parse_edit(_anim_time_edit, 0.0), 0.0,
		maxf(animation.length, 0.0))
	if _anim_player.current_animation != anim_name:
		_anim_player.play(anim_name)
		_anim_player.speed_scale = 0.0
	_anim_player.seek(seconds, true)
	_anim_player.pause()
	_animation_playing = false
	_play_button.text = "play"
	_refresh_overlay()
	_set_status("time %.2f" % seconds)


## copies clips from another model's animation player into the main player.
func _import_animation_file(path: String) -> void:
	if _model == null:
		_set_status("open a model first")
		return
	var temp := ModelLoader.build(path)
	if temp == null:
		_set_status("could not open " + path.get_file())
		return
	var players: Array = []
	_collect_anim_players(temp, players)
	if players.is_empty():
		temp.queue_free()
		_set_status("that file has no animations")
		return
	if _anim_player == null:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"
		_model.add_child(_anim_player)
		if not _anim_players.has(_anim_player):
			_anim_players.append(_anim_player)
	var library := _default_animation_library()
	if library == null:
		temp.queue_free()
		_set_status("no animation player")
		return
	var added := 0
	for raw_player in players:
		var source := raw_player as AnimationPlayer
		if source == null:
			continue
		for raw_name in source.get_animation_list():
			var clip_name := str(raw_name)
			if clip_name.is_empty() or clip_name == "RESET":
				continue
			var animation := source.get_animation(clip_name)
			if animation == null:
				continue
			var target_name := clip_name
			var suffix := 1
			while library.has_animation(target_name):
				suffix += 1
				target_name = "%s_%d" % [clip_name, suffix]
			library.add_animation(target_name, animation.duplicate())
			added += 1
	temp.queue_free()
	_refresh_animations()
	_refresh_ui()
	_set_status("imported %d clips from %s" % [added, path.get_file()])


func _on_bone_selected(index: int) -> void:
	if _skeleton == null or index < 0 or index >= _skeleton.get_bone_count():
		_bone_marker.visible = false
		return
	_fill_bone_fields(index)
	_update_bone_marker()


func _add_primitive_part() -> void:
	if _skeleton == null or _bone_opt == null or _bone_opt.selected < 0:
		_set_status("select a skeleton bone first")
		return
	if _bone_opt.selected >= _skeleton.get_bone_count():
		_set_status("select a skeleton bone first")
		return
	var bone_name := _skeleton.get_bone_name(_bone_opt.selected)
	var size := _triple_from(_part_size_edits, "size")
	size = Vector3(maxf(absf(size.x), 0.01), maxf(absf(size.y), 0.01),
		maxf(absf(size.z), 0.01))
	var offset := _triple_from(_part_offset_edits, "off")
	var mesh: PrimitiveMesh
	match _part_shape_opt.selected:
		1:
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			mesh = sphere
		2:
			var capsule := CapsuleMesh.new()
			capsule.radius = 0.5
			capsule.height = 1.0
			mesh = capsule
		3:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			mesh = cylinder
		4:
			var wedge := PrismMesh.new()
			wedge.size = Vector3.ONE
			mesh = wedge
		_:
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			mesh = box
	var attachment := BoneAttachment3D.new()
	attachment.name = "Part_%s_%d" % [bone_name, _skeleton.get_child_count()]
	attachment.bone_name = bone_name
	_skeleton.add_child(attachment)
	attachment.position = offset
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.scale = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_string(
		_part_color_edit.text.strip_edges(), Color(0.54, 0.61, 0.69))
	instance.material_override = material
	attachment.add_child(instance)
	_set_status("added primitive part to " + bone_name)


## returns the player's default animation library, creating it when missing.
func _default_animation_library() -> AnimationLibrary:
	if _anim_player == null:
		return null
	var library: AnimationLibrary = null
	if _anim_player.has_animation_library(""):
		library = _anim_player.get_animation_library("")
	if library == null:
		library = AnimationLibrary.new()
		_anim_player.add_animation_library("", library)
	return library


func _ensure_custom_animation() -> Animation:
	if _anim_player == null:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "CustomAnimationPlayer"
		if _model != null:
			_model.add_child(_anim_player)
		if not _anim_players.has(_anim_player):
			_anim_players.append(_anim_player)
	var library := _default_animation_library()
	if library == null:
		return null
	if library.has_animation("custom"):
		return library.get_animation("custom")
	var anim := Animation.new()
	anim.length = maxf(_parse_edit(_anim_time_edit, 0.0) + 0.5, 1.0)
	anim.step = 0.05
	library.add_animation("custom", anim)
	return anim


func _selected_animation_bone() -> int:
	if _skeleton == null or _bone_opt == null or _bone_opt.selected < 0:
		return -1
	if _bone_opt.selected >= _skeleton.get_bone_count():
		return -1
	return _bone_opt.selected


## the animation track path to one bone, relative to the player's root node.
func _bone_track_path(bone: int) -> NodePath:
	if _skeleton == null or _anim_player == null:
		return NodePath("")
	var root_node: Node = _anim_player.get_node_or_null(_anim_player.root_node)
	if root_node == null:
		root_node = _anim_player.get_parent()
	if root_node == null:
		return NodePath("")
	var skeleton_path := str(root_node.get_path_to(_skeleton))
	return NodePath("%s:%s" % [skeleton_path, _skeleton.get_bone_name(bone)])


func _insert_rotation_key() -> void:
	var bone := _selected_animation_bone()
	if bone < 0:
		_set_status("select a skeleton bone first")
		return
	var anim := _ensure_custom_animation()
	var path := _bone_track_path(bone)
	var track := -1
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D \
				and anim.track_get_path(i) == path:
			track = i
			break
	if track < 0:
		track = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, path)
	anim.rotation_track_insert_key(track, maxf(_parse_edit(_anim_time_edit, 0.0), 0.0),
		_skeleton.get_bone_pose_rotation(bone))
	anim.loop_mode = Animation.LOOP_LINEAR if _key_loop_btn.button_pressed \
		else Animation.LOOP_NONE
	_set_status("rotation key inserted")


func _insert_position_key() -> void:
	var bone := _selected_animation_bone()
	if bone < 0:
		_set_status("select a skeleton bone first")
		return
	var anim := _ensure_custom_animation()
	var path := _bone_track_path(bone)
	var track := -1
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_POSITION_3D \
				and anim.track_get_path(i) == path:
			track = i
			break
	if track < 0:
		track = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(track, path)
	anim.position_track_insert_key(track, maxf(_parse_edit(_anim_time_edit, 0.0), 0.0),
		_skeleton.get_bone_pose_position(bone))
	anim.loop_mode = Animation.LOOP_LINEAR if _key_loop_btn.button_pressed \
		else Animation.LOOP_NONE
	_set_status("position key inserted")


func _on_key_loop_toggled() -> void:
	_key_loop_btn.text = "loop: on" if _key_loop_btn.button_pressed else "loop: off"


func _play_custom_clip() -> void:
	if _anim_player == null or not _anim_player.has_animation("custom"):
		_set_status("insert a keyframe first")
		return
	_anim_player.play("custom")


func _save_custom_clip() -> void:
	if _anim_player == null or not _anim_player.has_animation("custom"):
		_set_status("insert a keyframe first")
		return
	var anim := _anim_player.get_animation("custom")
	var dir_abs := ProjectSettings.globalize_path("res://data/animations")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var path := "res://data/animations/custom_clip.tres"
	if ResourceSaver.save(anim, path) != OK:
		_set_status("could not save the animation clip")
		return
	_set_status("saved custom clip to data/animations")


func _fill_bone_fields(index: int) -> void:
	if _skeleton == null or index < 0 or index >= _skeleton.get_bone_count():
		return
	var rotation := _skeleton.get_bone_pose_rotation(index).get_euler()
	_set_triple(_bone_rot_edits, "rot",
		Vector3(rad_to_deg(rotation.x), rad_to_deg(rotation.y),
			rad_to_deg(rotation.z)))
	_set_triple(_bone_pos_edits, "pos", _skeleton.get_bone_pose_position(index))


func _apply_bone_pose() -> void:
	if _skeleton == null or _bone_opt == null or _bone_opt.selected < 0 \
			or _bone_opt.selected >= _skeleton.get_bone_count():
		_set_status("no bone selected")
		return
	var index := _bone_opt.selected
	var degrees := _triple_from(_bone_rot_edits, "rot")
	var euler := Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y),
		deg_to_rad(degrees.z))
	_skeleton.set_bone_pose_rotation(index,
		Quaternion.from_euler(euler))
	_skeleton.set_bone_pose_position(index, _triple_from(_bone_pos_edits, "pos"))
	_refresh_overlay()
	_update_bone_marker()
	_set_status("posed " + _skeleton.get_bone_name(index))


func _reset_bone_pose() -> void:
	if _skeleton == null or _bone_opt == null or _bone_opt.selected < 0 \
			or _bone_opt.selected >= _skeleton.get_bone_count():
		return
	var index := _bone_opt.selected
	_skeleton.reset_bone_pose(index)
	_fill_bone_fields(index)
	_refresh_overlay()
	_update_bone_marker()
	_set_status("reset " + _skeleton.get_bone_name(index))


func _reset_all_poses() -> void:
	if _skeleton == null:
		_set_status("no skeleton")
		return
	_skeleton.reset_bone_poses()
	if _bone_opt != null and _bone_opt.selected >= 0:
		_fill_bone_fields(_bone_opt.selected)
	_refresh_overlay()
	_update_bone_marker()
	_set_status("reset the pose")


func _on_overlay_toggled(button: Button) -> void:
	_overlay_enabled = button.button_pressed
	button.text = "rig overlay on" if _overlay_enabled else "rig overlay off"
	_overlay.visible = _overlay_enabled
	_update_bone_marker()


## the world position of a bone, or the origin when there is no skeleton.
func _bone_world_position(index: int) -> Vector3:
	if _skeleton == null or index < 0 or index >= _skeleton.get_bone_count():
		return Vector3.ZERO
	var pose := _skeleton.get_bone_global_pose(index)
	return _skeleton.global_transform * pose.origin


func _update_bone_marker() -> void:
	if _bone_marker == null:
		return
	if not _overlay_enabled or _skeleton == null or _bone_opt == null \
			or _bone_opt.selected < 0:
		_bone_marker.visible = false
		return
	_bone_marker.visible = true
	_bone_marker.global_position = _bone_world_position(_bone_opt.selected)


## redraws the cyan skeleton lines.
func _refresh_overlay() -> void:
	if _overlay == null:
		return
	if _skeleton == null or not _overlay_enabled:
		_overlay.mesh = null
		_update_bone_marker()
		return
	var has_segment := false
	for i in _skeleton.get_bone_count():
		if _skeleton.get_bone_parent(i) >= 0:
			has_segment = true
			break
	if not has_segment:
		_overlay.mesh = null
		_update_bone_marker()
		return
	var mesh := ImmediateMesh.new()
	_overlay.mesh = mesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in _skeleton.get_bone_count():
		var parent := _skeleton.get_bone_parent(i)
		if parent < 0:
			continue
		mesh.surface_add_vertex(_bone_world_position(parent))
		mesh.surface_add_vertex(_bone_world_position(i))
	mesh.surface_end()
	_update_bone_marker()


func _on_weapon_slot_selected(index: int) -> void:
	_fill_weapon_fields(index)


func _on_weapon_bone_selected(_index: int) -> void:
	pass


func _fill_weapon_fields(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _weapons.size():
		return
	var slot: Dictionary = _weapons[slot_index]
	_weapon_path_label.text = str(slot["path"]).get_file() \
		if not str(slot["path"]).is_empty() else "no weapon"
	_set_triple(_weapon_offset_edits, "offset", slot["offset"] as Vector3)
	_set_triple(_weapon_rot_edits, "rot", slot["rotation"] as Vector3)
	_weapon_scale_edit.text = "%.2f" % float(slot["scale"])
	var wanted := str(slot["bone"])
	if _weapon_bone_opt != null:
		for i in _weapon_bone_opt.item_count:
			if _weapon_bone_opt.get_item_text(i) == wanted:
				_weapon_bone_opt.selected = i
				break


func _import_weapon_file(path: String) -> void:
	var slot_index := 0
	if _weapon_slot_opt != null:
		slot_index = _weapon_slot_opt.selected
	if slot_index < 0 or slot_index >= _weapons.size():
		slot_index = 0
	var slot: Dictionary = _weapons[slot_index]
	slot["path"] = path
	_weapons[slot_index] = slot
	_fill_weapon_fields(slot_index)
	_rebuild_weapon_slot(slot_index)
	_set_status("weapon %s on %s" % [path.get_file(), WEAPON_SLOTS[slot_index]])


func _apply_weapon() -> void:
	if _weapons.is_empty():
		return
	var slot_index := 0
	if _weapon_slot_opt != null:
		slot_index = _weapon_slot_opt.selected
	if slot_index < 0 or slot_index >= _weapons.size():
		return
	var slot: Dictionary = _weapons[slot_index]
	slot["offset"] = _triple_from(_weapon_offset_edits, "offset")
	slot["rotation"] = _triple_from(_weapon_rot_edits, "rot")
	slot["scale"] = clampf(_parse_edit(_weapon_scale_edit, 1.0), 0.01, 100.0)
	if _weapon_bone_opt != null and _weapon_bone_opt.item_count > 0 \
			and _weapon_bone_opt.selected >= 0:
		slot["bone"] = _weapon_bone_opt.get_item_text(_weapon_bone_opt.selected)
	_weapons[slot_index] = slot
	_rebuild_weapon_slot(slot_index)
	_set_status("applied weapon " + WEAPON_SLOTS[slot_index])


func _clear_weapon() -> void:
	if _weapons.is_empty():
		return
	var slot_index := 0
	if _weapon_slot_opt != null:
		slot_index = _weapon_slot_opt.selected
	if slot_index < 0 or slot_index >= _weapons.size():
		return
	var slot: Dictionary = _weapons[slot_index]
	_free_weapon_node(slot)
	slot["path"] = ""
	slot["node"] = null
	slot["attachment"] = null
	_weapons[slot_index] = slot
	_fill_weapon_fields(slot_index)
	_set_status("cleared " + WEAPON_SLOTS[slot_index])


func _free_weapon_node(slot: Dictionary) -> void:
	var node := slot.get("node") as Node
	if node != null and is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	var attachment := slot.get("attachment") as Node
	if attachment != null and is_instance_valid(attachment):
		if attachment.get_parent() != null:
			attachment.get_parent().remove_child(attachment)
		attachment.queue_free()


## rebuilds one weapon attachment from its stored slot.
func _rebuild_weapon_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _weapons.size():
		return
	var slot: Dictionary = _weapons[slot_index]
	_free_weapon_node(slot)
	slot["node"] = null
	slot["attachment"] = null
	var path := str(slot.get("path", ""))
	if path.is_empty() or _model == null:
		_weapons[slot_index] = slot
		return
	var weapon := ModelLoader.build(path)
	if weapon == null:
		_set_status("could not open weapon " + path.get_file())
		_weapons[slot_index] = slot
		return
	weapon.name = "Weapon_" + str(WEAPON_SLOTS[slot_index])
	var offset := slot.get("offset") as Vector3
	var rotation := slot.get("rotation") as Vector3
	var scale_value := float(slot.get("scale", 1.0))
	var local := Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(rotation.x), deg_to_rad(rotation.y),
			deg_to_rad(rotation.z))).scaled(Vector3.ONE * scale_value),
		offset)
	var bone_name := str(slot.get("bone", ""))
	var parent_node: Node = _model
	var attachment := BoneAttachment3D.new()
	attachment.name = "WeaponAttachment_" + str(WEAPON_SLOTS[slot_index])
	if _skeleton != null and not bone_name.is_empty() and bone_name != "root" \
			and _skeleton.find_bone(bone_name) >= 0:
		attachment.bone_name = bone_name
		_skeleton.add_child(attachment)
		parent_node = attachment
		slot["attachment"] = attachment
		weapon.transform = local
	else:
		attachment.bone_name = ""
		attachment.queue_free()
		weapon.transform = local
	if parent_node == _model:
		_model.add_child(weapon)
	else:
		parent_node.add_child(weapon)
	slot["node"] = weapon
	_weapons[slot_index] = slot


func _restore_weapon_nodes() -> void:
	for i in _weapons.size():
		_rebuild_weapon_slot(i)
	if _weapon_slot_opt != null:
		_fill_weapon_fields(_weapon_slot_opt.selected)


func _apply_model_scale() -> void:
	if _model == null:
		_set_status("no model loaded")
		return
	var scale_value := clampf(_parse_edit(_model_scale_edit, 1.0), 0.001, 1000.0)
	_model.scale = Vector3.ONE * scale_value
	_refresh_overlay()
	_set_status("model scale %.2f" % scale_value)


## moves and rotates the preview camera and its marker.
func _apply_camera_transform() -> void:
	var rotation := Vector3(deg_to_rad(_fp_rot.x), deg_to_rad(_fp_rot.y),
		deg_to_rad(_fp_rot.z))
	if _preview_cam != null:
		_preview_cam.global_position = _fp_pos
		_preview_cam.global_rotation = rotation
	if _camera_marker != null:
		_camera_marker.global_position = _fp_pos
		_camera_marker.global_rotation = rotation


func _apply_camera_from_fields() -> void:
	_fp_pos = _triple_from(_camera_edits, "pos")
	_fp_rot = _triple_from(_camera_edits, "rot")
	_apply_camera_transform()
	_set_status("camera placed at %s" % str(_fp_pos))


func _snap_camera_to_head() -> void:
	if _skeleton == null:
		_set_status("no skeleton")
		return
	var wanted := -1
	for i in _skeleton.get_bone_count():
		var lower := _skeleton.get_bone_name(i).to_lower()
		if lower == "head" or lower.ends_with("head") or lower.contains("head"):
			wanted = i
			break
	if wanted < 0:
		for i in _skeleton.get_bone_count():
			var lower := _skeleton.get_bone_name(i).to_lower()
			if lower.contains("neck") or lower.contains("skull"):
				wanted = i
				break
	if wanted < 0:
		_set_status("no head bone found")
		return
	_fp_pos = _bone_world_position(wanted) + Vector3(0.0, 0.08, 0.0)
	_fp_rot = Vector3.ZERO
	_set_triple(_camera_edits, "pos", _fp_pos)
	_set_triple(_camera_edits, "rot", _fp_rot)
	_apply_camera_transform()
	_set_status("camera snapped to " + _skeleton.get_bone_name(wanted))


func _on_camera_view_toggled() -> void:
	var use_preview := _camera_view_button.button_pressed
	_preview_cam.current = use_preview
	_camera.current = not use_preview
	_camera_view_button.text = "editor camera view" if use_preview \
		else "view through camera"
	_set_status("view through first-person camera" if use_preview
		else "back to the editor camera")


## writes the whole character setup to JSON.
func _save_setup_file(path: String) -> void:
	var clean := path.strip_edges()
	if clean.is_empty():
		return
	if not clean.begins_with("res://") and not clean.begins_with("user://"):
		clean = ProjectSettings.localize_path(clean)
	if clean.get_extension().to_lower() != "json":
		clean += ".json"
	var pose_data := {}
	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			var bone_name := _skeleton.get_bone_name(i)
			var rotation := _skeleton.get_bone_pose_rotation(i).get_euler()
			pose_data[bone_name] = {
				"rotation_degrees": [rad_to_deg(rotation.x), rad_to_deg(rotation.y),
					rad_to_deg(rotation.z)],
				"position": [_skeleton.get_bone_pose_position(i).x,
					_skeleton.get_bone_pose_position(i).y,
					_skeleton.get_bone_pose_position(i).z],
			}
	var weapon_data: Array = []
	for slot in _weapons:
		var offset: Vector3 = slot.get("offset", Vector3.ZERO)
		var rotation: Vector3 = slot.get("rotation", Vector3.ZERO)
		weapon_data.append({
			"path": str(slot.get("path", "")),
			"bone": str(slot.get("bone", "")),
			"offset": [offset.x, offset.y, offset.z],
			"rotation_degrees": [rotation.x, rotation.y, rotation.z],
			"scale": float(slot.get("scale", 1.0)),
		})
	var data := {
		"model_path": _model_path,
		"model_scale": _model.scale.x if _model != null else 1.0,
		"camera": {
			"position": [_fp_pos.x, _fp_pos.y, _fp_pos.z],
			"rotation_degrees": [_fp_rot.x, _fp_rot.y, _fp_rot.z],
		},
		"animation": _current_animation_name(),
		"pose": pose_data,
		"weapons": weapon_data,
	}
	var file := FileAccess.open(clean, FileAccess.WRITE)
	if file == null:
		_set_status("could not save " + clean.get_file())
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	_set_status("saved setup " + clean.get_file())


## reads a character setup back into the editor.
func _load_setup_file(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_set_status("could not read " + path.get_file())
		return
	var data: Dictionary = parsed
	var model_path := str(data.get("model_path", ""))
	if not model_path.is_empty():
		if not _load_model(model_path):
			return
	if data.has("model_scale") and _model != null:
		var scale_value := maxf(float(data["model_scale"]), 0.001)
		_model.scale = Vector3.ONE * scale_value
		if _model_scale_edit != null:
			_model_scale_edit.text = "%.2f" % scale_value
	var camera_data: Variant = data.get("camera", {})
	if camera_data is Dictionary:
		_fp_pos = _vec3_from_array((camera_data as Dictionary).get("position", []),
			_fp_pos)
		_fp_rot = _vec3_from_array(
			(camera_data as Dictionary).get("rotation_degrees", []), _fp_rot)
		_set_triple(_camera_edits, "pos", _fp_pos)
		_set_triple(_camera_edits, "rot", _fp_rot)
		_apply_camera_transform()
	var pose_data: Variant = data.get("pose", {})
	if pose_data is Dictionary and _skeleton != null:
		for raw_name in (pose_data as Dictionary).keys():
			var bone_index := _skeleton.find_bone(str(raw_name))
			if bone_index < 0:
				continue
			var bone_data: Variant = _point_lookup(pose_data, raw_name)
			if not (bone_data is Dictionary):
				continue
			var degrees := _vec3_from_array(
				(bone_data as Dictionary).get("rotation_degrees", []),
				Vector3.ZERO)
			_skeleton.set_bone_pose_rotation(bone_index, Quaternion.from_euler(
				Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y),
					deg_to_rad(degrees.z))))
			var position := _vec3_from_array(
				(bone_data as Dictionary).get("position", []), Vector3.ZERO)
			_skeleton.set_bone_pose_position(bone_index, position)
	var weapons: Variant = data.get("weapons", [])
	if weapons is Array and _weapons.size() >= 2:
		var index := 0
		for raw_slot in (weapons as Array):
			if index >= _weapons.size():
				break
			if raw_slot is Dictionary:
				var slot: Dictionary = _weapons[index]
				var slot_data: Dictionary = raw_slot
				slot["path"] = str(slot_data.get("path", ""))
				slot["bone"] = str(slot_data.get("bone", ""))
				slot["offset"] = _vec3_from_array(
					slot_data.get("offset", []), Vector3.ZERO)
				slot["rotation"] = _vec3_from_array(
					slot_data.get("rotation_degrees", []), Vector3.ZERO)
				slot["scale"] = float(slot_data.get("scale", 1.0))
				_weapons[index] = slot
			index += 1
		_restore_weapon_nodes()
	var anim_name := str(data.get("animation", ""))
	if not anim_name.is_empty() and _anim_player != null and _anim_opt != null:
		for i in _anim_opt.item_count:
			if _anim_opt.get_item_text(i) == anim_name:
				_anim_opt.select(i)
				_on_animation_selected(i)
				break
	_refresh_overlay()
	_refresh_ui()
	_set_status("loaded setup " + path.get_file())


## reads a three-number array out of a setup file.
func _vec3_from_array(value: Variant, fallback: Vector3) -> Vector3:
	if not (value is Array):
		return fallback
	var values: Array = value
	if values.size() < 3:
		return fallback
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


## reads a dictionary key that came back from JSON as a string.
func _point_lookup(data: Variant, key: Variant) -> Variant:
	if data is Dictionary:
		return (data as Dictionary).get(str(key), null)
	return null


func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.tooltip_text = message


func _refresh_ui() -> void:
	_update_camera_fields()
	if _model_path.is_empty():
		if _model_label != null:
			_model_label.text = "none"
		if _hud_title != null:
			_hud_title.text = "no model"
		if _model_info != null:
			_model_info.text = "no model loaded"
	else:
		if _model_label != null:
			_model_label.text = _model_path.get_file()
		if _hud_title != null:
			_hud_title.text = _model_path.get_file()
		if _model_info != null:
			_model_info.text = "loaded %s" % _model_path
	if _hud_stats != null:
		var clip_count := _anim_names.size()
		var bone_count := _skeleton.get_bone_count() if _skeleton != null else 0
		_hud_stats.text = "%d bones  %d clips" % [bone_count, clip_count]
	if _hud_rig_label != null:
		if _skeleton == null:
			_hud_rig_label.text = "rig: none"
		else:
			_hud_rig_label.text = "rig: %d bones  %d clips" % [
				_skeleton.get_bone_count(), _anim_names.size()]
	if _rig_info != null:
		if _skeleton == null:
			_rig_info.text = "rig: no skeleton"
		else:
			_rig_info.text = "rig: %d skeletons, %d bones  %d anim players" % [
				_skeletons.size(), _skeleton.get_bone_count(),
				_anim_players.size(),
			]
	if _anim_info != null:
		if _anim_player == null:
			_anim_info.text = "no animation player"
		else:
			_anim_info.text = "%d clips: %s" % [_anim_names.size(),
				", ".join(PackedStringArray(_anim_names)).substr(0, 70)]


func _update_camera_fields() -> void:
	if _camera_edits.is_empty():
		return
	_set_triple(_camera_edits, "pos", _fp_pos)
	_set_triple(_camera_edits, "rot", _fp_rot)


func _focus_model() -> void:
	if _model == null:
		return
	var bounds := _model_aabb(_model, Transform3D.IDENTITY)
	if bounds.size.length_squared() <= 0.0:
		return
	var center := bounds.get_center()
	var radius := maxf(bounds.size.length() * 0.5, 0.5)
	_camera.global_position = center + Vector3(0.0, radius * 0.35, radius * 2.4)
	_camera.global_rotation = Vector3(-0.18, 0.0, 0.0)
	_yaw = 0.0
	_pitch = -0.18


func _model_aabb(node: Node, parent_xform: Transform3D) -> AABB:
	var own_xform := parent_xform
	if node is Node3D:
		own_xform = parent_xform * (node as Node3D).transform
	var found := false
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			var local := mesh_instance.mesh.get_aabb()
			for corner in 8:
				var point := own_xform * (local.position + Vector3(
					local.size.x * float(corner & 1),
					local.size.y * float((corner >> 1) & 1),
					local.size.z * float((corner >> 2) & 1)))
				if not found:
					found = true
					low = point
					high = point
				else:
					low = Vector3(minf(low.x, point.x), minf(low.y, point.y),
						minf(low.z, point.z))
					high = Vector3(maxf(high.x, point.x), maxf(high.y, point.y),
						maxf(high.z, point.z))
	for child in node.get_children():
		var child_bounds := _model_aabb(child, own_xform)
		if child_bounds.size == Vector3.ZERO:
			continue
		var child_low := child_bounds.position
		var child_high := child_bounds.position + child_bounds.size
		if not found:
			found = true
			low = child_low
			high = child_high
		else:
			low = Vector3(minf(low.x, child_low.x), minf(low.y, child_low.y),
				minf(low.z, child_low.z))
			high = Vector3(maxf(high.x, child_high.x), maxf(high.y, child_high.y),
				maxf(high.z, child_high.z))
	if not found:
		return AABB()
	return AABB(low, high - low)


func _process(delta: float) -> void:
	if _camera == null:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		_update_bone_marker()
		return
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z += 1.0
	if Input.is_key_pressed(KEY_S):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_D):
		move.x += 1.0
	if Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_E):
		move.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		move.y -= 1.0
	if move.length_squared() > 0.0 and _camera.current:
		move = move.normalized()
		var speed := 8.0 if Input.is_key_pressed(KEY_SHIFT) else 4.0
		var basis := _camera.global_transform.basis
		_camera.global_position += (basis.x * move.x + basis.y * move.y \
			- basis.z * move.z) * speed * delta
	if _animation_playing:
		_overlay_timer += delta
		if _overlay_timer >= 0.05:
			_overlay_timer = 0.0
			_refresh_overlay()
	_update_bone_marker()
	if _animation_playing and _anim_player != null and _anim_time_edit != null:
		_anim_time_edit.text = "%.3f" % _anim_player.current_animation_position


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit:
			if key.physical_keycode == KEY_ESCAPE:
				get_viewport().gui_release_focus()
			return
		match key.physical_keycode:
			KEY_F:
				_focus_model()
				get_viewport().set_input_as_handled()
				return
			KEY_HOME:
				_focus_model()
				get_viewport().set_input_as_handled()
				return
			KEY_ESCAPE:
				if _looking:
					_looking = false
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					get_viewport().set_input_as_handled()
					return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_looking = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking \
				else Input.MOUSE_MODE_VISIBLE
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _looking and _camera != null and _camera.current:
		_yaw = wrapf(_yaw - motion.relative.x * 0.003, -PI, PI)
		_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.4, 1.4)
		_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)
