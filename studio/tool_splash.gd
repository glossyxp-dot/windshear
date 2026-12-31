# WindShear — the tool startup splash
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
## the startup card shown by every WindShear tool: the skeuomorphic logo on a
## black field with a cool blue glow and drifting sparks. the logo breathes,
## floats and carries the compass arrows of the icon. it stays until Space is
## pressed.
extends CanvasLayer

## how long the fade out takes after Space.
const FADE_TIME := 0.25

## draws the logo inside its box without ever stretching it, with a glossy
## highlight that sweeps across the chrome.
class LogoRect extends Control:
	var texture: Texture2D = null
	var sweep := 0.0:
		set(value):
			sweep = value
			queue_redraw()

	func _draw() -> void:
		if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
			return
		var tex_size := texture.get_size()
		var fit := minf(size.x / tex_size.x, size.y / tex_size.y)
		var draw_size := tex_size * fit
		var at := (size - draw_size) * 0.5
		draw_texture_rect(texture, Rect2(at, draw_size), false)
		if sweep > 0.0:
			var band := draw_size.x * 0.4
			var x := at.x + (draw_size.x + band) * sweep - band
			var points := PackedVector2Array([
				Vector2(x, at.y),
				Vector2(x + band * 0.45, at.y),
				Vector2(x + band * 0.1, at.y + draw_size.y),
				Vector2(x - band * 0.35, at.y + draw_size.y),
			])
			draw_polygon(points, PackedColorArray([
				Color(1.0, 1.0, 1.0, 0.20), Color(1.0, 1.0, 1.0, 0.20),
				Color(1.0, 1.0, 1.0, 0.02), Color(1.0, 1.0, 1.0, 0.02),
			]))
			for i in 2:
				var line_y := at.y + draw_size.y * (0.62 + 0.16 * i)
				draw_line(Vector2(at.x, line_y),
					Vector2(at.x + draw_size.x, line_y),
					Color(1.0, 1.0, 1.0, 0.06), 1.0)


## the black field with a blue glow, chrome rings and drifting sparks.
class GlowField extends Control:
	var time := 0.0

	func _process(delta: float) -> void:
		time += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0))
		var mid := size * Vector2(0.5, 0.5)
		for step in 6:
			var radius := size.y * (0.16 + 0.10 * step)
			var alpha := 0.055 * (1.0 - float(step) / 6.0)
			draw_circle(mid, radius, Color(0.18, 0.45, 0.95, alpha))
		for i in 4:
			draw_arc(mid, size.y * (0.28 + 0.09 * i), 0.0, TAU, 96,
				Color(0.65, 0.78, 1.0, 0.05), 1.0)
		for i in 46:
			var fx := float((i * 7919 + 13) % 1000) / 1000.0
			var fy := float((i * 104729 + 7) % 1000) / 1000.0
			var speed := 0.012 + float(i % 6) * 0.006
			var yy := fposmod(fy - time * speed, 1.0)
			var xx := fx * size.x + sin(time * 0.5 + i * 1.7) * 14.0
			var r := 0.8 + float(i % 3) * 0.6
			var pulse := 0.5 + 0.5 * sin(time * 1.4 + i * 0.9)
			draw_circle(Vector2(xx, yy * size.y), r,
				Color(0.72, 0.84, 1.0, 0.04 + 0.09 * pulse))

var _card: Control
var _elapsed := 0.0
var _time := 0.0
var _dismissed := false
var _logo: Control
var _title: Label
var _licence: Label
var _accent: ColorRect
var _arrows: Array = []


func _ready() -> void:
	layer = 1000
	_card = Control.new()
	_card.name = "SplashCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	var background := GlowField.new()
	background.name = "Backdrop"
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
	logo.clip_contents = true
	logo.anchor_left = 0.5
	logo.anchor_top = 0.5
	logo.anchor_right = 0.5
	logo.anchor_bottom = 0.5
	logo.offset_left = -70.0
	logo.offset_top = -84.0
	logo.offset_right = 70.0
	logo.offset_bottom = 56.0
	_card.add_child(logo)
	_logo = logo

	# the four compass arrows of the icon, gently pulsing outward
	var arrow_specs := [
		["\u25b2", Vector2(0.0, -82.0)],
		["\u25bc", Vector2(0.0, 52.0)],
		["\u25c0", Vector2(-96.0, -8.0)],
		["\u25b6", Vector2(96.0, -8.0)],
	]
	for spec in arrow_specs:
		var arrow := Label.new()
		arrow.text = spec[0]
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.add_theme_font_size_override("font_size", 10)
		arrow.add_theme_color_override("font_color", Color(0.74, 0.82, 0.95))
		arrow.anchor_left = 0.5
		arrow.anchor_top = 0.5
		arrow.anchor_right = 0.5
		arrow.anchor_bottom = 0.5
		arrow.offset_left = spec[1].x - 8.0
		arrow.offset_right = spec[1].x + 8.0
		arrow.offset_top = spec[1].y - 8.0
		arrow.offset_bottom = spec[1].y + 8.0
		arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card.add_child(arrow)
		_arrows.append(arrow)

	var accent := ColorRect.new()
	accent.color = Color(0.82, 0.88, 0.98)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent.anchor_left = 0.5
	accent.anchor_right = 0.5
	accent.anchor_top = 0.5
	accent.anchor_bottom = 0.5
	accent.offset_left = -84.0
	accent.offset_right = 84.0
	accent.offset_top = 42.0
	accent.offset_bottom = 43.0
	_card.add_child(accent)
	_accent = accent

	var title := Label.new()
	title.text = "WINDSHEAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.22))
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 1)
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.anchor_top = 0.5
	title.anchor_bottom = 0.5
	title.offset_top = 48.0
	title.offset_bottom = 66.0
	_card.add_child(title)
	_title = title

	var licence := Label.new()
	licence.text = "code: GPL-2.0-or-later   art & textures: mostly CC0 1.0"
	licence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	licence.mouse_filter = Control.MOUSE_FILTER_IGNORE
	licence.add_theme_font_size_override("font_size", 5)
	licence.add_theme_color_override("font_color", Color(0.62, 0.7, 0.82))
	licence.anchor_left = 0.0
	licence.anchor_right = 1.0
	licence.anchor_top = 1.0
	licence.anchor_bottom = 1.0
	licence.offset_top = -13.0
	licence.offset_bottom = -3.0
	_card.add_child(licence)
	_licence = licence


func _input(event: InputEvent) -> void:
	if _dismissed:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo \
			and key.physical_keycode == KEY_SPACE:
		_dismissed = true
		_elapsed = 0.0
		get_viewport().set_input_as_handled()


func _animate(delta: float) -> void:
	var intro := clampf(_time / 0.8, 0.0, 1.0)
	var eased := intro * intro * (3.0 - 2.0 * intro)
	if _logo != null:
		_logo.pivot_offset = _logo.size * 0.5
		var bob := sin(_time * 1.3) * 3.0
		var rise := (1.0 - eased) * 14.0
		_logo.offset_top = -84.0 + bob + rise
		_logo.offset_bottom = 56.0 + bob + rise
		var breath := 1.0 + sin(_time * 1.3) * 0.02
		_logo.scale = Vector2(breath, breath) * (0.94 + 0.06 * eased)
		_logo.sweep = fposmod(_time / 3.2, 1.0)
	if _accent != null:
		_accent.modulate = Color(1.0, 1.0, 1.0, 0.35 + 0.4 * (0.5 + 0.5 * sin(_time * 2.0)))
	for i in _arrows.size():
		var arrow: Control = _arrows[i]
		var pulse := 0.5 + 0.5 * sin(_time * 1.6 + i * 1.5)
		arrow.modulate = Color(1.0, 1.0, 1.0, (0.35 + 0.5 * pulse) * eased)
	if _title != null:
		_title.modulate.a = eased
	if _licence != null:
		var lf := clampf((_time - 0.25) / 0.6, 0.0, 1.0)
		_licence.modulate.a = lf * 0.9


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
	_animate(delta)
