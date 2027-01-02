# WindShear — an object that takes damage and comes apart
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
## a breakable is an object that takes damage and comes apart: a crate, a barrel,
## a window, a block of ice. it wears a pool of health like anything else, so a
## shot, a hazard or anything else that deals damage through the studio's usual
## pipeline can wear it down. when the pool runs dry it shatters: it vanishes,
## can leave something else in its place, and announces itself with a signal so
## the map can react. it is a solid physics body, so a projectile's strike zone
## finds it and hurts it for real. nothing is preset; the strength, the shape and
## the drop are set by hand.
##
## like the rest of the studio's logic, a breakable only breaks while the play
## tool says a map is live, so editing a map never shatters anything.
@tool
extends StaticBody3D
class_name WSKitBreakable

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach it.
const GROUP := "ws_behavior"

## the most hit points this can hold.
@export var max_health := 30.0:
	set(value):
		max_health = maxf(value, 1.0)
		_refresh_health()
## how wide, tall and deep this is, in metres.
@export var size := Vector3(1.0, 1.0, 1.0):
	set(value):
		size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.1), maxf(value.z, 0.1))
		_refresh_shape()
		_refresh_visual()
## the colour of the object.
@export var color := Color(0.62, 0.47, 0.3, 1.0):
	set(value):
		color = value
		_refresh_visual()
## a signal broadcast when this shatters.
@export var break_signal := "broke":
	set(value):
		break_signal = value
## a scene dropped in its place when it shatters.
@export_file("*.tscn") var drop_on_break := "":
	set(value):
		drop_on_break = value

var _health: WSKitHealth
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _broken := false


func _ready() -> void:
	# note: this piece only broadcasts; it never listens for signals, so it does
	# not join the behavior group (joining without a receive_signal would make
	# every broadcast try to call a method this node does not have).
	_refresh_shape()
	_refresh_visual()
	_refresh_health()
	set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if _health != null and _health.is_dead() and not _broken:
		_break()


## true once this has shattered.
func is_broken() -> bool:
	return _broken


## shatters this: announce it, drop what was set, and vanish.
func _break() -> void:
	_broken = true
	set_process(false)
	if not break_signal.is_empty():
		_broadcast(break_signal)
	_drop()
	if not Engine.is_editor_hint():
		queue_free()


## places the drop scene, if one was chosen.
func _drop() -> void:
	if drop_on_break.is_empty() or not ResourceLoader.exists(drop_on_break):
		return
	var resource := ResourceLoader.load(drop_on_break)
	if not (resource is PackedScene):
		return
	var instance := (resource as PackedScene).instantiate()
	if not (instance is Node3D):
		instance.free()
		return
	var parent := get_parent()
	if parent == null:
		instance.free()
		return
	parent.add_child(instance)
	(instance as Node3D).global_position = global_position


## builds the collision shape that makes this a solid, strikeable body.
func _refresh_shape() -> void:
	if not is_inside_tree():
		return
	if _shape != null and is_instance_valid(_shape):
		_shape.queue_free()
	_shape = CollisionShape3D.new()
	_shape.name = "BreakableShape"
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	add_child(_shape, false, Node.INTERNAL_MODE_BACK)


## draws the box this appears as.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _mesh != null and is_instance_valid(_mesh):
		_mesh.queue_free()
	_mesh = MeshInstance3D.new()
	_mesh.name = "BreakableMesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	_mesh.material_override = material
	add_child(_mesh, false, Node.INTERNAL_MODE_BACK)


## fastens the health pool that takes the damage.
func _refresh_health() -> void:
	if not is_inside_tree():
		return
	if _health != null and is_instance_valid(_health):
		_health.queue_free()
	_health = null
	if Engine.is_editor_hint():
		return
	if max_health <= 0.0:
		return
	var health := WSKitHealth.new()
	health.name = "BreakableHealth"
	health.max_health = max_health
	health.health = max_health
	# the breakable itself vanishes when the pool runs dry; the health node is
	# only the pool, so it lingers for the breakable to notice and act.
	health.destroy_on_death = false
	health.flash_on_hit = true
	_health = health
	add_child(_health, false, Node.INTERNAL_MODE_BACK)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)