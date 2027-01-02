# WindShear — a modular, parameter-rich effect that an object can wear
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
## an effect is a stack of independent, individually tunable modules that one
## node wears. glow, tint, fade, bob, spin and scale pulse can all be on at the
## same time, and every module carries its own colour, speed, depth and pulse
## parameters, so a designer can shape an object's look and motion down to the
## detail instead of picking a fixed preset. the effect can dress itself, by
## building its own shape, or any other node in the map by name.
##
## like behaviors, an effect only moves while the play tool says a map is live,
## so editing a map never animates it. nothing here is preset: every number and
## colour starts neutral and is set by hand.
@tool
extends Node3D
class_name WSKitFX

## the shape an effect can build for itself when it dresses its own node.
enum Shape {
	NONE,
	BOX,
	SPHERE,
	CYLINDER,
	CAPSULE,
	TORUS,
}

## the axis a spin module turns around.
enum SpinAxis {
	X,
	Y,
	Z,
}

## the shape names in enum order, for dropdowns.
const SHAPE_NAMES := ["none", "box", "sphere", "cylinder", "capsule", "torus"]
## the spin axis names in enum order, for dropdowns.
const SPIN_AXIS_NAMES := ["x", "y", "z"]
## the world metadata key that says a map is live, shared with behaviors.
const LIVE_KEY := "ws_behaviors_live"

@export_category("Target")
## the node this effect dresses, found by name. leave empty to dress this
## effect's own node, which is useful when it builds its own shape below.
@export var target_name := "":
	set(value):
		target_name = value
		_on_target_changed()

@export_category("Own shape")
## the shape this effect builds for itself, when it dresses its own node. none
## leaves it invisible, so a pure modifier on another node builds nothing.
@export var shape: Shape = Shape.NONE:
	set(value):
		shape = value
		_refresh_shape()
## the size of the built shape, in metres.
@export var shape_size := Vector3(1.0, 1.0, 1.0):
	set(value):
		shape_size = value
		_refresh_shape()
## the base colour of the built shape, before tint and glow are applied.
@export var shape_color := Color(0.7, 0.75, 0.8, 1.0):
	set(value):
		shape_color = value
		_mark_material_dirty()

@export_category("Glow")
## whether the emission module is active.
@export var glow_enabled := false:
	set(value):
		glow_enabled = value
		_mark_material_dirty()
## the colour light is emitted in.
@export var glow_color := Color(1.0, 0.85, 0.4, 1.0):
	set(value):
		glow_color = value
		_mark_material_dirty()
## how strongly light is emitted, as a multiplier on the colour.
@export var glow_energy := 1.0:
	set(value):
		glow_energy = maxf(value, 0.0)
		_mark_material_dirty()
## whether the glow breathes between a minimum and maximum strength.
@export var glow_pulse := false:
	set(value):
		glow_pulse = value
		_mark_material_dirty()
## how many glow cycles happen per second while pulsing.
@export var glow_pulse_speed := 1.0:
	set(value):
		glow_pulse_speed = maxf(value, 0.0)
		_mark_material_dirty()
## the weakest the glow gets while pulsing, as a fraction of glow_energy.
@export var glow_pulse_min := 0.4:
	set(value):
		glow_pulse_min = clampf(value, 0.0, 4.0)
		_mark_material_dirty()
## the strongest the glow gets while pulsing, as a fraction of glow_energy.
@export var glow_pulse_max := 1.0:
	set(value):
		glow_pulse_max = clampf(value, 0.0, 4.0)
		_mark_material_dirty()

@export_category("Tint")
## whether the colour module is active.
@export var tint_enabled := false:
	set(value):
		tint_enabled = value
		_mark_material_dirty()
## the colour multiplied onto the object's base colour.
@export var tint_color := Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		tint_color = value
		_mark_material_dirty()

@export_category("Fade")
## whether the transparency module is active.
@export var fade_enabled := false:
	set(value):
		fade_enabled = value
		_mark_material_dirty()
## the base opacity, from fully transparent at 0 to solid at 1.
@export var fade_alpha := 1.0:
	set(value):
		fade_alpha = clampf(value, 0.0, 1.0)
		_mark_material_dirty()
## whether the opacity breathes between a minimum and maximum.
@export var fade_pulse := false:
	set(value):
		fade_pulse = value
		_mark_material_dirty()
## how many fade cycles happen per second while pulsing.
@export var fade_pulse_speed := 1.0:
	set(value):
		fade_pulse_speed = maxf(value, 0.0)
		_mark_material_dirty()
## the weakest the opacity gets while pulsing.
@export var fade_pulse_min := 0.3:
	set(value):
		fade_pulse_min = clampf(value, 0.0, 1.0)
		_mark_material_dirty()
## the strongest the opacity gets while pulsing.
@export var fade_pulse_max := 1.0:
	set(value):
		fade_pulse_max = clampf(value, 0.0, 1.0)
		_mark_material_dirty()

@export_category("Bob")
## whether the position module is active.
@export var bob_enabled := false:
	set(value):
		bob_enabled = value
		_capture_base()
## how far the node rises and falls, in metres.
@export var bob_height := 1.0:
	set(value):
		bob_height = value
		_capture_base()
## how far the node drifts side to side, in metres.
@export var bob_width := 0.5:
	set(value):
		bob_width = value
		_capture_base()
## how fast the bob moves, in radians per second.
@export var bob_speed := 1.5:
	set(value):
		bob_speed = maxf(value, 0.0)
		_capture_base()
## where in the bob cycle the node starts, in radians.
@export var bob_phase := 0.0:
	set(value):
		bob_phase = value
		_capture_base()

@export_category("Spin")
## whether the rotation module is active.
@export var spin_enabled := false:
	set(value):
		spin_enabled = value
		_capture_base()
## how fast the node turns, in degrees per second.
@export var spin_speed := 45.0:
	set(value):
		spin_speed = value
		_capture_base()
## the axis the node turns around.
@export var spin_axis: SpinAxis = SpinAxis.Y:
	set(value):
		spin_axis = value
		_capture_base()

@export_category("Scale pulse")
## whether the scale module is active.
@export var scale_pulse_enabled := false:
	set(value):
		scale_pulse_enabled = value
		_capture_base()
## how much the node grows and shrinks, as a fraction of its base size.
@export var scale_pulse_amount := 0.15:
	set(value):
		scale_pulse_amount = absf(value)
		_capture_base()
## how fast the node grows and shrinks, in radians per second.
@export var scale_pulse_speed := 2.0:
	set(value):
		scale_pulse_speed = maxf(value, 0.0)
		_capture_base()

var _time := 0.0
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _base_scale := Vector3.ONE
var _spin_degrees := 0.0
var _shape_instance: MeshInstance3D
var _material_targets: Array = []
var _materials: Dictionary = {}
var _material_dirty := true


func _ready() -> void:
	_refresh_shape()
	_capture_base()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	_time += delta
	_apply_transform(delta)
	_update_material()


## the node this effect dresses: the named target, or this node itself.
func _affected_root() -> Node3D:
	if target_name.is_empty():
		return self
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return self
	var found := tree.current_scene.find_child(target_name, true, false)
	return found as Node3D if found is Node3D else self


## remembers where the affected node started, so motion is relative to it.
func _capture_base() -> void:
	if not is_inside_tree():
		return
	var root := _affected_root()
	if root == null:
		return
	_base_position = root.position
	_base_rotation = root.rotation_degrees
	_base_scale = root.scale


## moves the affected node by the bob, spin and scale modules for this frame.
func _apply_transform(delta: float) -> void:
	var root := _affected_root()
	if root == null:
		return
	var position := _base_position
	var rotation := _base_rotation
	var scale := _base_scale
	if bob_enabled:
		var phase := _time * bob_speed + bob_phase
		position.y += sin(phase) * bob_height
		position.x += sin(phase * 0.63) * bob_width
	if spin_enabled:
		_spin_degrees += spin_speed * delta
		var spun := Vector3.ZERO
		match spin_axis:
			SpinAxis.X:
				spun.x = _spin_degrees
			SpinAxis.Y:
				spun.y = _spin_degrees
			SpinAxis.Z:
				spun.z = _spin_degrees
		rotation += spun
	if scale_pulse_enabled:
		var factor := 1.0 + sin(_time * scale_pulse_speed) * scale_pulse_amount
		scale = _base_scale * factor
	root.position = position
	root.rotation_degrees = rotation
	root.scale = scale


## rebuilds the effect's own shape when the shape or its size changes.
func _refresh_shape() -> void:
	if not is_inside_tree():
		return
	if _shape_instance != null and is_instance_valid(_shape_instance):
		_shape_instance.queue_free()
	_shape_instance = null
	if shape == Shape.NONE or Engine.is_editor_hint():
		return
	var mesh: Mesh = null
	match shape:
		Shape.BOX:
			var box := BoxMesh.new()
			box.size = shape_size
			mesh = box
		Shape.SPHERE:
			var sphere := SphereMesh.new()
			var radius := maxf(shape_size.x, shape_size.y) * 0.5
			sphere.radius = radius
			sphere.height = radius * 2.0
			sphere.radial_segments = 20
			sphere.rings = 10
			mesh = sphere
		Shape.CYLINDER:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = maxf(shape_size.x, shape_size.z) * 0.5
			cylinder.bottom_radius = cylinder.top_radius
			cylinder.height = shape_size.y
			cylinder.radial_segments = 20
			mesh = cylinder
		Shape.CAPSULE:
			var capsule := CapsuleMesh.new()
			capsule.radius = maxf(shape_size.x, shape_size.z) * 0.5
			capsule.height = shape_size.y
			capsule.radial_segments = 16
			capsule.rings = 8
			mesh = capsule
		Shape.TORUS:
			var torus := TorusMesh.new()
			torus.inner_radius = maxf(shape_size.x, 0.01) * 0.5
			torus.outer_radius = maxf(shape_size.x, 0.01)
			torus.rings = 16
			torus.ring_segments = 12
			mesh = torus
		Shape.NONE:
			pass
	if mesh == null:
		return
	_shape_instance = MeshInstance3D.new()
	_shape_instance.name = "FXShape"
	_shape_instance.mesh = mesh
	_shape_instance.set_meta("ws_fx_generated", true)
	add_child(_shape_instance, false, Node.INTERNAL_MODE_BACK)
	_material_dirty = true


## flags the material for a rebuild on the next live frame.
func _mark_material_dirty() -> void:
	_material_dirty = true


## the target rechanged: re-capture the base and rebuild materials.
func _on_target_changed() -> void:
	_capture_base()
	_material_dirty = true
	_material_targets.clear()
	_materials.clear()


## collects every mesh under the affected node so the material can be dressed.
func _collect_material_targets() -> void:
	_material_targets.clear()
	var root := _affected_root()
	if root == null:
		return
	_collect_material_targets_from(root)


## walks a subtree adding every mesh instance to the material target list. the
## internal flag matters, because generated shapes and kit meshes are children
## the plain list does not show.
func _collect_material_targets_from(node: Node) -> void:
	if node is MeshInstance3D:
		_material_targets.append(node)
	for child in node.get_children(true):
		_collect_material_targets_from(child)


## updates the dressed materials for this frame, rebuilding when flagged.
func _update_material() -> void:
	if _material_dirty or _material_targets.is_empty():
		_collect_material_targets()
		_material_dirty = false
	for raw_target in _material_targets:
		var mesh_instance := raw_target as MeshInstance3D
		if mesh_instance == null or not is_instance_valid(mesh_instance):
			continue
		var entry := _material_entry(mesh_instance)
		var material := entry.get("mat") as StandardMaterial3D
		if material == null:
			continue
		var base_color: Color = entry.get("base")
		# the effect's own shape always takes its colour from shape_color, while
		# a dressed target keeps the colour its material already had.
		if mesh_instance == _shape_instance:
			base_color = shape_color
			entry["base"] = base_color
		_tune_material(material, base_color)
		if mesh_instance.material_override != material:
			mesh_instance.material_override = material


## returns the cached dressing entry for a mesh: the effect material, the base
## colour it started from, and the material override it replaces.
func _material_entry(mesh_instance: MeshInstance3D) -> Dictionary:
	var key := mesh_instance.get_instance_id()
	var cached: Variant = _materials.get(key)
	if cached is Dictionary and is_instance_valid(cached.get("mat")):
		return cached
	var material: StandardMaterial3D = null
	var base_color := shape_color
	var original: Material = mesh_instance.material_override
	var source: Material = original
	if source == null:
		source = mesh_instance.get_active_material(0)
	if source is StandardMaterial3D:
		var duplicate := (source as StandardMaterial3D).duplicate() \
				as StandardMaterial3D
		if duplicate != null:
			material = duplicate
			base_color = duplicate.albedo_color
	if material == null:
		material = StandardMaterial3D.new()
		material.albedo_texture = _base_texture(mesh_instance)
	var entry := {"mat": material, "base": base_color, "original": original}
	_materials[key] = entry
	return entry


## the texture the mesh started with, kept so tint and glow sit on the art.
func _base_texture(mesh_instance: MeshInstance3D) -> Texture2D:
	var source: Material = mesh_instance.material_override
	if source == null:
		source = mesh_instance.get_active_material(0)
	if source is BaseMaterial3D:
		return (source as BaseMaterial3D).albedo_texture
	return null


## writes this frame's glow, tint and fade values onto one material.
func _tune_material(material: StandardMaterial3D, base_color: Color) -> void:
	var color := base_color
	if tint_enabled:
		color = color * tint_color
	var alpha := 1.0
	if fade_enabled:
		alpha = fade_alpha
		if fade_pulse:
			var wave := 0.5 + 0.5 * sin(_time * fade_pulse_speed * TAU)
			alpha = lerpf(fade_pulse_min, fade_pulse_max, wave)
	if alpha < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(color.r, color.g, color.b, alpha)
	else:
		material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		material.albedo_color = Color(color.r, color.g, color.b, 1.0)
	if glow_enabled:
		material.emission_enabled = true
		material.emission = glow_color
		var energy := glow_energy
		if glow_pulse:
			var wave := 0.5 + 0.5 * sin(_time * glow_pulse_speed * TAU)
			energy = glow_energy * lerpf(glow_pulse_min, glow_pulse_max, wave)
		material.emission_energy_multiplier = energy
	else:
		material.emission_enabled = false
		material.emission_energy_multiplier = 1.0


## gives every dressed mesh back the material it wore before the effect.
func _exit_tree() -> void:
	for key in _materials.keys():
		var entry: Dictionary = _materials[key]
		var mesh_instance := instance_from_id(key) as MeshInstance3D
		if mesh_instance != null and is_instance_valid(mesh_instance):
			mesh_instance.material_override = entry.get("original")
	_materials.clear()
	_material_targets.clear()
