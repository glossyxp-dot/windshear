# WindShear — the surface shader and the pixel density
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
## The look of WindShear is a low pixel density
## the picture is drawn into a 480 by 270 buffer
## and blown up with nearest neighbour filtering
## so every pixel of the game is a big square block
##
## That is the whole effect
## it is not an emulation of a 1990s console
##
## This suite holds that line
## the surface shader is a plain lit surface with none of the old emulation
## the four mapmaking materials use it
## and the pixel density still says what the technical specification says
extends "res://tests/ws_test.gd"

## the surface helper
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the surface shader
const SurfaceShader := preload("res://addons/windshear/render/ws_surface.gdshader")
## the pixel density
const PixelDensity := preload("res://addons/windshear/render/ws_pixel_density.gd")
## the four materials the sections are made of
const MAP_MATERIALS := [
	"res://assets/materials/surface.tres",
	"res://assets/materials/deep.tres",
	"res://assets/materials/charcoal.tres",
	"res://assets/materials/glow.tres",
]


func suite_name() -> String:
	return "the surface shader and the pixel density"


func run() -> void:
	_test_the_shader_compiles()
	_test_the_emulation_is_gone()
	_test_the_mapmaking_materials()
	_test_the_pixel_density()


## the shader has to compile and expose the uniforms a surface is made of
func _test_the_shader_compiles() -> void:
	heading("the surface shader")
	var material := ShaderMaterial.new()
	material.shader = SurfaceShader
	ok(material.shader != null, "the surface shader loads")

	var names := PackedStringArray()
	for uniform in SurfaceShader.get_shader_uniform_list():
		names.append(String(uniform["name"]))

	# a shader that failed to compile comes back with an empty list
	# the list is the compile check
	ok(names.size() >= 5, "the shader compiled and exposes its uniforms")
	ok(names.has("albedo_color"), "the shader takes an albedo colour")
	ok(names.has("albedo_texture"), "the shader takes an albedo texture")
	ok(names.has("use_albedo_texture"), "the shader can go without a texture")
	ok(names.has("emission_color"), "the shader takes an emission colour")
	ok(names.has("emission_energy"), "the shader can glow")

	var made := Surface.make_material(Color(0.5, 0.25, 0.125, 1.0))
	ok(made.shader == SurfaceShader, "a made material uses the surface shader")
	var colour: Color = made.get_shader_parameter("albedo_color")
	near(colour.r, 0.5, 0.001, "the made material keeps its colour")


## the emulation of the 1990s is gone and it stays gone
##
## the vertex snapping bent the walls and crawled while you looked around
## and the colour depth pushed the dark surfaces onto the first step
## so the walls that faced away from the sun disappeared into the sky
## none of it was the low pixel density
func _test_the_emulation_is_gone() -> void:
	heading("the emulation is gone")
	var code := SurfaceShader.code
	for knob in ["vertex_snap", "affine_warp", "color_depth", "dither_strength",
			"psx_grid", "psx_amount", "psx_affine", "bayer"]:
		ok(not code.contains(knob), "the shader has no %s" % knob)
	ok(not code.contains("void vertex()"),
		"the shader has no vertex stage at all")
	ok(not code.contains("global uniform"),
		"the shader reads no global uniform")


## the four materials the sections are made of have to use the new shader
func _test_the_mapmaking_materials() -> void:
	heading("the mapmaking materials")
	for path in MAP_MATERIALS:
		var material := load(path) as ShaderMaterial
		ok(material != null, "the material %s is there" % path.get_file())
		if material == null:
			continue
		ok(material.shader == SurfaceShader,
			"%s uses the surface shader" % path.get_file())
		var colour: Color = material.get_shader_parameter("albedo_color")
		ok(colour.get_luminance() > 0.0,
			"%s is not black" % path.get_file())


## the pixel density is the look
## so the numbers are pinned on both sides
func _test_the_pixel_density() -> void:
	heading("the pixel density")
	same(PixelDensity.WIDTH, 480, "the buffer is 480 pixels wide")
	same(PixelDensity.HEIGHT, 270, "the buffer is 270 pixels tall")
	same(PixelDensity.SCALE, 2, "the buffer is blown up twice")
	same(PixelDensity.buffer_size().x, 480, "the buffer is 480 pixels wide")
	same(PixelDensity.buffer_size().y, 270, "the buffer is 270 pixels tall")
	same(PixelDensity.window_size().x, 960, "the window is 960 pixels wide")
	same(PixelDensity.window_size().y, 540, "the window is 540 pixels tall")
	same(PixelDensity.pixel_count(), 129600, "the buffer holds 129600 pixels")

	ok(PixelDensity.matches_project_settings(),
		"the project's display settings still say what the class says")
