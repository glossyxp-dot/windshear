# WindShear — a climbable ladder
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
## a ladder the player climbs by walking into it and holding forward.
##
## the node carries a box volume and a simple built-in mesh made of two rails
## and a stack of rungs. the mesh is internal, so the saved scene stays a
## handful of numbers. the movement controller finds ladders through the
## `ws_ladder` group and drives the vertical motion.
@tool
extends Node3D
class_name WSKitLadder

## the surface helper.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the runtime model loader, for a custom ladder model.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")

## the width, height and depth of the climb volume, in metres.
@export var size := Vector3(1.2, 4.0, 0.3):
	set(value):
		size = Vector3(maxf(value.x, 0.2), maxf(value.y, 0.5), maxf(value.z, 0.05))
		_refresh()

## how fast the player climbs, in metres per second.
@export var climb_speed := 4.0:
	set(value):
		climb_speed = maxf(value, 0.5)
		_refresh()

## the colour of the ladder rails.
@export var color := Color(0.86, 0.72, 0.5, 1.0):
	set(value):
		color = value
		_refresh()

## the wood texture the ladder wears.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := \
	"res://assets/textures/cc0_wood.jpg":
	set(value):
		texture_path = value
		_refresh()

## a custom ladder model. when set it replaces the built-in rails and rungs.
@export_file("*.glb", "*.gltf", "*.obj") var model_path := "":
	set(value):
		model_path = value
		_refresh()

## how big the custom ladder model is drawn.
@export var model_scale := Vector3.ONE:
	set(value):
		model_scale = Vector3(maxf(value.x, 0.01), maxf(value.y, 0.01),
			maxf(value.z, 0.01))
		_refresh()

## the gap between two rungs, in metres.
@export var rung_spacing := 0.4:
	set(value):
		rung_spacing = clampf(value, 0.12, 2.0)
		_refresh()


func _ready() -> void:
	add_to_group("ws_ladder")
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	if size.y <= 0.0:
		return
	var used_model := false
	if not model_path.is_empty():
		var model := ModelLoader.build(model_path)
		if model != null:
			add_child(model, false, Node.INTERNAL_MODE_BACK)
			model.set_meta("ws_kit_generated", true)
			model.scale = model_scale
			used_model = true
	if not used_model:
		var rail_width := maxf(size.x * 0.08, 0.05)
		var material: Material = Surface.make_material(color)
		if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
			material = Surface.make_textured_material(texture_path, color, false, 1.0)
		for side in [-1.0, 1.0]:
			var rail := _make_box(Vector3(rail_width, size.y, size.z * 0.5))
			rail.position = Vector3(side * (size.x * 0.5 - rail_width * 0.5),
				size.y * 0.5, 0.0)
			rail.material_override = material
		var count := maxi(1, int(floor(size.y / rung_spacing)))
		for i in count + 1:
			var y := minf(float(i) * rung_spacing, size.y)
			var rung := _make_box(Vector3(size.x, rail_width, size.z * 0.35))
			rung.position = Vector3(0.0, y, 0.0)
			rung.material_override = material

	# the ladder is solid: the player can stand against either face and climb.
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	body.set_meta("ws_kit_generated", true)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size.x, size.y, maxf(size.z * 0.5, 0.12))
	collision.shape = box_shape
	collision.position = Vector3(0.0, size.y * 0.5, 0.0)
	body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
	collision.set_meta("ws_kit_generated", true)


## makes one internal mesh box.
func _make_box(box_size: Vector3) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh_instance.mesh = box
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_kit_generated", true)
	return mesh_instance


## removes the generated mesh pieces.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
