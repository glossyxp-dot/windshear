# WindShear — effects dress objects with tunable modules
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
## an effect is a stack of independent, tunable modules an object wears. these
## checks prove the modules really do what they say: a glow lights a material,
## a bob moves a node, a spin turns it, a tint recolors a dressed target, and
## removing the effect hands every material back. nothing is preset; every
## number starts neutral and is set by hand.
extends "res://tests/ws_test.gd"

## the effect entity.
const FX := preload("res://world/kit/ws_kit_fx.gd")


func suite_name() -> String:
	return "effects dress objects with tunable modules"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_effect_is_neutral()
	_test_the_shape_and_axis_names_line_up()
	_test_an_own_shape_builds_and_glow_lights_it(scene)
	_test_bob_moves_a_node(scene)
	_test_spin_turns_a_node(scene)
	_test_scale_pulse_grows_a_node(scene)
	_test_dressing_a_target_tints_it_and_restore_brings_it_back(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new effect changes nothing until a module is switched on.
func _test_a_new_effect_is_neutral() -> void:
	heading("a new effect is neutral")
	var fx := FX.new()
	ok(not fx.glow_enabled, "a new effect has no glow")
	ok(not fx.bob_enabled, "a new effect does not bob")
	same(int(fx.shape), int(FX.Shape.NONE), "a new effect builds no shape")
	text(fx.target_name, "", "a new effect dresses nothing by default")
	fx.free()


## the dropdown names match the enum order.
func _test_the_shape_and_axis_names_line_up() -> void:
	heading("the shape and axis names line up")
	same(FX.SHAPE_NAMES.size(), FX.Shape.size(), "one name per shape")
	same(FX.SPIN_AXIS_NAMES.size(), FX.SpinAxis.size(), "one name per axis")
	text(str(FX.SHAPE_NAMES[int(FX.Shape.SPHERE)]), "sphere",
		"the sphere shape is named sphere")


## an effect that builds its own shape dresses that shape with its glow.
func _test_an_own_shape_builds_and_glow_lights_it(scene: Node) -> void:
	heading("an own shape builds and glows")
	var fx := _spawn(scene, "GlowFX")
	fx.shape = FX.Shape.BOX
	fx.shape_size = Vector3(2.0, 2.0, 2.0)
	fx.glow_enabled = true
	fx.glow_color = Color(1.0, 0.3, 0.2)
	fx.glow_energy = 2.5
	fx._process(0.1)
	var shape_mesh := fx.get_node_or_null("FXShape") as MeshInstance3D
	ok(shape_mesh != null, "the effect builds its own shape")
	if shape_mesh == null:
		fx.free()
		return
	var material := shape_mesh.material_override as StandardMaterial3D
	ok(material != null, "the shape wears a material")
	if material != null:
		ok(material.emission_enabled, "the glow switches emission on")
		near(material.emission_energy_multiplier, 2.5, 0.001,
			"the glow strength is applied")
	fx.free()


## a bob module lifts and lowers the node over time.
func _test_bob_moves_a_node(scene: Node) -> void:
	heading("bob moves a node")
	var fx := _spawn(scene, "BobFX")
	fx.bob_enabled = true
	fx.bob_height = 2.0
	fx.bob_speed = 1.0
	fx.bob_phase = 0.0
	fx._process(0.0)
	var still := fx.position
	fx._process(PI / 2.0)
	ok(absf(fx.position.y - still.y) > 0.01, "bob lifts the node off its base")
	fx.free()


## a spin module rotates the node around its axis.
func _test_spin_turns_a_node(scene: Node) -> void:
	heading("spin turns a node")
	var fx := _spawn(scene, "SpinFX")
	fx.spin_enabled = true
	fx.spin_speed = 90.0
	fx.spin_axis = FX.SpinAxis.Y
	fx._process(1.0)
	ok(absf(fx.rotation_degrees.y) > 1.0, "spin rotates the node around Y")
	fx.free()


## a scale-pulse module grows and shrinks the node.
func _test_scale_pulse_grows_a_node(scene: Node) -> void:
	heading("scale pulse grows a node")
	var fx := _spawn(scene, "ScaleFX")
	fx.scale_pulse_enabled = true
	fx.scale_pulse_amount = 0.5
	fx.scale_pulse_speed = 1.0
	fx._process(PI / 2.0)
	ok(fx.scale.x > 1.0, "scale pulse grows the node past its base size")
	fx.free()


## dressing another node tints it, and removing the effect restores it.
func _test_dressing_a_target_tints_it_and_restore_brings_it_back(scene: Node) -> void:
	heading("dressing a target tints and restores it")
	var target := Node3D.new()
	target.name = "FXDressTarget"
	scene.add_child(target)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mesh.mesh = box
	var base := StandardMaterial3D.new()
	base.albedo_color = Color(0.5, 0.5, 0.5)
	mesh.material_override = base
	target.add_child(mesh)
	var fx := _spawn(scene, "DressFX")
	fx.target_name = "FXDressTarget"
	fx.tint_enabled = true
	fx.tint_color = Color(1.0, 0.0, 0.0)
	fx._process(0.1)
	var dressed := mesh.material_override as StandardMaterial3D
	ok(dressed != null and dressed != base, "the target wears the effect material")
	if dressed != null:
		ok(dressed.albedo_color.g < 0.05, "the tint removes the green channel")
	fx.free()
	var restored := mesh.material_override
	ok(restored == base, "removing the effect restores the original material")
	target.free()


## adds an effect to the scene and takes its automatic processing over by hand.
func _spawn(scene: Node, node_name: String) -> FX:
	var fx := FX.new()
	fx.name = node_name
	scene.add_child(fx)
	fx.set_process(false)
	return fx
