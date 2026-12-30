# WindShear — a model the designer put in the room
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
# more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## a model in the room: something the designer imported.
##
## the kit blocks are boxes the engine builds from four numbers. this is the other
## kind of piece: a mesh that came from a file. the file is copied into
## `assets/models/` and the scene keeps a note of where it is. the model follows
## the section everywhere it goes.
##
## the model itself is loaded when the piece loads, in the editor and in the game.
## it is an internal child. the scene file stays a handful of numbers that can be
## read at a glance.
@tool
extends Node3D
class_name WSKitProp

## the runtime model loader, for glide/gltf/obj files the editor has not imported.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")
## the surface shader helper, for a texture override.
const WsSurface := preload("res://addons/windshear/render/ws_surface.gd")

## the model file, relative to the project.
##
## a `.glb` or `.gltf` is a scene and is instantiated. an `.obj` is a mesh
## and is put in a mesh instance. either way the designer does not have to
## know which one they picked.
@export_file("*.glb", "*.gltf", "*.obj") var model_path := "":
	set(value):
		model_path = value
		_refresh()

## how big the model is, as a multiple of what the file says.
@export var model_scale := Vector3.ONE:
	set(value):
		model_scale = value
		_refresh()

## whether the player can walk into this.
@export var solid := false:
	set(value):
		solid = value
		_refresh()

## whether the piece is a loose physics prop instead of a fixed obstacle.
@export var rigid := false:
	set(value):
		rigid = value
		_refresh()

## the mass of a rigid physics prop, in kilograms.
@export var mass := 5.0:
	set(value):
		mass = maxf(value, 0.01)
		_refresh()

## the friction of a rigid physics prop.
@export var friction := 0.8:
	set(value):
		friction = clampf(value, 0.0, 1.0)
		_refresh()

## how bouncy a rigid physics prop is.
@export var bounce := 0.0:
	set(value):
		bounce = clampf(value, 0.0, 1.0)
		_refresh()

## the box the player bumps into, in metres.
##
## this is a plain box and not the shape of the model. a collision shape that
## follows every triangle of an imported mesh is slow. it is almost never what a
## level designer means.
@export var collision_size := Vector3(1.0, 1.0, 1.0):
	set(value):
		collision_size = Vector3(
			maxf(value.x, 0.05),
			maxf(value.y, 0.05),
			maxf(value.z, 0.05))
		_refresh()

## whether the model is drawn.
@export var visible_model := true:
	set(value):
		visible_model = value
		_refresh()

## a texture the designer put on the model, overriding its own material.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## how many times the override texture repeats on the model.
@export var texture_tiling := 0.5:
	set(value):
		texture_tiling = clampf(value, 0.01, 64.0)
		_refresh()

## a colour multiplied into the override texture.
@export var texture_tint := Color.WHITE:
	set(value):
		texture_tint = value
		_refresh()

## the override texture's target resolution in pixels. zero keeps its own size.
@export var texture_resolution := 0:
	set(value):
		texture_resolution = clampi(value, 0, 4096)
		_refresh()


func _ready() -> void:
	_refresh()


## rebuilds the model and the body from the current numbers.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	if not model_path.is_empty():
		var model := ModelLoader.build(model_path)
		if model != null:
			add_child(model, false, Node.INTERNAL_MODE_BACK)
			model.set_meta("ws_kit_generated", true)
			model.scale = model_scale
			model.visible = visible_model
			if not texture_path.is_empty():
				_apply_texture_override(model)

	if not solid:
		return

	var body: PhysicsBody3D = null
	if rigid:
		var loose := RigidBody3D.new()
		loose.name = "Body"
		loose.collision_layer = 1
		loose.collision_mask = 1
		loose.mass = mass
		var physics_material := PhysicsMaterial.new()
		physics_material.friction = friction
		physics_material.bounce = bounce
		loose.physics_material_override = physics_material
		body = loose
	else:
		var fixed := StaticBody3D.new()
		fixed.name = "Body"
		fixed.collision_layer = 1
		fixed.collision_mask = 1
		body = fixed
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	body.set_meta("ws_kit_generated", true)

	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	var box := BoxShape3D.new()
	box.size = collision_size
	collision.shape = box
	body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
	collision.set_meta("ws_kit_generated", true)


## puts the override texture on every mesh below the model.
func _apply_texture_override(node: Node) -> void:
	var material := WsSurface.make_textured_material(texture_path, texture_tint, false,
		texture_tiling, texture_resolution)
	_apply_material(node, material)


## walks the model tree and overrides every mesh material.
func _apply_material(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_material(child, material)


## removes the generated children.
##
## the flag matters. the model and the body are internal children, and the
## plain list does not show them.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
