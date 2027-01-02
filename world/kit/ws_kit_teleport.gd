# WindShear — a doorway that moves whatever walks through it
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
## a teleport is a doorway: whatever walks into it is moved somewhere else. the
## destination is any node you name, plus an offset, so a warp pad, a door to
## another room and a respawn point are all built from this one piece. it can
## watch for one group or for anyone, wait a moment between jumps so it does not
## bounce, and shout a signal when it moves something. nothing is preset; the
## destination, the group and the wait are set by hand.
##
## like the rest of the studio's logic, a teleport only moves things while the
## play tool says a map is live, so editing a map never warps anyone.
@tool
extends Node3D
class_name WSKitTeleport

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach them.
const GROUP := "ws_behavior"

## the node whatever is teleported is moved to, found by name.
@export var destination_name := "":
	set(value):
		destination_name = value
		_refresh()
## where the teleport lands relative to the destination, in metres.
@export var offset := Vector3.ZERO:
	set(value):
		offset = value
		_refresh()
## only bodies in this group are moved. the player is the usual choice.
@export var only_group := "player":
	set(value):
		only_group = value
		_refresh()
## a signal broadcast when something is teleported.
@export var teleport_signal := "":
	set(value):
		teleport_signal = value
		_refresh()
## seconds the teleport waits before it can move something again.
@export var cooldown := 0.5:
	set(value):
		cooldown = maxf(value, 0.0)
		_refresh()
## how far the teleport reaches, in metres.
@export var size := 1.5:
	set(value):
		size = maxf(value, 0.1)
		_refresh()
## the colour of the teleport's glowing ring.
@export var color := Color(0.4, 0.7, 1.0, 0.4):
	set(value):
		color = value
		_refresh_visual()

var _area: Area3D
var _visual: MeshInstance3D
var _cooldown_left := 0.0


func _ready() -> void:
	_refresh()
	_refresh_visual()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if _cooldown_left > 0.0:
		_cooldown_left -= delta


## called when a physics body enters the teleport.
func _on_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or not Engine.has_meta(LIVE_KEY):
		return
	if body == null or not _matches(body):
		return
	if _cooldown_left > 0.0:
		return
	var destination := _resolve_destination()
	if destination == null:
		return
	body.global_position = destination.global_position + offset
	_cooldown_left = cooldown
	if not teleport_signal.is_empty():
		_broadcast(teleport_signal)


## true when a body is one this teleport moves.
func _matches(body: Node3D) -> bool:
	if only_group.is_empty():
		return true
	return body != null and body.is_in_group(only_group)


## finds the destination node by name under the current scene.
func _resolve_destination() -> Node3D:
	if destination_name.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var found := tree.current_scene.find_child(destination_name, true, false)
	return found as Node3D


## rebuilds the zone volume when its settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "TeleportZone"
	_area.set_meta("ws_teleport_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated zone.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## draws the glowing ring that marks the teleport.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _visual != null and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(size - 0.15, 0.05)
	mesh.outer_radius = size
	mesh.rings = 24
	mesh.ring_segments = 12
	_visual = MeshInstance3D.new()
	_visual.name = "TeleportRing"
	_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	_visual.material_override = material
	_visual.rotation_degrees.x = 90.0
	_visual.position = Vector3(0.0, size * 0.5, 0.0)
	_visual.set_meta("ws_teleport_generated", true)
	add_child(_visual, false, Node.INTERNAL_MODE_BACK)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)