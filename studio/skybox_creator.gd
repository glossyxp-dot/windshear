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
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")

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
var _rain_button: Button
var _rain_particles: GPUParticles3D
var _elements: Array = []
var _element_offset := 0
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


## a simple rain emitter that can be switched on in the preview.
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
	process.scale_min = 0.03
	process.scale_max = 0.05
	_rain_particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(0.75, 0.85, 1.0, 0.45)
	quad.material = material
	_rain_particles.draw_pass_1 = quad
	_rain_particles.position = Vector3(0, 9, 0)
	_subviewport.add_child(_rain_particles)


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
	add_child(_window)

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
	column.add_child(_button("apply look", _apply_look))
	_rain_button = _button("rain: off")
	_rain_button.toggle_mode = true
	_rain_button.pressed.connect(_on_rain_toggled)
	column.add_child(_rain_button)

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
	var spread := float(_element_offset % 5) - 2.0
	_element_offset += 1
	model.position = Vector3(spread * 0.9, 0.5, -6.0)
	_elements.append(model)
	_set_status("added 3D element " + source.get_file())


## applies the look fields to the sun and environment.
func _apply_look() -> void:
	if _sun != null:
		_sun.rotation_degrees = Vector3(
			_parse_number(_sun_pitch_edit, -40.0),
			_parse_number(_sun_yaw_edit, -30.0), 0.0)
		_sun.light_energy = maxf(_parse_number(_sun_energy_edit, 0.7), 0.0)
	if _environment != null:
		_environment.adjustment_enabled = true
		_environment.adjustment_brightness = maxf(
			_parse_number(_brightness_edit, 1.0), 0.0)
		_environment.adjustment_contrast = maxf(
			_parse_number(_contrast_edit, 1.0), 0.0)
		_environment.adjustment_saturation = maxf(
			_parse_number(_saturation_edit, 1.0), 0.0)
		var fog := maxf(_parse_number(_fog_edit, 0.0), 0.0)
		_environment.fog_enabled = fog > 0.0
		_environment.fog_density = maxf(fog, 0.0001)
		_environment.fog_light_color = Color(0.78, 0.84, 0.9)
	_set_status("look applied")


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
	if _rain_particles != null:
		_rain_particles.emitting = raining
	_set_status(_rain_button.text)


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
	var face_size := 512
	var faces: Array = []
	for i in 6:
		faces.append(await _capture_face(i, face_size))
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
		base_name = _name_edit.text.strip_edges()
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
	ResourceSaver.save(sky, target_tres)
	_current_sky = sky
	_source_path = target
	_show_sky(sky)
	_refresh_library()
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
	var name_text := "my_skybox"
	if _name_edit != null:
		name_text = _name_edit.text.strip_edges()
	if name_text.is_empty():
		name_text = "my_skybox"
	if name_text.ends_with(".tres"):
		name_text = name_text.get_basename()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKYBOX_DIR))
	var target := SKYBOX_DIR.path_join(name_text + "_sky.tres")
	if ResourceSaver.save(_current_sky, target) != OK:
		_set_status("could not save the skybox")
		return
	_refresh_library()
	_set_status("saved " + target.get_file())


func _refresh_library() -> void:
	if _library_opt == null:
		return
	_library_opt.clear()
	_library_paths.clear()
	_library_opt.add_item("none")
	_library_paths.append("")
	var dir := DirAccess.open(SKYBOX_DIR)
	if dir == null:
		return
	for raw_file in dir.get_files():
		var file_name := str(raw_file)
		if not file_name.ends_with(".tres"):
			continue
		_library_opt.add_item(file_name.get_basename())
		_library_paths.append(SKYBOX_DIR.path_join(file_name))


func _load_library_skybox() -> void:
	if _library_opt == null:
		return
	var index := _library_opt.selected
	if index <= 0 or index >= _library_paths.size():
		_set_status("pick a saved skybox first")
		return
	var path := str(_library_paths[index])
	var loaded := ResourceLoader.load(path, "",
		ResourceLoader.CACHE_MODE_IGNORE)
	if not (loaded is Sky):
		_set_status("could not load " + path.get_file())
		return
	_current_sky = loaded as Sky
	_show_sky(_current_sky)
	_source_path = path
	if _source_label != null:
		_source_label.text = "saved: " + path.get_file()
	if _name_edit != null:
		_name_edit.text = path.get_file().get_basename().trim_suffix("_sky")
	_set_status("loaded " + path.get_file())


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


func _process(delta: float) -> void:
	if _camera == null:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if not (focus is LineEdit or focus is TextEdit):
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
	var button := event as InputEventMouseButton
	if button != null:
		if button.pressed:
			get_viewport().gui_release_focus()
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_looking = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking \
				else Input.MOUSE_MODE_VISIBLE
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _looking:
		_yaw = wrapf(_yaw - motion.relative.x * 0.003, -PI, PI)
		_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.4, 1.4)
		_camera.rotation = Vector3(_pitch, _yaw, 0.0)
