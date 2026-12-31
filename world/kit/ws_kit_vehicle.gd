# WindShear — a moving rideable vehicle platform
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
## a vehicle body the designer can place: a solid box that drives back and
## forth along its local Z axis, carrying whatever is standing on it. the mesh
## and the body are internal, so the scene stays a handful of numbers.
@tool
extends Node3D
class_name WSKitVehicle

## the surface helper.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the runtime model loader, for an imported car model.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")

## the size of the vehicle box, in metres.
@export var size := Vector3(2.0, 1.0, 4.0):
	set(value):
		size = Vector3(maxf(value.x, 0.2), maxf(value.y, 0.2), maxf(value.z, 0.2))
		_refresh()

## how fast it drives, in metres per second.
@export var drive_speed := 4.0:
	set(value):
		drive_speed = maxf(value, 0.0)
		_refresh()

## how far it drives from its starting place before turning around.
@export var travel_distance := 6.0:
	set(value):
		travel_distance = maxf(value, 0.0)
		_refresh()

## whether it drives by itself.
@export var auto_drive := true:
	set(value):
		auto_drive = value
		_refresh()

## whether the player can stand on it.
@export var solid := true:
	set(value):
		solid = value
		_refresh()

## the colour of the vehicle body.
@export var color := Color(0.34, 0.42, 0.52, 1.0):
	set(value):
		color = value
		_refresh()

## an imported car model. when set it replaces the built-in box mesh.
@export_file("*.glb", "*.gltf", "*.obj") var model_path := "":
	set(value):
		model_path = value
		_refresh()

## how big the car model is drawn.
## visual logic wiring: target node name and the action it runs.
@export_category("Trigger wiring")
@export var trigger_target := ""
@export var trigger_action := ""
@export var trigger_value := ""

@export var model_scale := Vector3.ONE:
	set(value):
		model_scale = Vector3(maxf(value.x, 0.01), maxf(value.y, 0.01),
			maxf(value.z, 0.01))
		_refresh()

var _start := Vector3.ZERO
var _direction := 1.0
var _initialized := false


func _ready() -> void:
	_start = position
	_initialized = true
	_refresh()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not auto_drive or travel_distance <= 0.0:
		return
	if not _initialized:
		_start = position
		_initialized = true
	var offset := (position - _start).dot(global_transform.basis.z.normalized())
	if offset >= travel_distance:
		_direction = -1.0
	elif offset <= -travel_distance:
		_direction = 1.0
	var axis := global_transform.basis.z.normalized()
	position += axis * drive_speed * _direction * delta


## rebuilds the vehicle mesh and body.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	var used_model := false
	if not model_path.is_empty():
		var model := ModelLoader.build(model_path)
		if model != null:
			add_child(model, false, Node.INTERNAL_MODE_BACK)
			model.set_meta("ws_kit_generated", true)
			model.scale = model_scale
			used_model = true
	if not used_model:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "Mesh"
		var box := BoxMesh.new()
		box.size = size
		mesh_instance.mesh = box
		mesh_instance.material_override = Surface.make_material(color)
		add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
		mesh_instance.set_meta("ws_kit_generated", true)
	if not solid:
		return
	var body := AnimatableBody3D.new()
	body.name = "Body"
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	body.set_meta("ws_kit_generated", true)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
	collision.set_meta("ws_kit_generated", true)


## removes the generated children.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
