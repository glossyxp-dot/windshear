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
## the pieces are rendered at the screen's own pixel density and drawn by
## [KitBox], a nine patch that keeps the kit's vector edges crisp instead of
## blowing up a tiny bitmap with nearest filtering. they are cut at two screen
## pixels per studio unit, which is exactly the 2x window of the 480 by 270
## buffer. the whole HUD and panel therefore read as smooth vector art, not as
## an enlarged PNG.
extends RefCounted

## the reference sheet that ships beside this script.
const REFERENCE_PATH := "res://studio/ui_reference.svg"
## the reference grid: 960 by 540. the studio buffer is half that.
const SHEET_VIEW := "viewBox=\"0.0 0.0 960.0 540.0\""
## supersampling: the sheet is rendered at four times the SVG unit.
const RENDER_SCALE := 4.0
## screen pixels per studio unit. the window is the 480 by 270 buffer at 2x.
const UI_SCALE := 2


## a nine patch stylebox that draws a crisp, screen dense kit piece.
##
## [StyleBoxTexture] treats its texture margins as both source pixels and
## layout units, so a 2x texture either doubles every bevel or loses half of
## it. here the margins are layout units while the source rectangle is
## multiplied by [member pixel_scale], so one texture pixel lands on one
## screen pixel.
class KitBox extends StyleBox:
	var texture: Texture2D
	var pixel_scale := 2.0
	var margin_left := 0.0
	var margin_right := 0.0
	var margin_top := 0.0
	var margin_bottom := 0.0

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if texture == null:
			return
		var ts := texture.get_size()
		if ts.x <= 0.0 or ts.y <= 0.0 or rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return
		if rect.size.x <= margin_left + margin_right \
				or rect.size.y <= margin_top + margin_bottom:
			RenderingServer.canvas_item_add_texture_rect_region(
				to_canvas_item, rect, texture.get_rid(),
				Rect2(0.0, 0.0, ts.x, ts.y))
			return
		var sl := minf(margin_left * pixel_scale, ts.x)
		var sr := minf(margin_right * pixel_scale, ts.x - sl)
		var st := minf(margin_top * pixel_scale, ts.y)
		var sb := minf(margin_bottom * pixel_scale, ts.y - st)
		var dl := minf(margin_left, rect.size.x)
		var dr := minf(margin_right, rect.size.x - dl)
		var dt := minf(margin_top, rect.size.y)
		var db := minf(margin_bottom, rect.size.y - dt)
		var xs := [0.0, sl, ts.x - sr]
		var ws := [sl, ts.x - sl - sr, sr]
		var xd := [rect.position.x, rect.position.x + dl,
			rect.position.x + rect.size.x - dr]
		var wd := [dl, rect.size.x - dl - dr, dr]
		var ys := [0.0, st, ts.y - sb]
		var hs := [st, ts.y - st - sb, sb]
		var yd := [rect.position.y, rect.position.y + dt,
			rect.position.y + rect.size.y - db]
		var hd := [dt, rect.size.y - dt - db, db]
		for row in 3:
			for col in 3:
				if ws[col] <= 0.0 or hs[row] <= 0.0 \
						or wd[col] <= 0.0 or hd[row] <= 0.0:
					continue
				RenderingServer.canvas_item_add_texture_rect_region(
					to_canvas_item,
					Rect2(xd[col], yd[row], wd[col], hd[row]),
					texture.get_rid(),
					Rect2(xs[col], ys[row], ws[col], hs[row]))


static var _cached_theme: Theme = null


## builds the theme the studio controls share, reusing the parsed reference
## sheet and the theme between scenes instead of slicing the SVG again.
static func build() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var sheet := _read_sheet()
	var theme := Theme.new()
	theme.default_font_size = 7

	# every studio and map editor control reads from this theme. ask the
	# system for Verdana and fall back to metric-similar sans faces when it is
	# not installed.
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Verdana", "DejaVu Sans", "Liberation Sans", "sans-serif",
	])
	font.allow_system_fallback = true
	theme.default_font = font
	theme.set_font("font", "Label", font)
	theme.set_font("font", "Button", font)

	theme.set_color("font_color", "Label", Color.WHITE)
	theme.set_font_size("font_size", "Label", 7)

	# --- the pieces, cut from the kit --------------------------------
	# the panel frame, without the controls it carries in the sheet.
	var panel_image := _cut(sheet, range(1, 12),
		Rect2(240.0, 135.6063, 480.0, 268.7874), Vector2i(240, 134))
	# the checkbox, with its X mark (item 24) included.
	var check_image := _cut(sheet, [12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 24],
		Rect2(285.8065, 193.929, 19.2126, 19.2126), Vector2i(9, 9))
	var check_off := _cut(sheet, [12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
		Rect2(285.8065, 193.929, 19.2126, 19.2126), Vector2i(9, 9))
	# the two tabs, without their baked labels.
	var tab_off := _cut(sheet, range(25, 35),
		Rect2(240.0, 95.2257, 80.5039, 40.3779), Vector2i(40, 16))
	var tab_on := _cut(sheet, range(37, 48),
		Rect2(320.5039, 95.2257, 80.5039, 40.3779), Vector2i(40, 16))
	# the button, without its baked label.
	var button_image := _cut(sheet, range(50, 61),
		Rect2(284.5159, 229.622, 185.0394, 35.5591), Vector2i(93, 15))
	# the progress bar: the empty track and the green gloss without the text.
	var bar_track := _cut(sheet, [62, 63],
		Rect2(285.306, 288.596, 262.165, 36.559), Vector2i(131, 14))
	var bar_fill := _cut(sheet, [64, 66],
		Rect2(284.517, 289.161, 190.835, 35.559), Vector2i(95, 14))
	# the slider: the track, the green fill and the steel knob.
	var slider_track := _cut(sheet, [67, 68],
		Rect2(285.306, 346.716, 262.165, 9.535), Vector2i(131, 4))
	var slider_fill := _cut(sheet, [69],
		Rect2(285.803, 346.376, 143.874, 10.142), Vector2i(72, 4))
	var knob_image := _cut(sheet, [71],
		Rect2(415.3622, 338.6746, 25.5433, 25.5433), Vector2i(10, 10))
	# the spinbox, arrows included, without the digit.
	var spin_image := _cut(sheet, range(86, 93),
		Rect2(576.263, 297.797, 97.78, 41.53), Vector2i(48, 16))

	# --- buttons ------------------------------------------------------
	var button_mid := _nine(button_image, 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	var button_hot := _nine(_shade(button_image, 1.18), 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	var button_down := _nine(_shade(button_image, 0.72), 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	var button_off := _nine(_shade(button_image, 0.85), 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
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
	theme.set_font_size("font_size", "Button", 7)

	# --- tabs ---------------------------------------------------------
	theme.set_type_variation("StudioTab", "Button")
	theme.set_stylebox("normal", "StudioTab",
		_nine(tab_off, 5, 5, 3, 4, 2.0, 0.0, 2.0, 0.0))
	theme.set_stylebox("hover", "StudioTab",
		_nine(_shade(tab_off, 1.14), 5, 5, 3, 4, 2.0, 0.0, 2.0, 0.0))
	theme.set_stylebox("pressed", "StudioTab",
		_nine(tab_on, 5, 5, 3, 4, 2.0, 0.0, 2.0, 0.0))
	theme.set_stylebox("hover_pressed", "StudioTab",
		_nine(tab_on, 5, 5, 3, 4, 2.0, 0.0, 2.0, 0.0))
	theme.set_stylebox("focus", "StudioTab", StyleBoxEmpty.new())
	theme.set_color("font_color", "StudioTab", Color.WHITE)
	theme.set_color("font_hover_color", "StudioTab", Color.WHITE)
	theme.set_color("font_pressed_color", "StudioTab", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "StudioTab", Color.WHITE)
	theme.set_font_size("font_size", "StudioTab", 6)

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
		_nine(panel_image, 5, 5, 5, 5, 4.0, 4.0, 4.0, 4.0))
	theme.set_type_variation("StudioField", "PanelContainer")
	theme.set_stylebox("panel", "StudioField",
		_nine(spin_image, 4, 15, 3, 3, 2.0, 0.0, 14.0, 0.0))
	theme.set_type_variation("StudioHint", "PanelContainer")
	theme.set_stylebox("panel", "StudioHint",
		_nine(tab_on, 5, 5, 3, 4, 5.0, 0.0, 5.0, 0.0))

	# --- sliders --------------------------------------------------------
	# the content margins below are the track height: the slider reads the
	# minimum height of these boxes to size the strip under the knob.
	theme.set_stylebox("slider", "HSlider",
		_nine(slider_track, 1, 1, 0, 0, 0.0, 1.0, 0.0, 3.0))
	theme.set_stylebox("grabber_area", "HSlider",
		_nine(slider_fill, 1, 1, 0, 0, 0.0, 1.0, 0.0, 3.0))
	theme.set_stylebox("grabber_area_highlight", "HSlider",
		_nine(slider_fill, 1, 1, 0, 0, 0.0, 1.0, 0.0, 3.0))
	# the native grabber is hidden; the studio slider draws the kit knob at
	# its own crisp size. the knob texture is kept under its own icon name.
	var empty := _empty_icon()
	theme.set_icon("grabber", "HSlider", empty)
	theme.set_icon("grabber_highlight", "HSlider", empty)
	theme.set_icon("grabber_disabled", "HSlider", empty)
	theme.set_icon("studio_knob", "HSlider", _texture(knob_image))

	# --- the speed bar --------------------------------------------------
	theme.set_stylebox("background", "ProgressBar",
		_nine(bar_track, 1, 1, 0, 0, 0.0, 0.0, 0.0, 0.0))
	theme.set_stylebox("fill", "ProgressBar",
		_nine(bar_fill, 1, 1, 0, 0, 0.0, 0.0, 0.0, 0.0))
	theme.set_font_size("font_size", "ProgressBar", 7)
	theme.set_color("font_color", "ProgressBar", Color.WHITE)

	# --- the scrollbar, in case a group is taller than the panel ------
	var scroll_track := _nine(slider_track, 1, 1, 0, 0, 3.0, 0.0, 3.0, 0.0)
	var scroll_grabber := _nine(button_image, 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	var scroll_hot := _nine(_shade(button_image, 1.18), 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	var scroll_down := _nine(_shade(button_image, 0.72), 4, 4, 3, 3, 3.0, 0.0, 3.0, 0.0)
	for type_name in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", type_name, scroll_track)
		theme.set_stylebox("scroll_focus", type_name, scroll_track)
		theme.set_stylebox("grabber", type_name, scroll_grabber)
		theme.set_stylebox("grabber_highlight", type_name, scroll_hot)
		theme.set_stylebox("grabber_pressed", type_name, scroll_down)
	for icon_name in ["increment", "increment_highlight", "increment_pressed",
			"decrement", "decrement_highlight", "decrement_pressed"]:
		theme.set_icon(icon_name, "VScrollBar", empty)
		theme.set_icon(icon_name, "HScrollBar", empty)

	# --- dropdown arrows and checkboxes from the kit -------------------
	var arrow_h := maxi(spin_image.get_height() / 2, 1)
	var arrow_rect := Rect2i(maxi(spin_image.get_width() - 14, 0),
		spin_image.get_height() - arrow_h, 14, arrow_h)
	var option_arrow := spin_image.get_region(arrow_rect)
	theme.set_icon("arrow", "OptionButton", _texture(option_arrow))
	theme.set_icon("arrow_mirrored", "OptionButton", _texture(option_arrow))
	theme.set_icon("checked", "CheckBox", _texture(check_image))
	theme.set_icon("unchecked", "CheckBox", _texture(check_off))
	theme.set_icon("checked_disabled", "CheckBox", _texture(check_image))
	theme.set_icon("unchecked_disabled", "CheckBox", _texture(check_off))
	theme.set_stylebox("normal", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("hover", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("pressed", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("focus", "CheckBox", StyleBoxEmpty.new())
	_cached_theme = theme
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
## scales the render down to screen dense pixels (studio units times 2).
static func _cut(sheet: Dictionary, indices: Array, view: Rect2,
		out_size: Vector2i) -> Image:
	var pixels := Vector2i(out_size.x * UI_SCALE, out_size.y * UI_SCALE)
	if sheet.is_empty():
		return Image.create(pixels.x, pixels.y, false, Image.FORMAT_RGBA8)
	var source: String = (sheet["head"] as String)
	if source.find(SHEET_VIEW) < 0:
		push_error("the studio theme could not find the reference viewBox")
		return Image.create(pixels.x, pixels.y, false, Image.FORMAT_RGBA8)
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
		return Image.create(pixels.x, pixels.y, false, Image.FORMAT_RGBA8)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != pixels.x or img.get_height() != pixels.y:
		img.resize(pixels.x, pixels.y, Image.INTERPOLATE_LANCZOS)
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
##
## the slice margins are in studio units; the texture itself is [constant
## UI_SCALE] times denser, which [KitBox] accounts for.
static func _nine(img: Image, margin_left: float, margin_right: float,
		margin_top: float, margin_bottom: float, pad_left: float, pad_top: float,
		pad_right: float, pad_bottom: float) -> KitBox:
	var sb := KitBox.new()
	sb.texture = _texture(img)
	sb.pixel_scale = float(UI_SCALE)
	sb.margin_left = margin_left
	sb.margin_right = margin_right
	sb.margin_top = margin_top
	sb.margin_bottom = margin_bottom
	sb.set_content_margin(SIDE_LEFT, pad_left)
	sb.set_content_margin(SIDE_TOP, pad_top)
	sb.set_content_margin(SIDE_RIGHT, pad_right)
	sb.set_content_margin(SIDE_BOTTOM, pad_bottom)
	return sb


static func _texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


## a one pixel transparent icon, for the scrollbar arrow slots and the hidden
## native slider grabber.
static func _empty_icon() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)
