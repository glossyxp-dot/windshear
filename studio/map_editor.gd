# WindShear — the self-contained GUI map editor
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
# more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the map editor that replaces the outside tools. one scene, one panel, no
## TrenchBroom.
##
## [br]- add and edit kit blocks, with position and size typed in the panel;
## [br]- import a model (glb, gltf or obj); it is copied into assets/models and
##   its own textures come with it; put a new texture on any block or model;
## [br]- add triggers and the other section points to the room;
## [br]- save the scene and export the section data the game and CI read.
##
## the editor camera flies with WASD and QE, right-drag turns the view, and a
## left click picks the piece under the crosshair. the mouse stays visible so
## the panel is always usable.
extends Node3D

## the kit pieces.
const KitBlock := preload("res://world/kit/ws_kit_block.gd")
const KitProp := preload("res://world/kit/ws_kit_prop.gd")
const KitPoint := preload("res://world/kit/ws_kit_point.gd")
## the section data exporter.
const Exporter := preload("res://addons/level_tools/ws_section_exporter.gd")
## the studio theme.
const StudioTheme := preload("res://studio/studio_theme.gd")

## the room that opens by default.
const DEFAULT_SCENE := "res://data/sandboxes/sSB_01.tscn"

# the panel is laid out in the studio's own units: the project draws at 480x270
# and scales the whole screen, so these numbers match studio.gd exactly.
## the editor panel width, in studio units.
const PANEL_WIDTH := 228.0
## the width of the readout panel at the top left.
const HUD_WIDTH := 164.0
## the font size of the panel rows.
const PANEL_FONT := 7
## the font size of panel titles.
const TITLE_FONT := 8
## the font size of the small readout text.
const STAT_FONT := 7
## the font size of the hint strip.
const HINT_FONT := 6
## the font size inside the file picker.
const DIALOG_FONT := 7
## the height of a tab, in studio units.
const TAB_HEIGHT := 16.0
## the height of a panel button.
const BUTTON_HEIGHT := 14.0
## the height of a value field.
const FIELD_HEIGHT := 16.0
## the height of a knob row.
const ROW_HEIGHT := 17.0
## the width of the label column in a row.
const LABEL_WIDTH := 36.0
## the clickable arrow strip at the right of a value field.
const ARROW_ZONE_WIDTH := 14.0
## how far one click on a value field's arrow moves the number.
const FIELD_STEP := 0.25

## the panel tabs, in the order they sit on the top edge.
const TAB_GROUPS := ["piece", "block", "model", "point"]

## the point kinds in the order the dropdown shows them.
const POINT_KINDS := [
	"section trigger", "regulation gate", "checkpoint", "wind volume",
	"hazard volume", "filament anchor", "parcel", "spawn", "split marker",
]

var _camera: Camera3D
var _world: Node3D
var _scene_path := DEFAULT_SCENE
var _selected: Node3D
var _gizmo: MeshInstance3D
var _markers_root: Node3D
var _marker_mesh: SphereMesh
var _marker_material: StandardMaterial3D
var _yaw := 0.0
var _pitch := -0.15
var _looking := false
var _last_pick := Vector3(0.0, 1.0, 0.0)
var _theme: Theme
var _status: Label
var _selected_label: Label
var _piece_label: Label
var _scene_label: Label
var _hud_title: Label
var _hud_stats: Label
var _transform_edits := {}
var _block_shape_opt: OptionButton
var _block_size_edits := []
var _block_pos_edits := []
var _kind_opt: OptionButton
var _id_edit: LineEdit
var _file_dialog: FileDialog
var _dialog_action := ""
var _counter := 0
var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := "piece"


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_camera()
	_build_environment()
	_build_gizmo()
	var args := OS.get_cmdline_user_args()
	var first_scene := DEFAULT_SCENE
	if args.size() > 0 and ResourceLoader.exists(args[0]):
		first_scene = args[0]
	_build_markers()
	_load_scene(first_scene)
	_build_file_dialog()
	_build_ui()
	if _file_dialog != null and _theme != null:
		_file_dialog.theme = _build_dialog_theme()
	_update_selection_ui()
	_set_status("editing " + _scene_path.get_file())


## the free-flying editor camera.
func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "EditorCamera"
	_camera.current = true
	_camera.fov = 70.0
	_camera.far = 500.0
	add_child(_camera)
	_camera.global_position = Vector3(0.0, 6.0, 28.0)
	_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)


## the editor's sun and ambient light, so the room is lit like it is in play.
##
## the section scenes carry no light or environment of their own; the first
## person view adds them. the editor needs its own copies, and they sit on the
## editor node so they never end up in the saved scene.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "EditorSun"
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	var environment := load("res://assets/environments/section_light.tres") as Environment
	if environment == null:
		return
	var world_environment := WorldEnvironment.new()
	world_environment.name = "EditorEnvironment"
	world_environment.environment = environment
	add_child(world_environment)


## the box that highlights the selected piece.
func _build_gizmo() -> void:
	_gizmo = MeshInstance3D.new()
	_gizmo.name = "SelectionGizmo"
	_gizmo.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.25, 1.0, 0.45, 0.22)
	_gizmo.material_override = material
	_gizmo.visible = false
	add_child(_gizmo)


## the editor-only spheres that show where the section points sit.
##
## kit points are plain nodes with no mesh, which is right for the saved scene
## and impossible to click otherwise. the markers are children of the editor,
## not of the edited room, so they never end up in the saved scene.
func _build_markers() -> void:
	_markers_root = Node3D.new()
	_markers_root.name = "PointMarkers"
	add_child(_markers_root)
	_marker_mesh = SphereMesh.new()
	_marker_mesh.radius = 0.22
	_marker_mesh.height = 0.44
	_marker_material = StandardMaterial3D.new()
	_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_material.albedo_color = Color(1.0, 0.78, 0.2)


## rebuilds the editor markers for the points in the edited room.
func _refresh_point_markers() -> void:
	if _markers_root == null:
		return
	for marker in _markers_root.get_children():
		_markers_root.remove_child(marker)
		marker.queue_free()
	if _world == null:
		return
	for child in _world.get_children():
		if not (child is KitPoint):
			continue
		var node := child as KitPoint
		var marker := MeshInstance3D.new()
		marker.mesh = _marker_mesh
		marker.material_override = _marker_material
		marker.position = node.global_position
		marker.scale = Vector3.ONE * 1.8 if node == _selected else Vector3.ONE
		_markers_root.add_child(marker)


## the file picker used for model import and texture overrides.
func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = false
	var home := OS.get_environment("HOME")
	_file_dialog.current_dir = home if not home.is_empty() \
		else ProjectSettings.globalize_path("res://")
	add_child(_file_dialog)
	_file_dialog.file_selected.connect(_on_file_selected)


## loads a section scene into the editor.
func _load_scene(path: String) -> void:
	var packed: PackedScene = load(path)
	if packed == null:
		return
	if _world != null:
		_world.queue_free()
		_world = null
	_selected = null
	_world = packed.instantiate() as Node3D
	add_child(_world)
	_scene_path = path
	_select(null)
	if _scene_label != null:
		_scene_label.text = path.get_file()
	_set_status("editing " + path.get_file())


## the studio-style layer: readout top left, hint strip along the bottom and
## the tabbed panel on the right.
func _build_ui() -> void:
	_theme = StudioTheme.build()
	var layer := CanvasLayer.new()
	layer.name = "MapUI"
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


## the top left readout: the editor tab, the scene name, the selected piece and
## how many pieces the room holds.
func _build_readout(root: Control) -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(3.0, 3.0)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)

	var tab := Label.new()
	tab.text = "MAP"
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

	_hud_title = _label(_scene_path.get_file(), TITLE_FONT)
	column.add_child(_hud_title)
	_selected_label = _label("selected: none", STAT_FONT)
	column.add_child(_selected_label)
	_hud_stats = _label("", STAT_FONT)
	column.add_child(_hud_stats)


## the hint strip along the bottom edge, matching the studio's.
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
		"LMB pick   RMB look   WASD QE fly   Shift fast   type or use arrows",
		HINT_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_panel.add_child(hint)


## the tabbed panel on the right side of the screen.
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
	panel.name = "EditorPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label("map editor", TITLE_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	_scene_label = _label(_scene_path.get_file(), STAT_FONT)
	_scene_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_scene_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_scene_label)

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

	_build_piece_group(_group_rows["piece"] as VBoxContainer)
	_build_block_group(_group_rows["block"] as VBoxContainer)
	_build_model_group(_group_rows["model"] as VBoxContainer)
	_build_point_group(_group_rows["point"] as VBoxContainer)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	column.add_child(buttons)
	var save_button := _button("save")
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_button.pressed.connect(_save_scene)
	buttons.add_child(save_button)
	var export_button := _button("export")
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.pressed.connect(_export_json)
	buttons.add_child(export_button)

	_status = _label("", STAT_FONT)
	_status.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	column.add_child(_status)


## the selected piece tab: its transform, apply and delete.
func _build_piece_group(col: VBoxContainer) -> void:
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 2)
	top_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	col.add_child(top_row)
	top_row.add_child(_row_label("piece"))
	_piece_label = _label("none", PANEL_FONT)
	_piece_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_piece_label.clip_text = true
	_piece_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(_piece_label)

	col.add_child(_labeled_row("pos",
		_make_triple(_transform_edits, "pos", 0.0, FIELD_STEP)))
	col.add_child(_labeled_row("size",
		_make_triple(_transform_edits, "size", 1.0, FIELD_STEP)))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	col.add_child(buttons)
	var apply_button := _button("apply")
	apply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_button.pressed.connect(_apply_transform)
	buttons.add_child(apply_button)
	var delete_button := _button("delete")
	delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete_button.pressed.connect(_delete_selected)
	buttons.add_child(delete_button)


## the block tab: pick a shape and drop a new box in the room.
func _build_block_group(col: VBoxContainer) -> void:
	_block_shape_opt = _make_option(["floor", "wall", "platform", "ramp"])
	_block_shape_opt.selected = 2
	col.add_child(_labeled_row("shape", _block_shape_opt))
	col.add_child(_labeled_row("size",
		_make_list_triple(_block_size_edits, [4.0, 0.5, 4.0], FIELD_STEP)))
	col.add_child(_labeled_row("pos",
		_make_list_triple(_block_pos_edits, [0.0, 2.0, 0.0], FIELD_STEP)))
	col.add_child(_button("add block", _add_block))


## the model tab: import a model and override a texture.
func _build_model_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("glb, gltf or obj; their textures come along"))
	col.add_child(_button("import model...", _open_import_dialog))
	col.add_child(_note_label("put a new texture on the selected block or model"))
	col.add_child(_button("set texture...", _open_texture_dialog))


## the point tab: add a trigger or any other section point.
func _build_point_group(col: VBoxContainer) -> void:
	_kind_opt = _make_option(POINT_KINDS)
	_kind_opt.selected = 2  # checkpoint: safe to add more than once
	col.add_child(_labeled_row("kind", _kind_opt))
	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 2)
	id_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	col.add_child(id_row)
	id_row.add_child(_row_label("id"))
	_id_edit = _add_field(id_row, "", 0.0)
	col.add_child(_button("add point", _add_point))
	col.add_child(_note_label("drops at the last picked spot"))


## switches the panel to one tab.
func _on_group_tab(group_name: String) -> void:
	_active_group = group_name
	for name in _group_rows.keys():
		(_group_rows[name] as Control).visible = str(name) == group_name
	var tab: Button = _group_tabs.get(group_name)
	if tab != null:
		tab.button_pressed = true


## a small panel label in the studio's white.
func _label(text: String, font_size: int = PANEL_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## the fixed-width name column at the start of a row.
func _row_label(text: String) -> Label:
	var label := _label(text, PANEL_FONT)
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


## a small grey note inside a tab.
func _note_label(text: String) -> Label:
	var label := _label(text, STAT_FONT)
	label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0.0, 0.0)
	return label


## a row with a name column and one control that fills the rest.
func _labeled_row(text: String, content: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(text))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	return row


## a small panel button, wired to a callback when one is given.
func _button(text: String, callback: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", PANEL_FONT)
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


## a dropdown in the studio's button style.
func _make_option(items: Array) -> OptionButton:
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", PANEL_FONT)
	for item in items:
		option.add_item(str(item))
	return option


## adds one of the studio's inset value fields to a container and returns its
## text box. the field shows the kit's up and down arrows; clicking them steps
## the number by `step`. a step of zero leaves the arrows inert.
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
	edit.editable = true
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


## steps a numeric field when its arrow strip is clicked or the wheel turns.
func _on_field_gui_input(event: InputEvent, edit: LineEdit, step: float,
		field: Control) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or step <= 0.0:
		return
	var direction := 0.0
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		direction = 1.0
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		direction = -1.0
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if button.position.x < field.size.x - ARROW_ZONE_WIDTH:
			return
		direction = 1.0 if button.position.y < field.size.y * 0.5 else -1.0
	else:
		return
	var value := _parse_edit(edit, 0.0) + step * direction
	edit.text = "%.2f" % value
	field.accept_event()


## three value fields stored under `<prefix>_x`, `<prefix>_y`, `<prefix>_z`.
func _make_triple(store: Dictionary, prefix: String, value: float,
		step: float = FIELD_STEP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for axis in ["x", "y", "z"]:
		var edit := _add_field(row, "%.2f" % value, step)
		store["%s_%s" % [prefix, axis]] = edit
	return row


## three value fields in a list, with the given starting numbers.
func _make_list_triple(store: Array, defaults: Array,
		step: float = FIELD_STEP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 3:
		store.append(_add_field(row, "%.2f" % float(defaults[i]), step))
	return row


## reads a number out of a text field, or the fallback when it is not one.
func _parse_edit(edit: LineEdit, fallback: float) -> float:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if not text.is_valid_float():
		return fallback
	return float(text)


## reads a number out of a list text field, or the fallback.
func _parse_list_edit(store: Array, index: int, fallback: float) -> float:
	if index < 0 or index >= store.size():
		return fallback
	return _parse_edit(store[index] as LineEdit, fallback)


## shows the selected piece's name and transform in the readout and panel, and
## refreshes the room counts and the scene name.
func _update_selection_ui() -> void:
	var selected_name := "none"
	if _selected != null:
		selected_name = str(_selected.name)
	if _selected_label != null:
		_selected_label.text = "selected: %s" % selected_name
	if _piece_label != null:
		_piece_label.text = selected_name
	if _scene_label != null:
		_scene_label.text = _scene_path.get_file()
	if _hud_title != null:
		_hud_title.text = _scene_path.get_file()
	if _hud_stats != null:
		var blocks := 0
		var props := 0
		var points := 0
		if _world != null:
			for child in _world.get_children():
				if child is KitBlock:
					blocks += 1
				elif child is KitProp:
					props += 1
				elif child is KitPoint:
					points += 1
		_hud_stats.text = "%d blocks  %d models  %d points" % [blocks, props, points]
	var pos := Vector3.ZERO
	var size := Vector3.ZERO
	if _selected != null:
		pos = _selected.global_position
		if _selected is KitBlock:
			var block: KitBlock = _selected as KitBlock
			size = block.size
		elif _selected is KitProp:
			var prop: KitProp = _selected as KitProp
			size = prop.collision_size
	var axes := ["x", "y", "z"]
	for i in 3:
		var axis: String = axes[i]
		var pos_edit: LineEdit = _transform_edits.get("pos_" + axis)
		var size_edit: LineEdit = _transform_edits.get("size_" + axis)
		if pos_edit != null:
			pos_edit.text = ("%.2f" % pos[i]) if _selected != null else ""
		if size_edit != null:
			size_edit.text = ("%.2f" % size[i]) if _selected != null else ""


## puts a message in the panel status line.
func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.tooltip_text = message


## selects a piece, or clears the selection when given null.
func _select(node: Node3D) -> void:
	_selected = node
	if _gizmo != null:
		_gizmo.visible = node != null
	_update_selection_ui()
	_refresh_point_markers()


## keeps the highlight box around the selected piece.
func _update_gizmo() -> void:
	if _gizmo == null:
		return
	if _selected == null or not is_instance_valid(_selected):
		_gizmo.visible = false
		return
	_gizmo.visible = true
	var size := Vector3(0.5, 0.5, 0.5)
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		size = block.size
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		size = prop.collision_size.max(Vector3(0.5, 0.5, 0.5))
	_gizmo.global_position = _selected.global_position
	_gizmo.scale = size * 1.04


## a fresh node name inside the edited scene.
func _unique_name(prefix: String) -> String:
	if _world == null:
		return prefix
	_counter += 1
	var candidate := "%s_%03d" % [prefix, _counter]
	while _world.get_node_or_null(candidate) != null:
		_counter += 1
		candidate = "%s_%03d" % [prefix, _counter]
	return candidate


## copies a file into a project folder and returns its res:// path.
func _copy_into_dir(source: String, target_dir: String) -> String:
	return _copy_relative(source, target_dir, source.get_file())


## turns a relative path from a model file into one that stays inside the
## target folder. a path that tries to climb out is flattened to its file name.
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


## copies a source file to `target_dir/rel`, making the folders along the way.
##
## returns the res:// path of the copy, or an empty string when the copy fails.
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
	if FileAccess.file_exists(abs_target):
		DirAccess.remove_absolute(abs_target)
	var err := DirAccess.copy_absolute(abs_source, abs_target)
	if err != OK:
		return ""
	return target


## writes the current transform fields onto the selected piece.
func _apply_transform() -> void:
	if _selected == null:
		_set_status("select a piece first")
		return
	var pos := Vector3(
		_parse_edit(_transform_edits.get("pos_x") as LineEdit, 0.0),
		_parse_edit(_transform_edits.get("pos_y") as LineEdit, 0.0),
		_parse_edit(_transform_edits.get("pos_z") as LineEdit, 0.0))
	_selected.global_position = pos
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		block.size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 1.0), 0.05))
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		prop.collision_size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 1.0), 0.05))
	_update_selection_ui()
	_refresh_point_markers()
	_set_status("applied transform")


## deletes the selected piece from the edited scene.
func _delete_selected() -> void:
	if _selected == null:
		_set_status("select a piece first")
		return
	if _selected == _world:
		return
	var parent := _selected.get_parent()
	if parent != null:
		parent.remove_child(_selected)
		_selected.queue_free()
	_select(null)
	_set_status("deleted")


## adds a kit block from the panel numbers.
func _add_block() -> void:
	if _world == null:
		return
	var block := KitBlock.new()
	block.name = _unique_name("Block")
	block.set("shape", _block_shape_opt.selected)
	block.size = Vector3(
		maxf(_parse_list_edit(_block_size_edits, 0, 4.0), 0.05),
		maxf(_parse_list_edit(_block_size_edits, 1, 0.5), 0.05),
		maxf(_parse_list_edit(_block_size_edits, 2, 4.0), 0.05))
	block.position = Vector3(
		_parse_list_edit(_block_pos_edits, 0, 0.0),
		_parse_list_edit(_block_pos_edits, 1, 2.0),
		_parse_list_edit(_block_pos_edits, 2, 0.0))
	_world.add_child(block)
	block.owner = _world
	_select(block)
	_set_status("added " + str(block.name))


## adds a point or trigger at the last picked spot.
func _add_point() -> void:
	if _world == null:
		return
	var point := KitPoint.new()
	point.name = _unique_name("Point")
	point.set("kind", _kind_opt.selected)
	var point_id := _id_edit.text.strip_edges()
	if point_id.is_empty():
		_counter += 1
		point_id = "point_%02d" % _counter
	point.set("point_id", point_id)
	point.position = _last_pick
	_world.add_child(point)
	point.owner = _world
	_select(point)
	_set_status("added point %s at %s" % [
		point_id, str(point.position.snapped(Vector3(0.1, 0.1, 0.1))),
	])


## builds the file picker's theme: the engine's normal dialog styling, scaled
## down to the studio's text size and wearing the same Verdana face as the
## panels.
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


## opens the file picker for a model.
func _open_import_dialog() -> void:
	_open_dialog("model", "import model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## opens the file picker for a texture.
func _open_texture_dialog() -> void:
	if _selected == null:
		_set_status("select a block or model first")
		return
	_open_dialog("texture", "set texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## pops the file picker for one action.
func _open_dialog(action: String, title: String, filters: PackedStringArray) -> void:
	if _file_dialog == null:
		return
	_dialog_action = action
	_file_dialog.title = title
	_file_dialog.filters = filters
	_file_dialog.popup_centered_ratio(0.8)


## the file picker answered.
func _on_file_selected(path: String) -> void:
	if _dialog_action == "model":
		_import_model_file(path)
	elif _dialog_action == "texture":
		_apply_texture_file(path)


## copies a model, and whatever it points at, into the project and puts it in
## the room.
##
## glb keeps its textures inside the file. gltf and obj keep them in sibling
## files, so those files are copied too, with their folders, and the copied
## model still finds them.
func _import_model_file(source: String) -> void:
	if _world == null:
		return
	var ext := source.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("model must be .glb, .gltf or .obj")
		return
	var dest := _copy_into_dir(source, "res://assets/models")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	if ext == "obj":
		_copy_obj_companions(source)
	elif ext == "gltf":
		_copy_gltf_companions(source)
	var prop := KitProp.new()
	prop.name = _unique_name("Model")
	prop.set("model_path", dest)
	prop.position = _last_pick
	_world.add_child(prop)
	prop.owner = _world
	_select(prop)
	var model: Node = null
	if prop.get_child_count(true) > 0:
		model = prop.get_child(0, true)
	if model == null:
		_set_status("imported %s, but no model could be read from it" % dest.get_file())
		return
	_set_status("imported " + dest.get_file())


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


## copies a texture into the project and puts it on the selected piece.
func _apply_texture_file(source: String) -> void:
	if _selected == null:
		_set_status("select a block or model first")
		return
	var ext := source.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("texture must be .jpg, .png or .webp")
		return
	if not (_selected is KitBlock) and not (_selected is KitProp):
		_set_status("only blocks and models take a texture")
		return
	var dest := _copy_into_dir(source, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		block.texture_path = dest
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		prop.texture_path = dest
	_set_status("texture " + dest.get_file())


## saves the edited scene back to disk.
func _save_scene() -> void:
	if _world == null:
		return
	var packed := PackedScene.new()
	var err := packed.pack(_world)
	if err != OK:
		_set_status("could not pack the scene")
		return
	var save_err := ResourceSaver.save(packed, _scene_path)
	if save_err != OK:
		_set_status("could not save " + _scene_path)
		return
	_set_status("saved " + _scene_path.get_file())


## saves the scene and writes the section data beside it.
func _export_json() -> void:
	if _world == null:
		return
	_save_scene()
	var exporter := Exporter.new()
	if exporter.write(_scene_path):
		_set_status("exported " + Exporter.output_path(_scene_path).get_file())
		return
	var problem := "export failed"
	if exporter.problems.size() > 0:
		problem = str(exporter.problems[0])
	_set_status(problem)


## casts a ray from the mouse and selects the piece it hits.
##
## kit points have no collision body, so a point near the click wins when there
## is no solid piece in front of it. the hit point becomes where the next block,
## model or point is dropped.
func _pick() -> void:
	if _camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	if _viewport_rect().has_point(mouse):
		_pick_at(mouse)
		return
	var center := get_viewport().get_visible_rect().size * 0.5
	_pick_at(center)


## the part of the viewport the panel does not cover.
func _viewport_rect() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	return Rect2(Vector2.ZERO, Vector2(maxf(size.x - PANEL_WIDTH, 1.0), size.y))


## selects whatever is under a screen position.
func _pick_at(screen_pos: Vector2) -> void:
	var from := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 500.0)
	query.collision_mask = 1
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	var hit_distance := 1e9
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		_last_pick = hit_pos
		hit_distance = from.distance_to(hit_pos)
		var collider: Node = hit["collider"] as Node
		var node := collider
		while node != null:
			if node is KitBlock or node is KitProp:
				_select(node as Node3D)
				_set_status("selected " + str(node.name))
				return
			if node == _world:
				break
			node = node.get_parent()

	# no solid piece in front: try the editor's point markers.
	var nearest: KitPoint = null
	var nearest_px := 12.0
	if _world != null:
		for child in _world.get_children():
			if not (child is KitPoint):
				continue
			var point := child as KitPoint
			if _camera.is_position_behind(point.global_position):
				continue
			var point_ray_distance := from.distance_to(point.global_position)
			if point_ray_distance > hit_distance + 0.5:
				continue
			var on_screen := _camera.unproject_position(point.global_position)
			var px := on_screen.distance_to(screen_pos)
			if px < nearest_px:
				nearest_px = px
				nearest = point
	if nearest != null:
		_last_pick = nearest.global_position
		_select(nearest)
		_set_status("selected " + str(nearest.name))
		return
	if hit.is_empty():
		_set_status("nothing under the mouse")
	else:
		_set_status("that is not a piece")


func _process(delta: float) -> void:
	if _camera == null:
		return
	# typing in a panel field must not fly the camera around.
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		_update_gizmo()
		return
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		move.z += 1.0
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
	_update_gizmo()


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_looking = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking \
				else Input.MOUSE_MODE_VISIBLE
		elif button.button_index == MOUSE_BUTTON_LEFT and not button.pressed \
				and not _looking:
			get_viewport().gui_release_focus()
			_pick()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _looking and _camera != null:
		_yaw = wrapf(_yaw - motion.relative.x * 0.003, -PI, PI)
		_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.4, 1.4)
		_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)
