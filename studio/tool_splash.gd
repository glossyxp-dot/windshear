# WindShear — the tool startup splash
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
## the startup card shown by every WindShear tool: the logo on black with a
## small licence line along the bottom. it stays until Space is pressed.
extends CanvasLayer

## how long the fade out takes after Space.
const FADE_TIME := 0.25

## draws the logo inside its box without ever stretching it.
class LogoRect extends Control:
	var texture: Texture2D = null

	func _draw() -> void:
		if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
			return
		var tex_size := texture.get_size()
		var fit := minf(size.x / tex_size.x, size.y / tex_size.y)
		var draw_size := tex_size * fit
		var at := (size - draw_size) * 0.5
		draw_texture_rect(texture, Rect2(at, draw_size), false)

var _card: Control
var _elapsed := 0.0
var _dismissed := false


func _ready() -> void:
	layer = 1000
	_card = Control.new()
	_card.name = "SplashCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	var background := ColorRect.new()
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(background)

	var logo := LogoRect.new()
	var texture: Texture2D = null
	if ResourceLoader.exists("res://assets/icon.png"):
		texture = load("res://assets/icon.png") as Texture2D
	if texture == null and ResourceLoader.exists("res://assets/icon.svg"):
		texture = load("res://assets/icon.svg") as Texture2D
	logo.texture = texture
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.anchor_left = 0.5
	logo.anchor_top = 0.5
	logo.anchor_right = 0.5
	logo.anchor_bottom = 0.5
	logo.offset_left = -70.0
	logo.offset_top = -84.0
	logo.offset_right = 70.0
	logo.offset_bottom = 56.0
	_card.add_child(logo)

	var title := Label.new()
	title.text = "WINDSHEAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.anchor_top = 0.5
	title.anchor_bottom = 0.5
	title.offset_top = 48.0
	title.offset_bottom = 66.0
	_card.add_child(title)

	var licence := Label.new()
	licence.text = "code: GPL-2.0-or-later   art & textures: mostly CC0 1.0"
	licence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	licence.mouse_filter = Control.MOUSE_FILTER_IGNORE
	licence.add_theme_font_size_override("font_size", 5)
	licence.add_theme_color_override("font_color", Color(0.72, 0.72, 0.72))
	licence.anchor_left = 0.0
	licence.anchor_right = 1.0
	licence.anchor_top = 1.0
	licence.anchor_bottom = 1.0
	licence.offset_top = -13.0
	licence.offset_bottom = -3.0
	_card.add_child(licence)


func _input(event: InputEvent) -> void:
	if _dismissed:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo \
			and key.physical_keycode == KEY_SPACE:
		_dismissed = true
		_elapsed = 0.0
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _dismissed:
		return
	_elapsed += delta
	var fade := 1.0 - clampf(_elapsed / FADE_TIME, 0.0, 1.0)
	if _card != null:
		_card.modulate = Color(1.0, 1.0, 1.0, fade)
	if fade <= 0.0:
		queue_free()
