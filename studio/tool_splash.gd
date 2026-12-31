# WindShear — the tool startup overlay
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
# for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the startup overlay shown by every WindShear tool: a simple white box with
## a sky picture fading into white, the workspace name and a small logo
## underneath. it stays until Space is pressed.
extends CanvasLayer

## how long the fade out takes after Space.
const FADE_TIME := 0.25

## the box size in screen pixels.
const BOX_SIZE := Vector2(312.0, 168.0)

## the plain white box.
class AboutBox extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.99, 0.97))

var _card: Control
var _box: Control
var _elapsed := 0.0
var _time := 0.0
var _dismissed := false


func _ready() -> void:
	layer = 1000
	_card = Control.new()
	_card.name = "SplashCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(dim)

	var box := AboutBox.new()
	box.name = "About"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.anchor_left = 0.5
	box.anchor_top = 0.5
	box.anchor_right = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -BOX_SIZE.x * 0.5
	box.offset_top = -BOX_SIZE.y * 0.5
	box.offset_right = BOX_SIZE.x * 0.5
	box.offset_bottom = BOX_SIZE.y * 0.5
	_card.add_child(box)
	_box = box

	# the sky picture on the left side of the box
	var sky := TextureRect.new()
	sky.name = "Sky"
	sky.texture = _load_texture("res://assets/environments/sky_act0_day.png")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.position = Vector2.ZERO
	sky.size = Vector2(170.0, BOX_SIZE.y)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sky)

	# fade the sky into the white of the box
	var fade_shader := Shader.new()
	fade_shader.code = """
shader_type canvas_item;
uniform vec4 fade_color : source_color = vec4(0.99, 0.99, 0.97, 1.0);
uniform float fade_start = 0.10;
uniform float fade_end = 0.545;
void fragment() {
	float t = smoothstep(fade_start, fade_end, UV.x);
	COLOR = vec4(fade_color.rgb, t);
}
"""
	var fade_material := ShaderMaterial.new()
	fade_material.shader = fade_shader
	var fade := ColorRect.new()
	fade.name = "Fade"
	fade.material = fade_material
	fade.color = Color.WHITE
	fade.position = Vector2.ZERO
	fade.size = BOX_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fade)

	# the workspace name, in the classic Nimbus Mono PS terminal face
	var title := Label.new()
	title.text = "Windshear Workspace"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := FontVariation.new()
	title_font.base_font = _splash_font()
	title_font.spacing_glyph = 1
	title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.08, 0.1, 0.16))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	title.add_theme_constant_override("outline_size", 0)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.position = Vector2(150.0, 66.0)
	title.size = Vector2(158.0, 18.0)
	box.add_child(title)

	# a small WindShear logo under the text
	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = _load_texture("res://assets/icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(215.0, 92.0)
	logo.size = Vector2(28.0, 28.0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(logo)

	var hint := Label.new()
	hint.text = "press space"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_override("font", _splash_font())
	hint.add_theme_font_size_override("font_size", 6)
	hint.add_theme_color_override("font_color", Color(0.45, 0.47, 0.52))
	hint.position = Vector2(249.0, 146.0)
	box.add_child(hint)


func _splash_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Nimbus Mono PS", "Courier New", "Liberation Mono", "monospace",
	])
	font.allow_system_fallback = true
	return font


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var resource := load(path)
		if resource is Texture2D:
			return resource as Texture2D
	return null


func _input(event: InputEvent) -> void:
	if _dismissed:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo \
			and key.physical_keycode == KEY_SPACE:
		_dismissed = true
		_elapsed = 0.0
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_dismissed = true
		_elapsed = 0.0
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _dismissed:
		_elapsed += delta
		var fade := 1.0 - clampf(_elapsed / FADE_TIME, 0.0, 1.0)
		if _card != null:
			_card.modulate = Color(1.0, 1.0, 1.0, fade)
		if fade <= 0.0:
			queue_free()
		return
	_time += delta
	var appear := clampf(_time / 0.25, 0.0, 1.0)
	if _box != null:
		_box.modulate.a = appear
