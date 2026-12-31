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
## the startup overlay shown by every WindShear tool: a classic white box with
## a sky picture fading into white, the workspace name in bold italic and a
## small logo underneath. it stays until Space is pressed.
extends CanvasLayer

## how long the fade out takes after Space.
const FADE_TIME := 0.25

## the box size in screen pixels.
const BOX_SIZE := Vector2(600.0, 260.0)

## the white box with a drop shadow and a thin dark border.
class AboutBox extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2(4.0, 4.0), size), Color(0.0, 0.0, 0.0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.99, 0.97))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.16, 0.18), false, 1.0)
		# the classic little title bar strip along the top
		draw_rect(Rect2(Vector2(1.0, 1.0), Vector2(size.x - 2.0, 14.0)),
			Color(0.86, 0.87, 0.9))
		draw_line(Vector2(1.0, 15.0), Vector2(size.x - 1.0, 15.0),
			Color(0.55, 0.56, 0.6), 1.0)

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
	sky.position = Vector2(1.0, 15.0)
	sky.size = Vector2(320.0, BOX_SIZE.y - 16.0)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sky)

	# fade the sky into the white of the box
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([
		Color(0.99, 0.99, 0.97, 0.0),
		Color(0.99, 0.99, 0.97, 1.0),
	])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 128
	grad_tex.height = 4
	grad_tex.fill_from = Vector2(0.0, 0.0)
	grad_tex.fill_to = Vector2(0.6, 0.0)
	var fade := TextureRect.new()
	fade.name = "Fade"
	fade.texture = grad_tex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.position = Vector2(1.0, 15.0)
	fade.size = Vector2(BOX_SIZE.x - 2.0, BOX_SIZE.y - 16.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fade)

	# the title bar caption
	var caption := Label.new()
	caption.text = "About WindShear Workspace"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", 8)
	caption.add_theme_color_override("font_color", Color(0.12, 0.13, 0.16))
	caption.position = Vector2(8.0, 1.0)
	box.add_child(caption)

	# the bold italic workspace name
	var title := Label.new()
	title.text = "Windshear Workspace"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font", _bold_italic_font())
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.08, 0.1, 0.16))
	title.position = Vector2(338.0, 92.0)
	title.size = Vector2(250.0, 34.0)
	box.add_child(title)

	# a small WindShear logo under the text
	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = _load_texture("res://assets/icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(430.0, 136.0)
	logo.size = Vector2(56.0, 56.0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(logo)

	var hint := Label.new()
	hint.text = "press space"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 6)
	hint.add_theme_color_override("font_color", Color(0.45, 0.47, 0.52))
	hint.position = Vector2(510.0, 236.0)
	box.add_child(hint)


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var resource := load(path)
		if resource is Texture2D:
			return resource as Texture2D
	return null


func _bold_italic_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.24, 1.0), Vector2.ZERO)
	return font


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
