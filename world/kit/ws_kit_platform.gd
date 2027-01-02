# WindShear — a platform that travels and carries whatever rides it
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
## a moving platform is a floor that will not stay put. it travels between two
## points you name, rests at each end for a moment, and turns around. because it
## is a true physics body built for carrying, anything standing on it travels
## with it. an elevator, a drawbridge and a floating island are all built from
## this one piece. nothing is preset; the two ends, the speed and the rest are
## set by hand.
##
## like the rest of the studio's logic, a platform only travels while the play
## tool says a map is live, so editing a map never sets floors adrift.
@tool
extends AnimatableBody3D
class_name WSKitPlatform

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"

## the first end of the journey, in world space.
@export var point_a := Vector3.ZERO:
	set(value):
		point_a = value
## the second end of the journey, in world space.
@export var point_b := Vector3(10.0, 0.0, 0.0):
	set(value):
		point_b = value
## how fast the platform travels, in metres per second.
@export var speed := 4.0:
	set(value):
		speed = maxf(value, 0.0)
## seconds the platform rests at each end before turning around.
@export var pause_time := 1.0:
	set(value):
		pause_time = maxf(value, 0.0)
## how wide, tall and deep the platform is, in metres.
@export var platform_size := Vector3(4.0, 0.5, 4.0):
	set(value):
		platform_size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.1),
			maxf(value.z, 0.1))
		_refresh()
		_refresh_visual()
## the colour of the platform.
@export var color := Color(0.5, 0.55, 0.6, 1.0):
	set(value):
		color = value
		_refresh_visual()

var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _to_b := true
var _pause_left := 0.0


func _ready() -> void:
	# the platform drives its own transform each frame, so the node owns it
	# rather than the physics server; this is what lets it travel and carry.
	sync_to_physics = false
	_refresh()
	_refresh_visual()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if speed <= 0.0:
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	_travel(delta)


## moves toward the far end, and turns around and rests on arrival.
func _travel(delta: float) -> void:
	var target := point_b if _to_b else point_a
	var to_target := target - global_position
	var distance := to_target.length()
	var step := speed * delta
	if step >= distance:
		global_position = target
		_to_b = not _to_b
		_pause_left = pause_time
	elif distance > 0.0001:
		global_position += to_target / distance * step


## builds the collision shape that riders stand on.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_shape()
	var shape := CollisionShape3D.new()
	shape.name = "PlatformShape"
	var box := BoxShape3D.new()
	box.size = platform_size
	shape.shape = box
	_shape = shape
	add_child(_shape, false, Node.INTERNAL_MODE_BACK)


## removes the generated collision shape.
func _clear_shape() -> void:
	if _shape != null and is_instance_valid(_shape):
		_shape.queue_free()
	_shape = null


## draws the box the platform appears as.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _mesh != null and is_instance_valid(_mesh):
		_mesh.queue_free()
	_mesh = null
	var mesh := BoxMesh.new()
	mesh.size = platform_size
	_mesh = MeshInstance3D.new()
	_mesh.name = "PlatformMesh"
	_mesh.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	_mesh.material_override = material
	add_child(_mesh, false, Node.INTERNAL_MODE_BACK)