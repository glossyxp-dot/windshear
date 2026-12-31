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
## the startup card shown by every WindShear tool: the logo on solid black with
## small white triangles spinning around it. it stays until Space is pressed.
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


## small white triangles orbiting the logo.
class Spinner extends Control:
	var time := 0.0
	var radius := 100.0

	func _process(delta: float) -> void:
		time += delta
		queue_redraw()

	func _draw() -> void:
		var mid := size * 0.5
		var count := 8
		var spin := time * 0.7
		for i in count:
			var angle := spin + float(i) * TAU / float(count)
			var radial := Vector2(cos(angle), sin(angle))
			var tangent := Vector2(-sin(angle), cos(angle))
			var pos := mid + radial * radius
			var tip := pos + radial * 5.0
			var p1 := pos - radial * 2.0 + tangent * 3.4
			var p2 := pos - radial * 2.0 - tangent * 3.4
			var alpha := 0.55 + 0.45 * (0.5 + 0.5 * sin(time * 2.2 + float(i) * 0.8))
			var col := Color(1.0, 1.0, 1.0, alpha)
			draw_polygon(PackedVector2Array([tip, p1, p2]),
				PackedColorArray([col, col, col]))

var _card: Control
var _elapsed := 0.0
var _time := 0.0
var _dismissed := false
var _logo: Control
var _title: Label
var _licence: Label
var _accent: ColorRect
var _spinner: Spinner


func _ready() -> void:
	layer = 1000
	_card = Control.new()
	_card.name = "SplashCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

	var background := ColorRect.new()
	background.name = "Backdrop"
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(background)

	_spinner = Spinner.new()
	_spinner.name = "Orbit"
	_spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spinner.anchor_left = 0.5
	_spinner.anchor_top = 0.5
	_spinner.anchor_right = 0.5
	_spinner.anchor_bottom = 0.5
	_spinner.offset_left = -120.0
	_spinner.offset_top = -134.0
	_spinner.offset_right = 120.0
	_spinner.offset_bottom = 106.0
	_card.add_child(_spinner)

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
