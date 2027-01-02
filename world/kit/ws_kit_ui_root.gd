# WindShear — the runtime that draws a map's interface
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
## the play tool adds this node when a map starts. it reads every UI element
## marker in the map, builds the real on-screen label, button, panel or image
## for each, keeps their labels and visibility in step with the shared game
## state, and fires a button's signal into the same bus the behaviors listen
## on. the interface is therefore wired into the logic with no extra system:
## a menu button, a HUD counter and a save slot all speak the same signals.
extends Node
class_name WSKitUIRoot

## the layer the interface draws on, above the 3D world.
const LAYER := 64
## the group behaviors join, so a button can wake logic with a signal.
const BEHAVIOR_GROUP := "ws_behavior"
## the world metadata key the shared game state lives under.
const STATE_KEY := "ws_game_state"
## how often the element list is rescanned, in seconds.
const RESCAN_INTERVAL := 0.5

var _layer: CanvasLayer
var _controls: Dictionary = {}
var _rescan := 0.0
var _last_viewport := Vector2.ZERO


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "UIRoot"
	_layer.layer = LAYER
	add_child(_layer)
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta("ws_behaviors_live"):
		return
	_rescan += delta
	if _rescan >= RESCAN_INTERVAL or _controls.is_empty():
		_rescan = 0.0
		_rebuild()
	_update()


## rebuilds the on-screen controls from the element markers in the map.
func _rebuild() -> void:
	if _layer == null:
		return
	for existing in _controls.values():
		var control := existing as Control
		if control != null and is_instance_valid(control):
			control.queue_free()
	_controls.clear()
	var scene := _scene()
	if scene == null:
		return
	for raw in scene.find_children("*", "WSKitUIElement", true, false):
		var element := raw as WSKitUIElement
		if element == null:
			continue
		var control := _build_control(element)
		if control == null:
			continue
		_layer.add_child(control)
		_controls[element.get_instance_id()] = control


## builds the one control an element describes.
func _build_control(element: WSKitUIElement) -> Control:
	var control: Control = null
	match element.kind:
		WSKitUIElement.Kind.LABEL:
			var label := Label.new()
			label.text = element.text
			label.horizontal_alignment = _alignment(element.align)
			label.add_theme_font_size_override("font_size", element.font_size)
			label.add_theme_color_override("font_color", element.color)
			control = label
		WSKitUIElement.Kind.BUTTON:
			var button := Button.new()
			button.text = element.text
			button.add_theme_font_size_override("font_size", element.font_size)
			button.pressed.connect(_on_button_pressed.bind(element))
			control = button
		WSKitUIElement.Kind.PANEL:
			var panel := Panel.new()
			control = panel
		WSKitUIElement.Kind.IMAGE:
			var image := TextureRect.new()
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			if not element.texture_path.is_empty():
				image.texture = _load_texture(element.texture_path)
			control = image
	if control == null:
		return null
	control.name = "UI_" + str(element.get_instance_id())
	control.visible = element.wants_visible(_state())
	_place(control, element)
	return control


## positions one control from its element's fractional rectangle.
func _place(control: Control, element: WSKitUIElement) -> void:
	var viewport := _viewport_size()
	var rect := element.rect()
	control.position = Vector2(rect.position.x * viewport.x,
		rect.position.y * viewport.y)
	control.size = Vector2(rect.size.x * viewport.x, rect.size.y * viewport.y)


## keeps labels, visibility and size in step with the game state and screen.
func _update() -> void:
	var viewport := _viewport_size()
	var resized := viewport != _last_viewport
	_last_viewport = viewport
	var state := _state()
	for key in _controls.keys():
		var control: Control = _controls[key]
		if control == null or not is_instance_valid(control):
			continue
		var element := instance_from_id(key) as WSKitUIElement
		if element == null:
			continue
		control.visible = element.wants_visible(state)
		if control is Label:
			var label := control as Label
			var shown := element.display_text(state)
			if label.text != shown:
				label.text = shown
		if resized:
			_place(control, element)


## a button was pressed: fire its signal into the behavior bus.
func _on_button_pressed(element: WSKitUIElement) -> void:
	if element.signal_out.is_empty():
		return
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(BEHAVIOR_GROUP, "receive_signal", element.signal_out)


## the horizontal alignment a control uses for an element's alignment.
func _alignment(align: int) -> int:
	match align:
		WSKitUIElement.Align.CENTER:
			return HORIZONTAL_ALIGNMENT_CENTER
		WSKitUIElement.Align.RIGHT:
			return HORIZONTAL_ALIGNMENT_RIGHT
		_:
			return HORIZONTAL_ALIGNMENT_LEFT


## the running scene, where the element markers and game state live.
func _scene() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.current_scene


## the shared game-state dictionary.
func _state() -> Dictionary:
	var scene := _scene()
	if scene != null:
		var live: Variant = scene.get_meta(STATE_KEY)
		if live is Dictionary:
			return live as Dictionary
	return {}


## the current viewport size in pixels.
func _viewport_size() -> Vector2:
	var viewport := get_viewport()
	if viewport != null:
		return viewport.get_visible_rect().size
	return Vector2(480.0, 270.0)


## loads an image for an image element, or null when it cannot be read.
func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var resource := load(path)
		if resource is Texture2D:
			return resource as Texture2D
	return null
