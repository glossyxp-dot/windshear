# WindShear — the pixel density (the low-resolution buffer)
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General
# Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program.  If not, see <https://www.gnu.org/licenses/>.
##
## the look of WindShear is a low pixel density
## the picture is drawn into a 480 by 270 buffer
## and blown up with nearest neighbour filtering
## so every pixel of the game is a big square block
##
## that is the whole effect
## it is not an emulation of a 1990s console
## no vertex wobble, no swimming texture, no five bit colour, no dither
## the shader (ws_surface.gdshader) is a plain lit surface
## and the chunkiness comes from the buffer
##
## the numbers live here so there is one place to change them
## TECH_SPEC.md section 1 locks them
## and the test suite asserts the same values against the display settings
extends RefCounted
class_name WsPixelDensity

## the width of the internal buffer in pixels
const WIDTH := 480
## the height of the internal buffer in pixels
const HEIGHT := 270
## the whole number upscale to the window
## 2 gives 960 by 540
const SCALE := 2


## the size of the internal buffer
static func buffer_size() -> Vector2i:
	return Vector2i(WIDTH, HEIGHT)


## the size of the window the buffer is blown up into
static func window_size() -> Vector2i:
	return Vector2i(WIDTH * SCALE, HEIGHT * SCALE)


## the number of pixels the game draws in one frame
##
## this is the size of the memory budget in section 2 of the specification
## so it is worth having the number in one place
static func pixel_count() -> int:
	return WIDTH * HEIGHT


## pins the window to the internal buffer
##
## the project settings say the same thing
## but a setting can be rewritten by an editor that does not know what it means
## the density is a fact of the game
## so the game says it itself when it boots
static func apply(window: Window) -> void:
	if window == null:
		return
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = buffer_size()


## whether the project settings still say what this class says
##
## the suite calls it
## if the two sides drift apart the build fails
## the chunky pixels are the look of the game
static func matches_project_settings() -> bool:
	return int(ProjectSettings.get_setting(
			"display/window/size/viewport_width", 0)) == WIDTH \
		and int(ProjectSettings.get_setting(
			"display/window/size/viewport_height", 0)) == HEIGHT \
		and int(ProjectSettings.get_setting(
			"display/window/size/window_width_override", 0)) == WIDTH * SCALE \
		and int(ProjectSettings.get_setting(
			"display/window/size/window_height_override", 0)) == HEIGHT * SCALE \
		and String(ProjectSettings.get_setting(
			"display/window/stretch/mode", "")) == "canvas_items" \
		and String(ProjectSettings.get_setting(
			"display/window/stretch/aspect", "")) == "keep" \
		and int(ProjectSettings.get_setting(
			"rendering/textures/canvas_textures/default_texture_filter", -1)) == 0
