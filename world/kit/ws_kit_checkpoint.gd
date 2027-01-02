# WindShear — a place the player can begin again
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
## a checkpoint is a promise that falling is not the end. when the player walks
## into one, it remembers the spot and lights up; when the player dies, it puts
## them back on their feet there and shouts a signal so health can be restored
## and the story can carry on. a save room, a respawn flag and a race checkpoint
## are all built from this one piece. nothing is preset; the spot, the signals
## and who it carries are set by hand.
##
## like the rest of the studio's logic, a checkpoint only remembers and only
## moves the player while the play tool says a map is live, so editing a map
## never sets a respawn.
@tool
extends Node3D
class_name WSKitCheckpoint

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach it.
const GROUP := "ws_behavior"
## the group the player joins, so the checkpoint can find and move them.
const PLAYER_GROUP := "player"

## how far the checkpoint reaches, in metres.
@export var size := 2.0:
	set(value):
		size = maxf(value, 0.1)
		_refresh()
		_refresh_visual()
## only bodies in this group are remembered and carried.
@export var only_group := "player":
	set(value):
		only_group = value
## where the player is put relative to the checkpoint, in metres.
@export var respawn_offset := Vector3.ZERO:
	set(value):
		respawn_offset = value
## the signal that means the player has died, heard to trigger a respawn.
@export var death_signal := "player_died":
	set(value):
		death_signal = value
## the signal broadcast when the player is put back, for health to restore.
@export var respawn_signal := "respawn":
	set(value):
		respawn_signal = value
## a signal broadcast when the checkpoint is first touched.
@export var checkpoint_signal := "checkpoint":
	set(value):
		checkpoint_signal = value
## the colour of the checkpoint while it is waiting.
@export var color := Color(0.5, 0.55, 0.65, 1.0):
	set(value):
		color = value
		_refresh_visual()
## the colour it turns once it has been touched.
@export var active_color := Color(0.3, 1.0, 0.55, 1.0):
	set(value):
		active_color = value
		_refresh_visual()

var _area: Area3D
var _visual: MeshInstance3D
var _has_point := false
var _respawn_point := Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	_refresh()
	_refresh_visual()


## called when a physics body enters the checkpoint.
func _on_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or not Engine.has_meta(LIVE_KEY):
		return
	if body == null or not _matches(body):
		return
	_has_point = true
	_respawn_point = global_position + respawn_offset
	_light_up()
	if not checkpoint_signal.is_empty():
		_broadcast(checkpoint_signal)


## called by the signal bus; the death signal puts the player back.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if death_signal.is_empty() or signal_name != death_signal:
		return
	if not _has_point:
		return
	_respawn()


## true once the checkpoint has been touched and holds a spot.
func is_active() -> bool:
	return _has_point


## puts the player back on the remembered spot and announces it.
func _respawn() -> void:
	var body := _find_body()
	if body != null:
		body.global_position = _respawn_point
	if not respawn_signal.is_empty():
		_broadcast(respawn_signal)


## true when a body is one this checkpoint carries.
func _matches(body: Node3D) -> bool:
	if only_group.is_empty():
		return true
	return body != null and body.is_in_group(only_group)


## the body this checkpoint moves, found by the group it watches.
func _find_body() -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	var group := only_group if not only_group.is_empty() else PLAYER_GROUP
	return tree.get_first_node_in_group(group) as Node3D


## rebuilds the zone volume when its settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "CheckpointZone"
	_area.set_meta("ws_checkpoint_generated", true)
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


## draws the pillar that marks the checkpoint.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _visual != null and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	var mesh := CylinderMesh.new()
	mesh.top_radius = size * 0.2
	mesh.bottom_radius = size * 0.3
	mesh.height = size * 2.0
	mesh.radial_segments = 12
	_visual = MeshInstance3D.new()
	_visual.name = "CheckpointPillar"
	_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color if not _has_point else active_color
	material.emission_enabled = true
	material.emission = color if not _has_point else active_color
	material.emission_energy_multiplier = 0.6 if not _has_point else 1.4
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_visual.material_override = material
	_visual.position = Vector3(0.0, size, 0.0)
	_visual.set_meta("ws_checkpoint_generated", true)
	add_child(_visual, false, Node.INTERNAL_MODE_BACK)


## recolours the pillar to show the checkpoint has been touched.
func _light_up() -> void:
	if _visual == null or not is_instance_valid(_visual):
		return
	var material := _visual.material_override as StandardMaterial3D
	if material == null:
		return
	material.albedo_color = active_color
	material.emission = active_color
	material.emission_energy_multiplier = 1.4


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)