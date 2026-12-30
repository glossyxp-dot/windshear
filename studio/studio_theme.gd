# WindShear — the studio UI theme, sliced straight from the UI reference kit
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
## the studio look comes from `studio/ui_reference.svg`, the reference kit.
##
## nothing here is redrawn by hand. the kit is read as it is, a component at a
## time is cut out of the SVG source, rendered, and wrapped as a nine patch or
## an icon. the panel, the inactive tab, the active tab with its green bar, the
## button, the checkbox, the progress bar, the slider track and fill, the steel
## knob and the spinbox field are the kit's own paths and gradients. the labels
## baked into the sheet are left behind; Godot draws the live text on top.
##
## the textures are built once when the studio opens. the SVG is the single
## source, so a change to the sheet changes the studio.
extends RefCounted

## the reference sheet that ships beside this script.
const REFERENCE_PATH := "res://studio/ui_reference.svg"
## the reference grid: 960 by 540. the studio buffer is half that.
const SHEET_VIEW := "viewBox=\"0.0 0.0 960.0 540.0\""
## supersampling: the sheet is rendered at four times the SVG unit.
const RENDER_SCALE := 4.0
## how much of an SVG unit becomes one buffer pixel.
const BUFFER_PER_UNIT := 0.5


## builds the theme the studio controls share.
static func build() -> Theme:
	var sheet := _read_sheet()
	var theme := Theme.new()
	theme.default_font_size = 8

	theme.set_color("font_color", "Label", Color.WHITE)
	theme.set_font_size("font_size", "Label", 8)

	# --- the pieces, cut from the kit --------------------------------
	# the panel frame, without the controls it carries in the sheet.
	var panel_image := _cut(sheet, range(1, 12),
		Rect2(240.0, 135.6063, 480.0, 268.7874), Vector2i(240, 134))
	# the checkbox, X mark included.
	var check_image := _cut(sheet, range(12, 22),
		Rect2(285.8065, 193.929, 19.2126, 19.2126), Vector2i(10, 10))
	# the two tabs, without their baked labels.
	var tab_off := _cut(sheet, range(25, 35),
		Rect2(240.0, 95.2257, 80.5039, 40.3779), Vector2i(40, 20))
	var tab_on := _cut(sheet, range(37, 48),
		Rect2(320.5039, 95.2257, 80.5039, 40.3779), Vector2i(40, 20))
	# the button, without its baked label.
	var button_image := _cut(sheet, range(50, 61),
		Rect2(284.5159, 229.622, 185.0394, 35.5591), Vector2i(93, 18))
	# the progress bar: the empty track and the green gloss without the text.
	var bar_track := _cut(sheet, [62, 63],
		Rect2(285.306, 288.596, 262.165, 36.559), Vector2i(131, 18))
	var bar_fill := _cut(sheet, [64, 66],
		Rect2(284.517, 289.161, 190.835, 35.559), Vector2i(95, 18))
	# the slider: the track, the green fill and the steel knob.
	var slider_track := _cut(sheet, [67, 68],
		Rect2(285.306, 346.716, 262.165, 9.535), Vector2i(131, 5))
	var slider_fill := _cut(sheet, [69],
		Rect2(285.803, 346.376, 143.874, 10.142), Vector2i(72, 5))
	var knob_image := _cut(sheet, [71],
		Rect2(415.3622, 338.6746, 25.5433, 25.5433), Vector2i(13, 13))
	# the spinbox, arrows included, without the digit.
	var spin_image := _cut(sheet, range(86, 93),
		Rect2(576.263, 297.797, 97.78, 41.53), Vector2i(49, 21))

	# --- buttons ------------------------------------------------------
	var button_mid := _nine(button_image, 4, 4, 4, 4, 5.0, 1.0, 5.0, 2.0)
	var button_hot := _nine(_shade(button_image, 1.18), 4, 4, 4, 4, 5.0, 1.0, 5.0, 2.0)
	var button_down := _nine(_shade(button_image, 0.72), 4, 4, 4, 4, 5.0, 1.0, 5.0, 2.0)
	var button_off := _nine(_shade(button_image, 0.85), 4, 4, 4, 4, 5.0, 1.0, 5.0, 2.0)
	theme.set_stylebox("normal", "Button", button_mid)
	theme.set_stylebox("hover", "Button", button_hot)
	theme.set_stylebox("pressed", "Button", button_down)
	theme.set_stylebox("disabled", "Button", button_off)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Color.WHITE)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(1.0, 1.0, 1.0, 0.6))
	theme.set_font_size("font_size", "Button", 8)

	# --- tabs ---------------------------------------------------------
	theme.set_type_variation("StudioTab", "Button")
	theme.set_stylebox("normal", "StudioTab",
		_nine(tab_off, 6, 6, 3, 5, 6.0, 1.0, 6.0, 2.0))
	theme.set_stylebox("hover", "StudioTab",
		_nine(_shade(tab_off, 1.14), 6, 6, 3, 5, 6.0, 1.0, 6.0, 2.0))
	theme.set_stylebox("pressed", "StudioTab",
		_nine(tab_on, 6, 6, 3, 6, 6.0, 1.0, 6.0, 2.0))
	theme.set_stylebox("hover_pressed", "StudioTab",
		_nine(tab_on, 6, 6, 3, 6, 6.0, 1.0, 6.0, 2.0))
	theme.set_stylebox("focus", "StudioTab", StyleBoxEmpty.new())
	theme.set_color("font_color", "StudioTab", Color.WHITE)
	theme.set_color("font_hover_color", "StudioTab", Color.WHITE)
	theme.set_color("font_pressed_color", "StudioTab", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "StudioTab", Color.WHITE)
	theme.set_font_size("font_size", "StudioTab", 8)

	# --- the per knob reset box, the kit's checkbox -------------------
	theme.set_type_variation("StudioCheck", "Button")
	var check_mid := _nine(check_image, 3, 3, 3, 3, 0.0, 0.0, 0.0, 0.0)
	var check_hot := _nine(_shade(check_image, 1.25), 3, 3, 3, 3, 0.0, 0.0, 0.0, 0.0)
	var check_down := _nine(_shade(check_image, 0.75), 3, 3, 3, 3, 0.0, 0.0, 0.0, 0.0)
	theme.set_stylebox("normal", "StudioCheck", check_mid)
	theme.set_stylebox("hover", "StudioCheck", check_hot)
	theme.set_stylebox("pressed", "StudioCheck", check_down)
	theme.set_stylebox("focus", "StudioCheck", StyleBoxEmpty.new())

	# --- panels, fields and the hint strip -----------------------------
	theme.set_stylebox("panel", "PanelContainer",
		_nine(panel_image, 6, 6, 6, 6, 6.0, 5.0, 6.0, 5.0))
	theme.set_type_variation("StudioField", "PanelContainer")
	theme.set_stylebox("panel", "StudioField",
		_nine(spin_image, 4, 16, 4, 4, 3.0, 0.0, 16.0, 0.0))
	theme.set_type_variation("StudioHint", "PanelContainer")
	theme.set_stylebox("panel", "StudioHint",
		_nine(tab_on, 6, 6, 3, 6, 6.0, 1.0, 6.0, 3.0))

	# --- sliders --------------------------------------------------------
	# the content margins below are the track height: the slider reads the
	# minimum height of these boxes to size the strip under the knob.
	theme.set_stylebox("slider", "HSlider",
		_nine(slider_track, 1, 1, 2, 3, 0.0, 2.0, 0.0, 3.0))
	theme.set_stylebox("grabber_area", "HSlider",
		_nine(slider_fill, 1, 1, 2, 3, 0.0, 2.0, 0.0, 3.0))
	theme.set_stylebox("grabber_area_highlight", "HSlider",
		_nine(slider_fill, 1, 1, 2, 3, 0.0, 2.0, 0.0, 3.0))
	theme.set_icon("grabber", "HSlider", _texture(knob_image))
	theme.set_icon("grabber_highlight", "HSlider", _texture(knob_image))
	theme.set_icon("grabber_disabled", "HSlider", _texture(_shade(knob_image, 0.8)))

	# --- the speed bar --------------------------------------------------
	theme.set_stylebox("background", "ProgressBar",
		_nine(bar_track, 1, 1, 9, 9, 0.0, 0.0, 0.0, 0.0))
	theme.set_stylebox("fill", "ProgressBar",
		_nine(bar_fill, 1, 1, 9, 9, 0.0, 0.0, 0.0, 0.0))
	theme.set_font_size("font_size", "ProgressBar", 8)
	theme.set_color("font_color", "ProgressBar", Color.WHITE)

	# --- the scrollbar, in case a group is taller than the panel ------
	var scroll_track := _nine(slider_track, 1, 1, 2, 3, 3.0, 0.0, 3.0, 0.0)
	var scroll_grabber := _nine(button_image, 4, 4, 4, 4, 3.0, 0.0, 3.0, 0.0)
	var scroll_hot := _nine(_shade(button_image, 1.18), 4, 4, 4, 4, 3.0, 0.0, 3.0, 0.0)
	var scroll_down := _nine(_shade(button_image, 0.72), 4, 4, 4, 4, 3.0, 0.0, 3.0, 0.0)
	for type_name in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", type_name, scroll_track)
		theme.set_stylebox("scroll_focus", type_name, scroll_track)
		theme.set_stylebox("grabber", type_name, scroll_grabber)
		theme.set_stylebox("grabber_highlight", type_name, scroll_hot)
		theme.set_stylebox("grabber_pressed", type_name, scroll_down)
	var empty := _empty_icon()
	for icon_name in ["increment", "increment_highlight", "increment_pressed",
			"decrement", "decrement_highlight", "decrement_pressed"]:
		theme.set_icon(icon_name, "VScrollBar", empty)
		theme.set_icon(icon_name, "HScrollBar", empty)
	return theme


## reads the reference SVG from disk and splits it into the shared header,
## the definitions and the ordered elements of the drawing group.
static func _read_sheet() -> Dictionary:
	var svg := FileAccess.get_file_as_string(REFERENCE_PATH)
	if svg.is_empty():
		push_error("the studio theme could not read %s" % REFERENCE_PATH)
		return {}
	var open_tag := "<g clip-path=\"url(#p.0)\">"
	var open_at := svg.find(open_tag)
	if open_at < 0:
		return {}
	var head := svg.substr(0, open_at + open_tag.length())
	var tail := svg.rfind("</g></svg>")
	var defs := ""
	var items: Array = []
	var i := open_at + open_tag.length()
	while i < tail:
		var ch := svg[i]
		if ch == " " or ch == "\n" or ch == "\t" or ch == "\r":
			i += 1
			continue
		if svg.substr(i, 6) == "<defs>":
			var end_defs := svg.find("</defs>", i)
			defs += svg.substr(i, end_defs + 7 - i)
			i = end_defs + 7
			continue
		if svg.substr(i, 5) == "<path":
			var end_path := svg.find("/>", i)
			items.append(svg.substr(i, end_path + 2 - i))
			i = end_path + 2
			continue
		if svg.substr(i, 3) == "<g ":
			var end_group := svg.find("</g>", i)
			items.append(svg.substr(i, end_group + 4 - i))
			i = end_group + 4
			continue
		var next := svg.find(">", i)
		if next < 0:
			break
		i = next + 1
	return {"head": head, "defs": defs, "items": items, "tail": "</g></svg>"}


## cuts the listed elements of the sheet out at the given SVG rectangle and
## scales the render down to buffer pixels.
static func _cut(sheet: Dictionary, indices: Array, view: Rect2,
		out_size: Vector2i) -> Image:
	if sheet.is_empty():
		return Image.create(out_size.x, out_size.y, false, Image.FORMAT_RGBA8)
	var source: String = (sheet["head"] as String)
	if source.find(SHEET_VIEW) < 0:
		push_error("the studio theme could not find the reference viewBox")
		return Image.create(out_size.x, out_size.y, false, Image.FORMAT_RGBA8)
	var window := "viewBox=\"%.4f %.4f %.4f %.4f\"" % [
		view.position.x, view.position.y, view.size.x, view.size.y]
	source = source.replace(SHEET_VIEW, window)
	source += str(sheet["defs"])
	var items: Array = sheet["items"]
	for index in indices:
		if index >= 0 and index < items.size():
			source += str(items[index])
	source += str(sheet["tail"])
	var img := Image.new()
	var err := img.load_svg_from_string(source, RENDER_SCALE)
	if err != OK or img.is_empty():
		push_error("the studio theme could not render a piece of the reference")
		return Image.create(out_size.x, out_size.y, false, Image.FORMAT_RGBA8)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != out_size.x or img.get_height() != out_size.y:
		img.resize(out_size.x, out_size.y, Image.INTERPOLATE_LANCZOS)
	return img


## brightens or darkens a copy of a kit piece for the hover and pressed states.
static func _shade(src: Image, factor: float) -> Image:
	var img := src.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			img.set_pixel(x, y, Color(
				clampf(c.r * factor, 0.0, 1.0),
				clampf(c.g * factor, 0.0, 1.0),
				clampf(c.b * factor, 0.0, 1.0),
				c.a))
	return img


## wraps an image in a nine patch stylebox with its slice and padding.
static func _nine(img: Image, margin_left: int, margin_right: int,
		margin_top: int, margin_bottom: int, pad_left: float, pad_top: float,
		pad_right: float, pad_bottom: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _texture(img)
	sb.texture_margin_left = margin_left
	sb.texture_margin_right = margin_right
	sb.texture_margin_top = margin_top
	sb.texture_margin_bottom = margin_bottom
	sb.content_margin_left = pad_left
	sb.content_margin_top = pad_top
	sb.content_margin_right = pad_right
	sb.content_margin_bottom = pad_bottom
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


static func _texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


## a one pixel transparent icon, for the scrollbar arrow slots.
static func _empty_icon() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)
