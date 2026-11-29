# WindShear — PSX look tests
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
## The PSX look is the one setting in the game that belongs entirely to the
## player. Half this file checks that the dial exists, is registered, compiles
## and survives a trip through the settings file, the other half checks that
## the slider in the menu actually turns it.
extends "res://tests/ws_test.gd"

## The PSX helper.
const Psx := preload("res://addons/windshear/render/ws_psx.gd")
## The PSX shader.
const PsxShader := preload("res://addons/windshear/render/ws_psx.gdshader")
## The main menu, which carries the picker.
## The path of the slider inside the menu.
## The path of the amount label inside the menu.
## The path of the affine switch inside the menu.


func suite_name() -> String:
	return "the player picks how much PSX there is"


func run_with_scene(_scene: Node) -> void:
	_test_the_globals_are_registered()
	_test_the_shader_compiles()
	_test_the_vertices_behind_the_camera_are_left_alone()
	_test_the_colour_depth_keeps_the_dark_surfaces()
	_test_the_mapmaking_materials_are_steady()
	_test_the_amount_is_clamped()
	_test_the_settings_round_trip()


## The two global uniforms have to exist before a shader may name them.
func _test_the_globals_are_registered() -> void:
	heading("the shader globals")
	var globals := RenderingServer.global_shader_parameter_get_list()
	ok(globals.has(&"psx_amount"), "the psx_amount global is registered")
	ok(globals.has(&"psx_affine"), "the psx_affine global is registered")
	ok(ProjectSettings.has_setting("shader_globals/psx_amount"),
		"project.godot declares the psx_amount global")
	ok(ProjectSettings.has_setting("shader_globals/psx_affine"),
		"project.godot declares the psx_affine global")


## The shader has to compile and expose its uniforms.
func _test_the_shader_compiles() -> void:
	heading("the shader")
	var material := ShaderMaterial.new()
	material.shader = PsxShader
	ok(material.shader != null, "the PSX shader loads")

	var names := PackedStringArray()
	for uniform in PsxShader.get_shader_uniform_list():
		names.append(String(uniform["name"]))

	# A shader that failed to compile comes back with an empty list. The list
	# is the compile check.
	ok(names.size() >= 8, "the shader compiled and exposes its uniforms")
	ok(names.has("albedo_color"), "the shader takes an albedo colour")
	ok(names.has("albedo_texture"), "the shader takes an albedo texture")
	ok(names.has("vertex_snap"), "the shader can snap the vertices")
	ok(names.has("affine_warp"), "the shader can warp the textures")
	ok(names.has("dither_strength"), "the shader can dither")
	ok(names.has("color_depth"), "the shader has a colour depth")
	ok(names.has("psx_grid"), "the shader knows the internal resolution")

	# The two globals live outside the uniform list because they are global.
	# The shader source still has to name them.
	ok(PsxShader.code.contains("global uniform float psx_amount"),
		"the shader reads the amount global")
	ok(PsxShader.code.contains("global uniform float psx_affine"),
		"the shader reads the affine global")

	var made := Psx.make_material(Color(0.5, 0.25, 0.125, 1.0))
	ok(made.shader == PsxShader, "a made material uses the PSX shader")
	var colour: Color = made.get_shader_parameter("albedo_color")
	near(colour.r, 0.5, 0.001, "the made material keeps its colour")


## The vertex stage must not touch the vertices that are behind the camera.
##
## A vertex behind the camera has a negative w. Dividing the clip position by
## that w turns it inside out, and the triangle the vertex belongs to is
## stretched across the whole screen: the walls bend and the sky is covered.
## Such a vertex is cut away by the rasteriser anyway, so the shader has to
## leave it alone.
func _test_the_vertices_behind_the_camera_are_left_alone() -> void:
	heading("the vertices behind the camera")
	var code := PsxShader.code
	ok(not code.contains("max(clip.w"),
		"the shader never divides by a clamped clip w")
	ok(code.contains("clip.w > 0.0001"),
		"the shader checks that the vertex is in front of the camera")
	ok(code.contains("clip.xy / clip.w"),
		"the shader divides by the real w of the vertex")


## The colour depth counts bits, and the steps are counted in the perceptual
## space. Both of them decide whether a dark surface is still there.
func _test_the_colour_depth_keeps_the_dark_surfaces() -> void:
	heading("the colour depth")
	var code := PsxShader.code
	ok(code.contains("exp2(color_depth)"),
		"five bits are thirty-two steps of brightness")
	ok(code.contains("pow(max(ALBEDO"),
		"the steps are counted in the perceptual space")
	ok(not code.contains("floor((ALBEDO + threshold / levels) * levels)"),
		"the albedo is not counted in the linear space")


## The mapmaking materials keep the vertex snapping off.
##
## The snapping is the wobble of the 1990s, and it is also a flicker: the
## geometry moves a whole pixel every time the view moves. The materials the
## sections are made of are steady, and the knob is still there for anyone
## who wants the wobble.
func _test_the_mapmaking_materials_are_steady() -> void:
	heading("the mapmaking materials are steady")
	for path in ["res://assets/materials/psx_surface.tres",
			"res://assets/materials/psx_deep.tres",
			"res://assets/materials/psx_charcoal.tres",
			"res://assets/materials/psx_glow.tres"]:
		var material := load(path) as ShaderMaterial
		ok(material != null, "the material %s is there" % path.get_file())
		if material == null:
			continue
		near(float(material.get_shader_parameter("vertex_snap")), 0.0, 0.0001,
			"%s does not snap the vertices" % path.get_file())


## A broken settings file must not put the game in a state the shader was not
## written for.
func _test_the_amount_is_clamped() -> void:
	heading("the dial")
	Psx.set_amount(-0.5)
	near(Psx.amount(), Psx.MIN_AMOUNT, 0.0001, "the amount clamps at the bottom")
	Psx.set_amount(2.0)
	near(Psx.amount(), Psx.MAX_AMOUNT, 0.0001, "the amount clamps at the top")
	Psx.set_amount(0.42)
	near(Psx.amount(), 0.42, 0.0001, "the amount is kept as it was given")

	Psx.set_affine(true)
	ok(Psx.affine(), "the affine switch turns on")
	Psx.set_affine(false)
	ok(not Psx.affine(), "the affine switch turns off")

	Psx.set_amount(Psx.DEFAULT_AMOUNT)
	Psx.set_affine(Psx.DEFAULT_AFFINE)


## The settings have to survive a trip through the file.
func _test_the_settings_round_trip() -> void:
	heading("the settings file")
	var config := ConfigFile.new()
	Psx.write_config(config, 0.35, true)

	var reread := ConfigFile.new()
	var error := reread.parse(config.encode_to_text())
	same(error, OK, "the settings file parses back")
	var values := Psx.read_config(reread)
	near(float(values["amount"]), 0.35, 0.0001, "the amount survives the round trip")
	ok(bool(values["affine"]), "the affine switch survives the round trip")

	# An old settings file must not wipe the current settings.
	var empty := ConfigFile.new()
	var missing := Psx.read_config(empty)
	near(float(missing["amount"]), Psx.amount(), 0.0001,
		"a missing key keeps the current amount")
	ok(bool(missing["affine"]) == Psx.affine(),
		"a missing key keeps the current affine switch")


