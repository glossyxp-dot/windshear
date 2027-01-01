# WindShear — the skybox creator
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
## the dedicated skybox maker. import a panorama or a 4x3 cubic template picture,
## see it around the camera at once, and save it as a Sky resource in
## data/skyboxes. every other tool reads that same folder.
extends Node3D

const StudioTheme := preload("res://studio/studio_theme.gd")
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
const ToolSplash := preload("res://studio/tool_splash.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")
const KitParticles := preload("res://world/kit/ws_kit_particles.gd")

const PANEL_WIDTH := 228.0
const PANEL_FONT := 7
const TITLE_FONT := 8
const STAT_FONT := 7
const BUTTON_HEIGHT := 14.0
const ROW_HEIGHT := 17.0
const FIELD_HEIGHT := 16.0
const LABEL_WIDTH := 42.0
const SKYBOX_DIR := "res://data/skyboxes"
const CUBIC_TEMPLATE := "res://assets/textures/skyboxes/cubic_sky_template.png"
const PARTICLE_EFFECT_NAMES := ["dust", "sparks", "wind", "smoke", "fire",
	"artillery", "tracers", "rain"]

var _theme: Theme
var _camera: Camera3D
var _environment: Environment
var _preview_environment: WorldEnvironment
var _viewport_container: TextureRect
var _subviewport: SubViewport
var _status: Label
var _source_label: Label
var _mode_opt: OptionButton
var _name_edit: LineEdit
var _library_opt: OptionButton
var _library_paths: Array = []
var _file_dialog: FileDialog
var _dialog_action := ""
var _current_sky: Sky = null
var _source_path := ""
var _baking := false
var _yaw := 0.0
var _pitch := 0.05
var _looking := false
var _auto_rotate := true
var _auto_button: Button
var _horizon_root: Node3D
var _horizon_button: Button
var _yaw_speed := 0.12
var _sun: DirectionalLight3D
var _sun_pitch_edit: LineEdit
var _sun_yaw_edit: LineEdit
var _sun_energy_edit: LineEdit
var _brightness_edit: LineEdit
var _contrast_edit: LineEdit
var _saturation_edit: LineEdit
var _fog_edit: LineEdit
var _fog_color_edit: LineEdit
var _fog_button: Button
var _fog_enabled := false
var _overcast_edit: LineEdit
var _fov_edit: LineEdit
var _spin_speed_edit: LineEdit
var _sky_top_edit: LineEdit
var _sky_horizon_edit: LineEdit
var _sky_ground_edit: LineEdit
var _sun_color_edit: LineEdit
var _sun_size_edit: LineEdit
var _star_density_edit: LineEdit
var _bake_res_edit: LineEdit
var _rain_button: Button
var _rain_amount_edit: LineEdit
var _rain_speed_edit: LineEdit
var _rain_length_edit: LineEdit
var _rain_width_edit: LineEdit
var _rain_color_edit: LineEdit
var _rain_wind_edit: LineEdit
var _rain_texture_edit: LineEdit
var _rain_texres_edit: LineEdit
var _rain_texture_cache_path := ""
var _rain_texture_cache_res := -1
var _rain_texture_cache: Texture2D = null
var _rain_particles: GPUParticles3D
var _elements: Array = []
var _element_offset := 0
var _gizmo_root: Node3D
var _gizmo_mode := 0
var _gizmo_axis := -1
var _gizmo_dragging := false
var _gizmo_button: Button
var _gizmo_modes: Array = [[], [], []]
var _element_opt: OptionButton
var _element_x_edit: LineEdit
var _element_y_edit: LineEdit
var _element_z_edit: LineEdit
var _element_rot_x_edit: LineEdit
var _element_rot_y_edit: LineEdit
var _element_rot_z_edit: LineEdit
var _element_scale_edit: LineEdit
var _elem_effect_opt: OptionButton
var _elem_amount_edit: LineEdit
var _elem_life_edit: LineEdit
var _elem_speed_edit: LineEdit
var _elem_size_edit: LineEdit
var _elem_radius_edit: LineEdit
var _elem_color_edit: LineEdit
var _elem_texture_edit: LineEdit
var _elem_texres_edit: LineEdit
var _elem_gravity_edit: Array = []
var _loading_element := false
var _fx_offset := 0
var _sky_undo: Array = []
var _sky_redo: Array = []
var _restoring_history := false
var _window: Window
const CAPTURE_FACES := ["front", "right", "back", "left", "top", "bottom"]


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().set("gui_embed_subwindows", false)
	_build_view()
	_build_camera()
	_build_environment()
	_build_ui()
	_build_file_dialog()
	_refresh_library()
	_apply_default_sky()
	StudioWidgets.add_workspace_bar(self, "Skybox")
	if StudioWidgets.wants_splash():
		add_child(ToolSplash.new())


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
	_viewport_container.offset_right = 0.0
	_viewport_container.offset_bottom = 0.0
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_viewport_container)
	_subviewport = SubViewport.new()
	_subviewport.name = "SkyPreview"
	_subviewport.own_world_3d = false
	_subviewport.handle_input_locally = false
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.add_child(_subviewport)
	_viewport_container.texture = _subviewport.get_texture()
	get_window().size_changed.connect(_sync_viewport_size)
	_sync_viewport_size.call_deferred()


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


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "PreviewCamera"
	_camera.fov = 80.0
	_camera.far = 500.0
	_subviewport.add_child(_camera)
	_camera.position = Vector3(0.0, 1.7, 0.0)
	_camera.rotation = Vector3(0.05, 0.0, 0.0)


func _build_environment() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.75, 0.8, 0.86)
	_environment.ambient_light_energy = 0.35
	_preview_environment = WorldEnvironment.new()
	_preview_environment.name = "PreviewEnvironment"
	_preview_environment.environment = _environment
	_subviewport.add_child(_preview_environment)
	var sun := DirectionalLight3D.new()
	sun.name = "PreviewSun"
	sun.rotation_degrees = Vector3(-40.0, -30.0, 0.0)
	sun.light_energy = 0.7
	_sun = sun
	_subviewport.add_child(sun)
	_environment.adjustment_enabled = true
	_build_rain()
	_build_horizon_guide()
	_build_gizmo()


## a toggleable guide: a fake ground plane at y=0 and a glowing ring that marks
## the horizon line for the preview.
func _build_horizon_guide() -> void:
	_horizon_root = Node3D.new()
	_horizon_root.name = "HorizonGuide"
	_subviewport.add_child(_horizon_root)

	var plane := MeshInstance3D.new()
	plane.name = "GroundGuide"
	var quad := QuadMesh.new()
	quad.size = Vector2(400.0, 400.0)
	plane.mesh = quad
	plane.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	plane.position = Vector3(0.0, 0.0, 0.0)
	var plane_material := StandardMaterial3D.new()
	plane_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	plane_material.albedo_color = Color(0.32, 0.5, 0.4, 0.3)
	plane.material_override = plane_material
	_horizon_root.add_child(plane)

	var ring := MeshInstance3D.new()
	ring.name = "HorizonLine"
	var torus := TorusMesh.new()
	torus.inner_radius = 199.5
	torus.outer_radius = 200.0
	torus.rings = 96
	torus.ring_segments = 4
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.02, 0.0)
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = Color(1.0, 0.68, 0.32)
	ring.material_override = ring_material
	_horizon_root.add_child(ring)

	_horizon_root.visible = false


func _build_gizmo() -> void:
	_gizmo_root = Node3D.new()
	_gizmo_root.name = "ElementGizmo"
	_gizmo_root.visible = false
	_subviewport.add_child(_gizmo_root)
	_gizmo_modes = [[], [], []]
	var colors := [Color(1.0, 0.25, 0.22), Color(0.30, 0.95, 0.38),
		Color(0.28, 0.55, 1.0)]
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for axis in 3:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = colors[axis]
		# move arrow
		var shaft := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.025
		cylinder.bottom_radius = 0.025
		cylinder.height = 0.55
		shaft.mesh = cylinder
		shaft.material_override = material
		shaft.position = axes[axis] * 0.45
		if axis == 0:
			shaft.rotation.z = -PI * 0.5
		elif axis == 2:
			shaft.rotation.x = PI * 0.5
		_gizmo_root.add_child(shaft)
		_gizmo_modes[0].append(shaft)
		var head := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.065
		cone.height = 0.18
		head.mesh = cone
		head.material_override = material
		head.position = axes[axis] * 0.82
		if axis == 0:
			head.rotation.z = -PI * 0.5
		elif axis == 2:
			head.rotation.x = PI * 0.5
		_gizmo_root.add_child(head)
		_gizmo_modes[0].append(head)
		# rotation ring
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.72
		torus.outer_radius = 0.78
		torus.rings = 36
		torus.ring_segments = 4
		ring.mesh = torus
		ring.material_override = material
		if axis == 0:
			ring.rotation.z = PI * 0.5
		elif axis == 2:
			ring.rotation.x = PI * 0.5
		_gizmo_root.add_child(ring)
		_gizmo_modes[1].append(ring)
		# scale handle
		var handle := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 0.12
		handle.mesh = cube
		handle.material_override = material
		handle.position = axes[axis] * 0.86
		_gizmo_root.add_child(handle)
		_gizmo_modes[2].append(handle)
	_update_gizmo_mode()


func _cycle_gizmo_mode() -> void:
	_gizmo_mode = (_gizmo_mode + 1) % 3
	_update_gizmo_mode()


func _update_gizmo_mode() -> void:
	if _gizmo_button != null:
		_gizmo_button.text = "gizmo: " + ["move", "rotate", "scale"][_gizmo_mode]
	for mode in 3:
		for node in _gizmo_modes[mode]:
			(node as Node3D).visible = mode == _gizmo_mode


func _selected_element() -> Node3D:
	if _element_opt == null:
		return null
	return _element_at(_element_opt.selected - 1)


## converts a point from the root canvas into the preview SubViewport's pixels.
func _to_viewport_point(point: Vector2) -> Vector2:
	if _viewport_container != null and _subviewport != null:
		var owner_size := _viewport_container.size
		if owner_size.x > 0.0 and owner_size.y > 0.0:
			return Vector2(
				point.x * float(_subviewport.size.x) / owner_size.x,
				point.y * float(_subviewport.size.y) / owner_size.y)
	return point


func _update_gizmo_transform() -> void:
	if _gizmo_root == null:
		return
	var element := _selected_element()
	_gizmo_root.visible = element != null
	if element != null:
		_gizmo_root.position = element.position


func _gizmo_handle_hit(mouse_pos: Vector2) -> int:
	var element := _selected_element()
	if element == null or _camera == null or not _gizmo_root.visible:
		return -1
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var origin := _camera.unproject_position(element.position)
	for axis in 3:
		var tip := _camera.unproject_position(element.position + axes[axis] * 0.9)
		var closest := Geometry2D.get_closest_point_to_segment(mouse_pos, origin, tip)
		if closest.distance_to(mouse_pos) < 14.0:
			return axis
	return -1


func _pick_element_at(mouse_pos: Vector2) -> void:
	if _camera == null or _element_opt == null:
		return
	var best := -1
	var best_px := 60.0
	for i in _elements.size():
		var element := _element_at(i)
		if element == null or _camera.is_position_behind(element.global_position):
			continue
		var screen := _camera.unproject_position(element.global_position)
		var px := screen.distance_to(mouse_pos)
		if px < best_px:
			best_px = px
			best = i
	if best < 0:
		return
	_element_opt.select(best + 1)
	_load_element_fields(_elements[best] as Node3D)
	_set_status("selected " + str((_elements[best] as Node3D).name))


func _begin_gizmo_drag(mouse_pos: Vector2) -> bool:
	_gizmo_axis = _gizmo_handle_hit(mouse_pos)
	_gizmo_dragging = _gizmo_axis >= 0
	if _gizmo_dragging:
		_push_sky_undo()
	return _gizmo_dragging


func _drag_gizmo(relative: Vector2) -> void:
	var element := _selected_element()
	if element == null or not _gizmo_dragging or _camera == null:
		return
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var axis_vec: Vector3 = axes[_gizmo_axis]
	if _gizmo_mode == 0:
		var origin := _camera.unproject_position(element.position)
		var tip := _camera.unproject_position(element.position + axis_vec)
		var screen_dir := tip - origin
		if screen_dir.length() > 0.001:
			var units := relative.dot(screen_dir.normalized()) / maxf(screen_dir.length(), 1.0)
			element.position += axis_vec * units
	elif _gizmo_mode == 1:
		var rotation := element.rotation_degrees
		rotation[_gizmo_axis] += relative.x * 0.45
		element.rotation_degrees = rotation
	else:
		var factor := clampf(1.0 + relative.x * 0.01, 0.05, 20.0)
		var scale_value := element.scale
		scale_value[_gizmo_axis] = maxf(scale_value[_gizmo_axis] * factor, 0.01)
		element.scale = scale_value
	_load_element_fields(element)


## a simple rain emitter that can be switched on in the preview. each drop is
## a thin box lined up with its fall direction, so it never billboards to the
## camera and stays readable from any view.
func _build_rain() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "PreviewRain"
	_rain_particles.amount = 500
	_rain_particles.lifetime = 0.9
	_rain_particles.emitting = false
	_rain_particles.local_coords = false
	_rain_particles.visibility_aabb = AABB(Vector3(-20, -6, -20), Vector3(40, 12, 40))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 1, 14)
	process.direction = Vector3(0, -1, 0)
	process.spread = 2.0
	process.initial_velocity_min = 12.0
	process.initial_velocity_max = 16.0
	process.gravity = Vector3(0, -4, 0)
	process.scale_min = 1.0
	process.scale_max = 1.0
	process.particle_flag_align_y = true
	_rain_particles.process_material = process
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.55, 0.05)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.75, 0.85, 1.0, 0.45)
	material.albedo_texture = _rain_soft_sprite()
	streak.material = material
	_rain_particles.draw_pass_1 = streak
	_rain_particles.position = Vector3(0, 9, 0)
	_subviewport.add_child(_rain_particles)


## a soft drop picture used by the rain when no texture file is chosen.
func _rain_soft_sprite() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.65),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var sprite := GradientTexture2D.new()
	sprite.gradient = gradient
	sprite.width = 64
	sprite.height = 64
	sprite.fill = GradientTexture2D.FILL_RADIAL
	sprite.fill_from = Vector2(0.5, 0.5)
	sprite.fill_to = Vector2(1.0, 0.5)
	return sprite


func _build_ui() -> void:
	_theme = StudioTheme.build()
	var layer := CanvasLayer.new()
	layer.name = "SkyUI"
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.name = "Root"
	root.theme = _theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_window = Window.new()
	_window.name = "SkyboxWindow"
	_window.title = "WindShear Skybox Creator"
	_window.size = Vector2i(456, 540)
	_window.content_scale_size = Vector2i(int(PANEL_WIDTH), 270)
	_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_window.min_size = Vector2i(280, 300)
	_window.close_requested.connect(_on_window_closed)
	_window.size_changed.connect(_sync_panel_window_height)
	_window.window_input.connect(_on_window_input)
	add_child(_window)
	_sync_panel_window_height.call_deferred()

	var panel_root := Control.new()
	panel_root.name = "PanelRoot"
	panel_root.theme = _theme
	panel_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel_root.anchor_left = 0.0
	panel_root.anchor_right = 1.0
	panel_root.anchor_top = 0.0
	panel_root.anchor_bottom = 1.0
	panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_window.add_child(panel_root)

	var panel := PanelContainer.new()
	panel.theme = _theme
	panel_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	scroll.add_child(column)
	var title := _label("skybox creator", TITLE_FONT)
	column.add_child(title)
	_source_label = _note_label("no skybox loaded")
	column.add_child(_source_label)

	_mode_opt = _make_option(["panorama", "cubic 4x3"])
	column.add_child(_labeled_row("kind", _mode_opt))
	column.add_child(_button("import image...", _open_image_dialog))
	column.add_child(_button("import 6x .bmp skybox...", _open_bmp_dialog))
	column.add_child(_button("use cubic template", _use_cubic_template))
	_name_edit = _labeled_field_row(column, "name", "my_skybox")
	column.add_child(_button("save skybox", _save_skybox))
	column.add_child(_note_label(
		"pictures are copied into assets/textures/skyboxes; saved skyboxes go to data/skyboxes"))
	column.add_child(_button("import 3D element...", _open_element_dialog))
	column.add_child(_note_label("3D elements: pick one, then move or resize it"))
	_element_opt = _make_option(["none"])
	_element_opt.item_selected.connect(_on_element_selected)
	column.add_child(_labeled_row("element", _element_opt))
	_element_x_edit = _labeled_field_row(column, "x", "0.00")
	_element_y_edit = _labeled_field_row(column, "y", "0.50")
	_element_z_edit = _labeled_field_row(column, "z", "-6.00")
	_element_rot_x_edit = _labeled_field_row(column, "rot x", "0.00")
	_element_rot_y_edit = _labeled_field_row(column, "rot y", "0.00")
	_element_rot_z_edit = _labeled_field_row(column, "rot z", "0.00")
	_element_scale_edit = _labeled_field_row(column, "scale", "1.00")
	_gizmo_button = _button("gizmo: move")
	_gizmo_button.pressed.connect(_cycle_gizmo_mode)
	column.add_child(_gizmo_button)
	column.add_child(_button("apply element", _apply_element_transform))
	column.add_child(_button("remove element", _remove_element))
	var history_row := HBoxContainer.new()
	history_row.add_theme_constant_override("separation", 2)
	column.add_child(history_row)
	var undo_button := _button("undo")
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button.pressed.connect(_undo_sky)
	history_row.add_child(undo_button)
	var redo_button := _button("redo")
	redo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	redo_button.pressed.connect(_redo_sky)
	history_row.add_child(redo_button)
	column.add_child(_note_label("particle / cloud element"))
	_elem_effect_opt = _make_option(PARTICLE_EFFECT_NAMES)
	_elem_effect_opt.item_selected.connect(_on_particle_type_selected)
	column.add_child(_labeled_row("type", _elem_effect_opt))
	_elem_amount_edit = _labeled_field_row(column, "density", "160")
	_elem_life_edit = _labeled_field_row(column, "life", "8.00")
	_elem_speed_edit = _labeled_field_row(column, "speed", "2.40")
	_elem_size_edit = _labeled_field_row(column, "size", "2.80")
	_elem_radius_edit = _labeled_field_row(column, "reach", "1.00")
	_elem_color_edit = _labeled_field_row(column, "color", "d1d1cc")
	_elem_texture_edit = _labeled_field_row(column, "texture", "")
	_elem_texres_edit = _labeled_field_row(column, "tex res", "0")
	column.add_child(_button("particle texture...", _open_particle_texture_dialog))
	column.add_child(_button("clear particle texture", _clear_particle_texture))
	for axis in ["gx", "gy", "gz"]:
		_elem_gravity_edit.append(_labeled_field_row(column, axis, "0.00"))
	column.add_child(_button("apply particles", _apply_particle_properties))
	column.add_child(_button("add artillery smoke", _add_artillery_smoke))
	column.add_child(_button("add fog/cloud patch", _add_cloud_patch))
	for edit in [_element_x_edit, _element_y_edit, _element_z_edit,
			_element_rot_x_edit, _element_rot_y_edit, _element_rot_z_edit,
			_element_scale_edit]:
		(edit as LineEdit).text_changed.connect(_on_element_field_changed)
	for edit in [_elem_amount_edit, _elem_life_edit, _elem_speed_edit,
			_elem_size_edit, _elem_radius_edit, _elem_color_edit,
			_elem_texture_edit, _elem_texres_edit,
			_elem_gravity_edit[0], _elem_gravity_edit[1], _elem_gravity_edit[2]]:
		(edit as LineEdit).text_changed.connect(_on_particle_field_changed)
	column.add_child(_button("export 3D skybox", _bake_elements))
	column.add_child(_note_label(
		"the full 3D scene is captured into a 4x3 skybox and exported"))

	column.add_child(_note_label("look"))
	_sun_pitch_edit = _labeled_field_row(column, "sun pitch", "-40")
	_sun_yaw_edit = _labeled_field_row(column, "sun yaw", "-30")
	_sun_energy_edit = _labeled_field_row(column, "sun", "0.70")
	_brightness_edit = _labeled_field_row(column, "bright", "1.00")
	_contrast_edit = _labeled_field_row(column, "contrast", "1.00")
	_saturation_edit = _labeled_field_row(column, "saturation", "1.00")
	_fog_edit = _labeled_field_row(column, "fog", "0.00")
	_fog_color_edit = _labeled_field_row(column, "fog col", "c7d6e6")
	_overcast_edit = _labeled_field_row(column, "overcast", "0.00")
	_fog_button = _button("fog: off")
	_fog_button.toggle_mode = true
	_fog_button.pressed.connect(_on_fog_toggled)
	column.add_child(_fog_button)
	column.add_child(_button("apply look", _apply_look))
	column.add_child(_note_label("procedural sky builder"))
	_sky_top_edit = _labeled_field_row(column, "sky top", "618fbf")
	_sky_horizon_edit = _labeled_field_row(column, "sky hor", "c7d1db")
	_sky_ground_edit = _labeled_field_row(column, "ground", "292e33")
	_sun_color_edit = _labeled_field_row(column, "sun col", "fff4d6")
	_sun_size_edit = _labeled_field_row(column, "sun size", "30.00")
	_star_density_edit = _labeled_field_row(column, "stars", "0.00")
	column.add_child(_button("build procedural sky", _build_procedural_sky))
	_bake_res_edit = _labeled_field_row(column, "bake res", "512")
	_rain_button = _button("rain: off")
	_rain_button.toggle_mode = true
	_rain_button.pressed.connect(_on_rain_toggled)
	column.add_child(_rain_button)
	column.add_child(_note_label("rain shape and motion"))
	_rain_amount_edit = _labeled_field_row(column, "drops", "500")
	_rain_speed_edit = _labeled_field_row(column, "speed", "14.00")
	_rain_length_edit = _labeled_field_row(column, "length", "0.55")
	_rain_width_edit = _labeled_field_row(column, "width", "0.05")
	_rain_color_edit = _labeled_field_row(column, "color", "bfd9ff")
	_rain_wind_edit = _labeled_field_row(column, "wind", "0.00")
	_rain_texture_edit = _labeled_field_row(column, "rain tex", "")
	_rain_texres_edit = _labeled_field_row(column, "rain res", "0")
	column.add_child(_button("rain texture...", _open_rain_texture_dialog))
	column.add_child(_button("clear rain texture", _clear_rain_texture))
	column.add_child(_button("apply rain", _apply_rain))
	for edit in [_rain_amount_edit, _rain_speed_edit, _rain_length_edit,
			_rain_width_edit, _rain_color_edit, _rain_wind_edit,
			_rain_texture_edit, _rain_texres_edit]:
		(edit as LineEdit).text_changed.connect(_on_rain_field_changed)

	_library_opt = _make_option(["none"])
	column.add_child(_labeled_row("library", _library_opt))
	var lib_row := HBoxContainer.new()
	lib_row.add_theme_constant_override("separation", 2)
	column.add_child(lib_row)
	var load_button := _button("load skybox")
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(_load_library_skybox)
	lib_row.add_child(load_button)
	var refresh_button := _button("refresh")
	refresh_button.pressed.connect(_refresh_library)
	lib_row.add_child(refresh_button)
	var delete_library_button := _button("delete")
	delete_library_button.tooltip_text = "delete the selected saved skybox"
	delete_library_button.pressed.connect(_delete_library_skybox)
	lib_row.add_child(delete_library_button)

	_fov_edit = _labeled_field_row(column, "fov", "80.00")
	_spin_speed_edit = _labeled_field_row(column, "spin spd", "0.12")
	_auto_button = _button("spin: on")
	_auto_button.toggle_mode = true
	_auto_button.button_pressed = true
	_auto_button.pressed.connect(_on_spin_toggled)
	column.add_child(_auto_button)
	_horizon_button = _button("horizon: off")
	_horizon_button.toggle_mode = true
	_horizon_button.pressed.connect(_on_horizon_toggled)
	column.add_child(_horizon_button)
	column.add_child(_note_label("WASD QE move   right-drag look"))
	_status = _note_label("")
	column.add_child(_status)


func _sync_panel_window_height() -> void:
	if _window == null:
		return
	_window.content_scale_size = Vector2i(
		int(PANEL_WIDTH), maxi(270, int(round(_window.size.y * 0.5))))


func _label(text: String, font_size: int = PANEL_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _note_label(text: String) -> Label:
	var label := _label(text, STAT_FONT)
	label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _row_label(text: String) -> Label:
	var label := _label(text, PANEL_FONT)
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _labeled_row(text: String, content: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(text))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	return row


func _labeled_field_row(col: VBoxContainer, label: String, text: String) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(label))
	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(0.0, FIELD_HEIGHT)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	var edit := LineEdit.new()
	edit.text = text
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_size_override("font_size", PANEL_FONT)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	field.add_child(edit)
	col.add_child(row)
	return edit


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


func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	_file_dialog.current_dir = ProjectSettings.globalize_path("res://")
	_file_dialog.filters = PackedStringArray([
		"*.jpg, *.jpeg, *.png, *.webp ; sky images",
	])
	add_child(_file_dialog)
	_file_dialog.file_selected.connect(_on_file_selected)


func _open_image_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "image"
	_file_dialog.title = "skybox image"
	_file_dialog.filters = PackedStringArray([
		"*.jpg, *.jpeg, *.png, *.webp ; sky images",
	])
	_file_dialog.popup_centered_ratio(0.8)


## opens the picker for a set of six Quake-style skybox BMP files.
func _open_bmp_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "bmp"
	_file_dialog.title = "Quake skybox .bmp set"
	_file_dialog.filters = PackedStringArray(["*.bmp ; quake skybox faces"])
	_file_dialog.popup_centered_ratio(0.8)


func _on_file_selected(path: String) -> void:
	if _dialog_action == "image":
		_import_image(path)
	elif _dialog_action == "bmp":
		_import_bmp_set(path)
	elif _dialog_action == "element":
		_import_3d_element(path)
	elif _dialog_action == "particle_texture":
		_apply_particle_texture(path)
	elif _dialog_action == "rain_texture":
		_apply_rain_texture(path)


## opens an image picker for the selected particle/cloud element.
func _open_particle_texture_dialog() -> void:
	var element := _element_at(_element_opt.selected - 1) if _element_opt != null else null
	if element == null or not (element is KitParticles):
		_set_status("pick a particle or cloud element first")
		return
	_dialog_action = "particle_texture"
	_file_dialog.title = "particle texture"
	_file_dialog.filters = PackedStringArray([
		"*.jpg, *.jpeg, *.png, *.webp ; particle textures",
	])
	_file_dialog.popup_centered_ratio(0.8)


func _apply_particle_texture(source: String) -> void:
	var dest := _copy_into_sky_folder(source)
	if dest.is_empty():
		_set_status("could not use " + source.get_file())
		return
	if _elem_texture_edit != null:
		_elem_texture_edit.text = dest
	_apply_particle_properties()
	_set_status("particle texture set to " + dest.get_file())


## removes the override texture from the selected particle element.
func _clear_particle_texture() -> void:
	var element := _element_at(_element_opt.selected - 1) if _element_opt != null else null
	if element == null or not (element is KitParticles):
		_set_status("pick a particle or cloud element first")
		return
	if _elem_texture_edit != null:
		_elem_texture_edit.text = ""
	_apply_particle_properties()
	_set_status("cleared particle texture")


## opens an image picker for the rain preview drops.
func _open_rain_texture_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "rain_texture"
	_file_dialog.title = "rain texture"
	_file_dialog.filters = PackedStringArray([
		"*.jpg, *.jpeg, *.png, *.webp ; rain textures",
	])
	_file_dialog.popup_centered_ratio(0.8)


## copies an image into the sky folder and puts it on the rain drops.
func _apply_rain_texture(source: String) -> void:
	var dest := _copy_into_sky_folder(source)
	if dest.is_empty():
		_set_status("could not use " + source.get_file())
		return
	if _rain_texture_edit != null:
		_rain_texture_edit.text = dest
	_rain_texture_cache_path = ""
	_apply_rain()
	_set_status("rain texture set to " + dest.get_file())


## removes the override texture from the rain drops.
func _clear_rain_texture() -> void:
	if _rain_texture_edit != null:
		_rain_texture_edit.text = ""
	_rain_texture_cache_path = ""
	_apply_rain()
	_set_status("cleared rain texture")


## reads six sibling BMP faces: <base>_ft/_rt/_bk/_lf/_up/_dn.bmp.
func _import_bmp_set(source: String) -> void:
	var file_name := source.get_file()
	var base := file_name.get_basename()
	var lower := base.to_lower()
	for suffix in ["_ft", "_rt", "_bk", "_lf", "_up", "_dn"]:
		if lower.ends_with(suffix):
			base = base.substr(0, base.length() - suffix.length())
			break
	var folder := source.get_base_dir()
	var dir := DirAccess.open(folder)
	if dir == null:
		_set_status("could not read the bmp folder")
		return
	var wanted := {
		"ft": "", "rt": "", "bk": "", "lf": "", "up": "", "dn": "",
	}
	var base_lower := base.to_lower()
	for raw_file in dir.get_files():
		var entry := str(raw_file)
		var entry_lower := entry.to_lower()
		if not entry_lower.ends_with(".bmp"):
			continue
		for key in wanted.keys():
			if entry_lower == base_lower + "_" + str(key) + ".bmp":
				wanted[key] = folder.path_join(entry)
	var missing: PackedStringArray = PackedStringArray()
	for key in wanted.keys():
		if str(wanted[key]).is_empty():
			missing.append("_ " + str(key) + ".bmp")
	if not missing.is_empty():
		_set_status("missing bmp sides: " + ", ".join(missing))
		return
	var copied := {
		"ft": "", "rt": "", "bk": "", "lf": "", "up": "", "dn": "",
	}
	for key in wanted.keys():
		var destination := _copy_into_sky_folder(str(wanted[key]))
		if destination.is_empty():
			_set_status("could not copy " + str(wanted[key]).get_file())
			return
		copied[key] = destination
	var material := Surface.make_cubemap_sky_material_from_faces(
		str(copied["ft"]), str(copied["rt"]), str(copied["bk"]),
		str(copied["lf"]), str(copied["up"]), str(copied["dn"]))
	if material == null:
		_set_status("could not build a cubemap from the bmp sides")
		return
	var sky := Sky.new()
	sky.sky_material = material
	_current_sky = sky
	_source_path = str(copied["ft"])
	_show_sky(sky)
	if _name_edit != null:
		_name_edit.text = base
	if _mode_opt != null:
		_mode_opt.selected = 1
	if _source_label != null:
		_source_label.text = "bmp set: " + base
	_set_status("loaded 6-face bmp skybox " + base)


func _open_element_dialog() -> void:
	if _file_dialog == null:
		return
	_dialog_action = "element"
	_file_dialog.title = "skybox 3D element"
	_file_dialog.filters = PackedStringArray(["*.glb, *.gltf, *.obj ; models"])
	_file_dialog.popup_centered_ratio(0.8)


## adds an imported model to the preview world so it can be baked into the sky.
func _import_3d_element(source: String) -> void:
	var ext := source.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("element must be .glb, .gltf or .obj")
		return
	var model := ModelLoader.build(source)
	if model == null:
		_set_status("could not read " + source.get_file())
		return
	_subviewport.add_child(model)
	_push_sky_undo()
	var spread := float(_element_offset % 5) - 2.0
	_element_offset += 1
	model.name = "Element%d" % _element_offset
	model.position = Vector3(spread * 0.9, 0.5, -6.0)
	_elements.append(model)
	_refresh_element_options()
	_element_opt.select(_elements.size())
	_load_element_fields(model)
	_set_status("added 3D element " + source.get_file())


func _on_element_selected(index: int) -> void:
	var element := _element_at(index - 1)
	if element != null:
		_load_element_fields(element)


func _element_at(index: int) -> Node3D:
	if index < 0 or index >= _elements.size():
		return null
	var element := _elements[index] as Node3D
	if element == null or not is_instance_valid(element):
		return null
	return element


func _refresh_element_options() -> void:
	if _element_opt == null:
		return
	_element_opt.clear()
	_element_opt.add_item("none")
	for i in _elements.size():
		var element := _elements[i] as Node3D
		var label := "element %d" % (i + 1)
		if element != null:
			label = str(element.name)
		_element_opt.add_item(label)


func _load_element_fields(element: Node3D) -> void:
	if _element_x_edit == null:
		return
	_loading_element = true
	_element_x_edit.text = "%.2f" % element.position.x
	_element_y_edit.text = "%.2f" % element.position.y
	_element_z_edit.text = "%.2f" % element.position.z
	_element_rot_x_edit.text = "%.2f" % element.rotation_degrees.x
	_element_rot_y_edit.text = "%.2f" % element.rotation_degrees.y
	_element_rot_z_edit.text = "%.2f" % element.rotation_degrees.z
	_element_scale_edit.text = "%.2f" % element.scale.x
	if element is KitParticles:
		var particles: KitParticles = element as KitParticles
		_elem_effect_opt.select(int(particles.effect))
		_elem_amount_edit.text = str(particles.amount)
		_elem_life_edit.text = "%.2f" % particles.lifetime
		_elem_speed_edit.text = "%.2f" % particles.speed
		_elem_size_edit.text = "%.2f" % particles.size
		_elem_radius_edit.text = "%.2f" % particles.emission_radius
		_elem_color_edit.text = particles.color.to_html(false)
		_elem_texture_edit.text = particles.texture_path
		_elem_texres_edit.text = str(particles.texture_resolution)
		(_elem_gravity_edit[0] as LineEdit).text = "%.2f" % particles.gravity.x
		(_elem_gravity_edit[1] as LineEdit).text = "%.2f" % particles.gravity.y
		(_elem_gravity_edit[2] as LineEdit).text = "%.2f" % particles.gravity.z
	_loading_element = false


func _on_element_field_changed(_text: String) -> void:
	if not _loading_element and not _restoring_history:
		_apply_element_transform()


func _snapshot_sky_state() -> Array:
	var state: Array = []
	for i in _elements.size():
		var node := _element_at(i)
		if node == null:
			continue
		var entry := {
			"node": node,
			"pos": node.position,
			"rot": node.rotation_degrees,
			"scale": node.scale,
			"particles": false,
		}
		if node is KitParticles:
			var particles := node as KitParticles
			entry["particles"] = true
			entry["effect"] = int(particles.effect)
			entry["amount"] = particles.amount
			entry["lifetime"] = particles.lifetime
			entry["speed"] = particles.speed
			entry["size"] = particles.size
			entry["radius"] = particles.emission_radius
			entry["color"] = particles.color
			entry["texture_path"] = particles.texture_path
			entry["texture_resolution"] = particles.texture_resolution
			entry["gravity"] = particles.gravity
			entry["emitting"] = particles.emitting
		state.append(entry)
	return state


func _restore_sky_state(state: Array) -> void:
	_restoring_history = true
	var keep: Array = []
	for entry in state:
		keep.append(entry["node"])
	for node in _elements:
		if node is Node3D and not keep.has(node):
			var current := node as Node3D
			if current.get_parent() == _subviewport:
				_subviewport.remove_child(current)
	for entry in state:
		var node := entry["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if node.get_parent() != _subviewport:
			_subviewport.add_child(node)
		node.position = entry["pos"]
		node.rotation_degrees = entry["rot"]
		node.scale = entry["scale"]
		if bool(entry.get("particles", false)) and node is KitParticles:
			var particles := node as KitParticles
			particles.set("effect", int(entry["effect"]))
			particles.amount = int(entry["amount"])
			particles.lifetime = float(entry["lifetime"])
			particles.speed = float(entry["speed"])
			particles.size = float(entry["size"])
			particles.emission_radius = float(entry["radius"])
			particles.color = entry["color"]
			particles.texture_path = str(entry["texture_path"])
			particles.texture_resolution = int(entry["texture_resolution"])
			particles.gravity = entry["gravity"]
			particles.emitting = bool(entry["emitting"])
	_elements.clear()
	for entry in state:
		_elements.append(entry["node"])
	_refresh_element_options()
	if _elements.size() > 0:
		_element_opt.select(_elements.size())
		_load_element_fields(_element_at(_elements.size() - 1))
	else:
		_element_opt.select(0)
	_update_gizmo_transform()
	_restoring_history = false


func _push_sky_undo() -> void:
	if _restoring_history:
		return
	_sky_undo.append(_snapshot_sky_state())
	if _sky_undo.size() > 50:
		_sky_undo.pop_front()
	_sky_redo.clear()


func _undo_sky() -> void:
	if _sky_undo.is_empty():
		_set_status("nothing to undo")
		return
	_sky_redo.append(_snapshot_sky_state())
	var state: Array = _sky_undo.pop_back()
	_restore_sky_state(state)
	_set_status("undone")


func _redo_sky() -> void:
	if _sky_redo.is_empty():
		_set_status("nothing to redo")
		return
	_sky_undo.append(_snapshot_sky_state())
	var state: Array = _sky_redo.pop_back()
	_restore_sky_state(state)
	_set_status("redone")


func _apply_element_transform() -> void:
	if _element_opt == null:
		return
	var element := _element_at(_element_opt.selected - 1)
	if element == null:
		_set_status("pick a 3D element first")
		return
	_push_sky_undo()
	element.position = Vector3(
		_parse_number(_element_x_edit, element.position.x),
		_parse_number(_element_y_edit, element.position.y),
		_parse_number(_element_z_edit, element.position.z))
	element.rotation_degrees = Vector3(
		_parse_number(_element_rot_x_edit, element.rotation_degrees.x),
		_parse_number(_element_rot_y_edit, element.rotation_degrees.y),
		_parse_number(_element_rot_z_edit, element.rotation_degrees.z))
	var factor := maxf(_parse_number(_element_scale_edit, element.scale.x), 0.01)
	if absf(factor - element.scale.x) > 0.005:
		element.scale = Vector3.ONE * factor
	_set_status("element moved and resized")


func _on_particle_field_changed(_text: String) -> void:
	if _loading_element:
		return
	var element := _element_at(_element_opt.selected - 1) if _element_opt != null else null
	if element is KitParticles:
		_apply_particle_properties()


func _on_particle_type_selected(_index: int) -> void:
	if not _loading_element:
		_apply_particle_properties()


func _apply_particle_properties() -> void:
	if _element_opt == null:
		return
	var element := _element_at(_element_opt.selected - 1)
	if element == null or not (element is KitParticles):
		_set_status("pick a particle or cloud element first")
		return
	var particles: KitParticles = element as KitParticles
	_push_sky_undo()
	if _elem_effect_opt != null:
		particles.set("effect", _elem_effect_opt.selected)
	particles.amount = maxi(int(round(_parse_number(_elem_amount_edit, 160.0))), 1)
	particles.lifetime = maxf(_parse_number(_elem_life_edit, 8.0), 0.05)
	particles.speed = maxf(_parse_number(_elem_speed_edit, 2.4), 0.0)
	particles.size = maxf(_parse_number(_elem_size_edit, 2.8), 0.01)
	particles.emission_radius = maxf(_parse_number(_elem_radius_edit, 1.0), 0.0)
	var hex := _elem_color_edit.text.strip_edges()
	if hex.length() == 6 or hex.length() == 8:
		particles.color = Color.from_string(hex, particles.color)
	particles.texture_path = _elem_texture_edit.text.strip_edges()
	particles.texture_resolution = clampi(
		int(round(_parse_number(_elem_texres_edit, 0.0))), 0, 4096)
	particles.gravity = Vector3(
		_parse_number(_elem_gravity_edit[0] as LineEdit, 0.0),
		_parse_number(_elem_gravity_edit[1] as LineEdit, 0.0),
		_parse_number(_elem_gravity_edit[2] as LineEdit, 0.0))
	_set_status("particle settings applied")


func _remove_element() -> void:
	if _element_opt == null:
		return
	var index := _element_opt.selected - 1
	var element := _element_at(index)
	if element == null:
		_set_status("pick a 3D element first")
		return
	_push_sky_undo()
	_elements.remove_at(index)
	if element.get_parent() == _subviewport:
		_subviewport.remove_child(element)
	_refresh_element_options()
	_element_opt.select(0)
	_update_gizmo_transform()
	_set_status("element removed")


## adds an artillery smoke column out near the horizon, ready to move and size.
func _add_artillery_smoke() -> void:
	_push_sky_undo()
	var smoke := KitParticles.new()
	_fx_offset += 1
	smoke.name = "ArtillerySmoke%d" % _fx_offset
	smoke.set("effect", KitParticles.Effect.ARTILLERY)
	smoke.set("amount", 160)
	smoke.set("lifetime", 8.0)
	smoke.set("speed", 2.4)
	smoke.set("size", 2.8)
	smoke.set("emission_radius", 1.0)
	smoke.set("color", Color(0.82, 0.82, 0.80, 0.55))
	smoke.set("gravity", Vector3(0.25, 0.35, 0.0))
	var angle := float(_fx_offset) * 1.7
	smoke.position = Vector3(
		cos(angle) * 20.0,
		2.0 + float(_fx_offset % 3) * 1.4,
		-30.0 + sin(angle) * 9.0)
	_subviewport.add_child(smoke)
	_elements.append(smoke)
	_refresh_element_options()
	_element_opt.select(_elements.size())
	_load_element_fields(smoke)
	_set_status("added artillery smoke")


## adds a soft fog/cloud bank in the sky, ready to move and size.
func _add_cloud_patch() -> void:
	_push_sky_undo()
	var cloud := KitParticles.new()
	_fx_offset += 1
	cloud.name = "CloudBank%d" % _fx_offset
	cloud.set("effect", KitParticles.Effect.SMOKE)
	cloud.set("amount", 180)
	cloud.set("lifetime", 12.0)
	cloud.set("speed", 0.4)
	cloud.set("size", 5.0)
	cloud.set("emission_radius", 4.0)
	cloud.set("color", Color(0.92, 0.93, 0.94, 0.35))
	cloud.set("gravity", Vector3(0.16, 0.04, 0.0))
	var cangle := float(_fx_offset) * 2.3
	cloud.position = Vector3(
		cos(cangle) * 24.0,
		4.0 + float(_fx_offset % 4) * 1.8,
		-31.0 + sin(cangle) * 10.0)
	_subviewport.add_child(cloud)
	_elements.append(cloud)
	_refresh_element_options()
	_element_opt.select(_elements.size())
	_load_element_fields(cloud)
	_set_status("added fog/cloud patch")


## applies the look fields to the sun and environment.
func _apply_look() -> void:
	if _sun != null:
		_sun.rotation_degrees = Vector3(
			_parse_number(_sun_pitch_edit, -40.0),
			_parse_number(_sun_yaw_edit, -30.0), 0.0)
		_sun.light_energy = maxf(_parse_number(_sun_energy_edit, 0.7), 0.0)
		var sun_hex := _sun_color_edit.text.strip_edges() \
			if _sun_color_edit != null else ""
		if sun_hex.length() == 6 or sun_hex.length() == 8:
			_sun.light_color = Color.from_string(sun_hex, _sun.light_color)
	if _environment != null:
		_environment.adjustment_enabled = true
		_environment.adjustment_contrast = maxf(
			_parse_number(_contrast_edit, 1.0), 0.0)
		var fog := maxf(_parse_number(_fog_edit, 0.0), 0.0)
		var overcast := clampf(_parse_number(_overcast_edit, 0.0), 0.0, 1.0)
		_environment.adjustment_saturation = maxf(
			_parse_number(_saturation_edit, 1.0), 0.0) * (1.0 - overcast * 0.62)
		_environment.adjustment_brightness = maxf(
			_parse_number(_brightness_edit, 1.0), 0.0) * (1.0 - overcast * 0.12)
		_environment.ambient_light_energy = 0.35 + overcast * 0.35
		_environment.fog_enabled = _fog_enabled or fog > 0.0 or overcast > 0.0
		_environment.fog_density = maxf(maxf(fog, overcast * 0.03), 0.0001)
		var fog_color := Color(0.78, 0.84, 0.9)
		var fog_hex := _fog_color_edit.text.strip_edges() if _fog_color_edit != null else ""
		if fog_hex.length() == 6 or fog_hex.length() == 8:
			fog_color = Color.from_string(fog_hex, fog_color)
		_environment.fog_light_color = fog_color.lerp(Color(0.66, 0.70, 0.74), overcast)
	if _camera != null and _fov_edit != null:
		_camera.fov = clampf(_parse_number(_fov_edit, 80.0), 20.0, 150.0)
	if _spin_speed_edit != null:
		_yaw_speed = clampf(_parse_number(_spin_speed_edit, 0.12), 0.0, 4.0)
	_set_status("look applied")


func _on_fog_toggled() -> void:
	_fog_enabled = _fog_button.button_pressed
	_fog_button.text = "fog: on" if _fog_enabled else "fog: off"
	_apply_look()


func _build_procedural_sky() -> void:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color.from_string(
		_sky_top_edit.text.strip_edges(), material.sky_top_color)
	material.sky_horizon_color = Color.from_string(
		_sky_horizon_edit.text.strip_edges(), material.sky_horizon_color)
	material.ground_bottom_color = Color.from_string(
		_sky_ground_edit.text.strip_edges(), material.ground_bottom_color)
	material.ground_horizon_color = material.sky_horizon_color
	material.sun_angle_max = clampf(_parse_number(_sun_size_edit, 30.0), 0.0, 100.0)
	material.sky_energy_multiplier = 1.0 + clampf(
		_parse_number(_star_density_edit, 0.0), 0.0, 1.0) * 0.25
	var sky := Sky.new()
	sky.sky_material = material
	_current_sky = sky
	_show_sky(sky)
	_set_status("procedural sky updated")


func _parse_number(edit: LineEdit, fallback: float) -> float:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if not text.is_valid_float():
		return fallback
	return float(text)


func _on_horizon_toggled() -> void:
	var on := _horizon_button.button_pressed
	_horizon_button.text = "horizon: on" if on else "horizon: off"
	if _horizon_root != null:
		_horizon_root.visible = on
	_set_status(_horizon_button.text)


func _on_rain_toggled() -> void:
	var raining := _rain_button.button_pressed
	_rain_button.text = "rain: on" if raining else "rain: off"
	_apply_rain()
	if _rain_particles != null:
		_rain_particles.emitting = raining
	_set_status(_rain_button.text)


func _on_rain_field_changed(_text: String) -> void:
	_apply_rain()


func _apply_rain() -> void:
	if _rain_particles == null:
		return
	_rain_particles.amount = clampi(int(round(
		_parse_number(_rain_amount_edit, 500.0))), 1, 5000)
	var speed := maxf(_parse_number(_rain_speed_edit, 14.0), 0.1)
	var length := maxf(_parse_number(_rain_length_edit, 0.55), 0.01)
	var width := maxf(_parse_number(_rain_width_edit, 0.05), 0.005)
	var wind := _parse_number(_rain_wind_edit, 0.0)
	var process := _rain_particles.process_material as ParticleProcessMaterial
	if process != null:
		process.initial_velocity_min = speed * 0.85
		process.initial_velocity_max = speed * 1.15
		process.gravity = Vector3(wind, -4.0, 0.0)
		process.scale_min = 1.0
		process.scale_max = 1.0
	if process != null:
		process.particle_flag_align_y = true
	var streak := _rain_particles.draw_pass_1 as PrimitiveMesh
	if streak != null:
		streak.set("size", Vector3(width, length, width))
		var material := streak.material as StandardMaterial3D
		if material != null:
			var hex := _rain_color_edit.text.strip_edges()
			if hex.length() == 6 or hex.length() == 8:
				var parsed := Color.from_string(hex, material.albedo_color)
				if hex.length() == 6:
					parsed.a = material.albedo_color.a
				material.albedo_color = parsed
			var path := _rain_texture_edit.text.strip_edges() \
				if _rain_texture_edit != null else ""
			var resolution := clampi(
				int(round(_parse_number(_rain_texres_edit, 0.0))), 0, 4096)
			if path != _rain_texture_cache_path \
					or resolution != _rain_texture_cache_res:
				_rain_texture_cache_path = path
				_rain_texture_cache_res = resolution
				_rain_texture_cache = null
				if not path.is_empty():
					_rain_texture_cache = Surface.load_texture_file(
						path, resolution)
			material.albedo_texture = _rain_texture_cache \
				if _rain_texture_cache != null else _rain_soft_sprite()
	_set_status("rain updated")


## one camera rotation for each cube side, in CAPTURE_FACES order.
func _face_rotation(index: int) -> Vector3:
	match index:
		1:
			return Vector3(0.0, -PI * 0.5, 0.0)
		2:
			return Vector3(0.0, PI, 0.0)
		3:
			return Vector3(0.0, PI * 0.5, 0.0)
		4:
			return Vector3(PI * 0.5, 0.0, 0.0)
		5:
			return Vector3(-PI * 0.5, 0.0, 0.0)
	return Vector3.ZERO


## renders one side of the current 3D sky scene.
func _capture_face(index: int, face_size: int = 512) -> Image:
	var capture := SubViewport.new()
	capture.size = Vector2i(face_size, face_size)
	capture.own_world_3d = false
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(capture)
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.near = 0.05
	cam.far = 500.0
	cam.current = true
	capture.add_child(cam)
	cam.rotation = _face_rotation(index)
	await RenderingServer.frame_post_draw
	var image := capture.get_texture().get_image()
	capture.queue_free()
	return image


## assembles the six sides of the full 3D scene into the 4x3 cubic template,
## saves the image and the Sky resource in the shared folders, and shows it.
func _bake_elements() -> void:
	if _baking:
		_set_status("already baking the skybox")
		return
	_baking = true
	var face_size := 512
	if _bake_res_edit != null:
		face_size = clampi(int(round(_parse_number(_bake_res_edit, 512.0))), 256, 2048)
	var faces: Array = []
	for i in 6:
		faces.append(await _capture_face(i, face_size))
	_baking = false
	var sheet := Image.create(face_size * 4, face_size * 3, false,
		Image.FORMAT_RGBA8)
	sheet.fill(Color.BLACK)
	# cubic template layout: sides front/right/back/left in the middle row,
	# top above and bottom below the left face in the fourth column.
	var dests := [
		Vector2i(0, face_size),               # front
		Vector2i(face_size, face_size),       # right
		Vector2i(face_size * 2, face_size),   # back
		Vector2i(face_size * 3, face_size),   # left
		Vector2i(face_size * 3, 0),           # top
		Vector2i(face_size * 3, face_size * 2), # bottom
	]
	for i in 6:
		var face: Image = faces[i]
		if face == null:
			continue
		face.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(face, Rect2i(0, 0, face_size, face_size), dests[i])
	var base_name := "skybox"
	if _name_edit != null and not _name_edit.text.strip_edges().is_empty():
		base_name = _name_edit.text.strip_edges().trim_suffix(".tres").validate_filename()
	if base_name.is_empty():
		base_name = "skybox"
	var dir := "res://assets/textures/skyboxes"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var target := dir.path_join(base_name + "_skybox.png")
	if sheet.save_png(ProjectSettings.globalize_path(target)) != OK:
		_set_status("could not save the exported skybox image")
		return
	var sky := _build_sky_from_file(target, true)
	if sky == null:
		_set_status("could not build the exported skybox")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKYBOX_DIR))
	var target_tres := SKYBOX_DIR.path_join(base_name + "_sky.tres")
	if ResourceSaver.save(sky, target_tres) != OK:
		_set_status("could not save the exported skybox")
		return
	_current_sky = sky
	_source_path = target_tres
	_show_sky(sky)
	_refresh_library(target_tres)
	if _mode_opt != null:
		_mode_opt.selected = 1
	if _source_label != null:
		_source_label.text = "exported: " + target.get_file()
	_set_status("exported skybox to " + target + " and " + target_tres)


func _import_image(source: String) -> void:
	var ext := source.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("skybox must be .jpg, .png or .webp")
		return
	var dest := _copy_into_sky_folder(source)
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	var cubic := _mode_opt != null and _mode_opt.selected == 1
	_preview_from_file(dest, cubic)


func _use_cubic_template() -> void:
	_mode_opt.selected = 1
	_preview_from_file(CUBIC_TEMPLATE, true)


func _preview_from_file(path: String, cubic: bool) -> void:
	var sky := _build_sky_from_file(path, cubic)
	if sky == null:
		_set_status("could not build the skybox from " + path.get_file())
		return
	_source_path = path
	_current_sky = sky
	_show_sky(sky)
	if _name_edit != null:
		_name_edit.text = path.get_file().get_basename()
	if _source_label != null:
		_source_label.text = ("cubic: " if cubic else "panorama: ") + path.get_file()
	_set_status("previewing " + path.get_file())


func _build_sky_from_file(path: String, cubic: bool) -> Sky:
	if cubic:
		var material := Surface.make_cubemap_sky_material(path)
		if material == null:
			return null
		var sky := Sky.new()
		sky.sky_material = material
		return sky
	var texture := Surface.load_texture_file(path)
	if texture == null:
		return null
	var material := PanoramaSkyMaterial.new()
	material.panorama = texture
	var sky := Sky.new()
	sky.sky_material = material
	return sky


func _show_sky(sky: Sky) -> void:
	if _environment == null:
		return
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky


func _apply_default_sky() -> void:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color(0.38, 0.56, 0.75)
	material.sky_horizon_color = Color(0.78, 0.82, 0.86)
	var sky := Sky.new()
	sky.sky_material = material
	_current_sky = sky
	_show_sky(sky)


func _save_skybox() -> void:
	if _current_sky == null:
		_set_status("import a skybox first")
		return
	if not Surface.sky_is_usable(_current_sky):
		_set_status("this skybox has no usable picture to save")
		return
	var name_text := "my_skybox"
	if _name_edit != null:
		name_text = _name_edit.text.strip_edges()
	if name_text.is_empty():
		name_text = "my_skybox"
	if name_text.ends_with(".tres"):
		name_text = name_text.get_basename()
	name_text = name_text.validate_filename()
	if name_text.is_empty():
		name_text = "my_skybox"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKYBOX_DIR))
	var target := SKYBOX_DIR.path_join(name_text + "_sky.tres")
	if ResourceSaver.save(_current_sky, target) != OK:
		_set_status("could not save the skybox")
		return
	_source_path = target
	if _source_label != null:
		_source_label.text = "saved: " + target.get_file()
	_refresh_library(target)
	_set_status("saved " + target.get_file())


func _refresh_library(select_path: String = "") -> void:
	if _library_opt == null:
		return
	_library_opt.clear()
	_library_paths.clear()
	_library_opt.add_item("none")
	_library_paths.append("")
	var dir := DirAccess.open(SKYBOX_DIR)
	if dir != null:
		var files: Array = Array(dir.get_files())
		files.sort()
		for raw_file in files:
			var file_name := str(raw_file)
			if not file_name.ends_with(".tres"):
				continue
			_library_opt.add_item(file_name.get_basename())
			_library_paths.append(SKYBOX_DIR.path_join(file_name))
	if select_path.is_empty():
		select_path = _source_path
	var index := _library_paths.find(select_path)
	if index > 0:
		_library_opt.select(index)


func _load_library_skybox() -> void:
	if _library_opt == null:
		return
	var index := _library_opt.selected
	if index <= 0 or index >= _library_paths.size():
		_set_status("pick a saved skybox first")
		return
	var path := str(_library_paths[index])
	var loaded := Surface.load_usable_sky(path)
	if loaded == null:
		_set_status("skybox %s is broken or missing its picture"
			% path.get_file().get_basename())
		return
	_current_sky = loaded
	_show_sky(_current_sky)
	_source_path = path
	if _source_label != null:
		_source_label.text = "saved: " + path.get_file()
	if _name_edit != null:
		_name_edit.text = path.get_file().get_basename().trim_suffix("_sky")
	_set_status("loaded " + path.get_file())


## removes the saved skybox picked in the library dropdown.
func _delete_library_skybox() -> void:
	if _library_opt == null:
		return
	var index := _library_opt.selected
	if index <= 0 or index >= _library_paths.size():
		_set_status("pick a saved skybox to delete first")
		return
	var path := str(_library_paths[index])
	var absolute := ProjectSettings.globalize_path(path)
	if not absolute.begins_with(ProjectSettings.globalize_path(SKYBOX_DIR)):
		_set_status("that file is outside the skybox library")
		return
	if DirAccess.remove_absolute(absolute) != OK:
		_set_status("could not delete " + path.get_file())
		return
	if _source_path == path:
		_source_path = ""
	if _source_label != null and _source_label.text.contains(path.get_file()):
		_source_label.text = "deleted: " + path.get_file()
	_refresh_library()
	_library_opt.select(0)
	_set_status("deleted " + path.get_file())


func _on_spin_toggled() -> void:
	_auto_rotate = _auto_button.button_pressed
	_auto_button.text = "spin: on" if _auto_rotate else "spin: off"


func _copy_into_sky_folder(source: String) -> String:
	var target_dir := "res://assets/textures/skyboxes"
	var abs_source := ProjectSettings.globalize_path(source)
	if not FileAccess.file_exists(abs_source):
		abs_source = source
	if not FileAccess.file_exists(abs_source):
		return ""
	var dir_abs := ProjectSettings.globalize_path(target_dir)
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var target_abs := dir_abs.path_join(source.get_file())
	if abs_source != target_abs:
		if FileAccess.file_exists(target_abs):
			DirAccess.remove_absolute(target_abs)
		if DirAccess.copy_absolute(abs_source, target_abs) != OK:
			return ""
	return target_dir.path_join(source.get_file())


func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.tooltip_text = message


## true when a text field in either window has the keyboard focus.
func _editing_field() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return true
	if _window != null:
		var panel_focus := _window.gui_get_focus_owner()
		if panel_focus is LineEdit or panel_focus is TextEdit:
			return true
	return false


## true when the separate panel window owns the keyboard.
func _panel_has_focus() -> bool:
	return _window != null and _window.visible and _window.has_focus()


## routes undo, redo and delete typed while the panel window has focus.
func _on_window_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_ESCAPE:
		if _editing_field() and _window != null:
			_window.gui_release_focus()
			_window.set_input_as_handled()
		return
	if _editing_field():
		return
	var code := key.physical_keycode
	if code == 0:
		code = key.keycode
	var handled := false
	if key.ctrl_pressed:
		if code == KEY_Z:
			if key.shift_pressed:
				_redo_sky()
			else:
				_undo_sky()
			handled = true
		elif code == KEY_Y:
			_redo_sky()
			handled = true
	elif code == KEY_DELETE:
		_remove_element()
		handled = true
	if handled and _window != null:
		_window.set_input_as_handled()


func _process(delta: float) -> void:
	if _camera == null:
		return
	if not _editing_field() and not _panel_has_focus():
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
		if move.length_squared() > 0.0:
			move = move.normalized()
			var speed := 12.0 if Input.is_key_pressed(KEY_SHIFT) else 6.0
			var basis := _camera.global_transform.basis
			_camera.global_position += (basis.x * move.x + basis.y * move.y \
				- basis.z * move.z) * speed * delta
	if _auto_rotate:
		_yaw = wrapf(_yaw + delta * _yaw_speed, -PI, PI)
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_update_gizmo_transform()


func _on_window_closed() -> void:
	if _window != null:
		_window.hide()
	_set_status("side panel hidden, Tab shows it again")


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo \
			and key.physical_keycode == KEY_TAB and _window != null:
		_window.visible = not _window.visible
		get_viewport().set_input_as_handled()
		return
	if key != null and key.pressed and not key.echo:
		if key.ctrl_pressed and (key.keycode == KEY_Z or key.physical_keycode == KEY_Z):
			if key.shift_pressed:
				_redo_sky()
			else:
				_undo_sky()
			get_viewport().set_input_as_handled()
			return
		if key.ctrl_pressed and (key.keycode == KEY_Y or key.physical_keycode == KEY_Y):
			_redo_sky()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_DELETE or key.physical_keycode == KEY_DELETE:
			_remove_element()
			get_viewport().set_input_as_handled()
			return
	var button := event as InputEventMouseButton
	if button != null:
		if button.pressed:
			get_viewport().gui_release_focus()
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_looking = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking \
				else Input.MOUSE_MODE_VISIBLE
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				var viewport_pos := _to_viewport_point(button.position)
				if not _begin_gizmo_drag(viewport_pos):
					_pick_element_at(viewport_pos)
			else:
				_gizmo_dragging = false
				_gizmo_axis = -1
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _gizmo_dragging:
		_drag_gizmo(_to_viewport_point(motion.relative))
		return
	if motion != null and _looking:
		_yaw = wrapf(_yaw - motion.relative.x * 0.003, -PI, PI)
		_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.4, 1.4)
		_camera.rotation = Vector3(_pitch, _yaw, 0.0)
