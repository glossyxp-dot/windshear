# WindShear — a barrier that slides open and shut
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
## a door is a way closed and a way open. it blocks the path until a signal
## tells it to move, then it slides aside, and it can slide back on another
## signal or by itself after a wait. a gate, a portcullis, a secret passage and
## a loading-room door are all built from this one piece. it announces itself
## when it opens and when it closes, so the rest of the map can react. nothing
## is preset; the slide, the speed and the signals are set by hand.
##
## like the rest of the studio's logic, a door only moves while the play tool
## says a map is live, so editing a map never slides doors open.
@tool
extends AnimatableBody3D
class_name WSKitDoor

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach it.
const GROUP := "ws_behavior"

## where the door slides to when it opens, relative to where it stands.
@export var open_offset := Vector3(0.0, 4.0, 0.0):
	set(value):
		open_offset = value
## how fast the door slides, in metres per second.
@export var speed := 3.0:
	set(value):
		speed = maxf(value, 0.0)
## seconds the door waits open before sliding shut again. zero stays open.
@export var auto_close_time := 0.0:
	set(value):
		auto_close_time = maxf(value, 0.0)
## whether the door begins already open.
@export var starts_open := false:
	set(value):
		starts_open = value
## a signal that slides the door open.
@export var open_signal := "":
	set(value):
		open_signal = value
## a signal that slides the door shut.
@export var close_signal := "":
	set(value):
		close_signal = value
## a signal that flips the door between open and shut.
@export var toggle_signal := "":
	set(value):
		toggle_signal = value
## a signal broadcast when the door is told to open.
@export var opened_signal := "":
	set(value):
		opened_signal = value
## a signal broadcast when the door is told to close.
@export var closed_signal := "":
	set(value):
		closed_signal = value
## how wide, tall and thick the door is, in metres.
@export var door_size := Vector3(2.0, 3.0, 0.5):
	set(value):
		door_size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.1),
			maxf(value.z, 0.1))
		_refresh()
		_refresh_visual()
## the colour of the door.
@export var color := Color(0.45, 0.4, 0.35, 1.0):
	set(value):
		color = value
		_refresh_visual()

var _open := false
var _closed_position := Vector3.ZERO
var _captured := false
var _auto_close_left := 0.0
var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group(GROUP)
	# the door drives its own transform, so the node owns it rather than the
	# physics server; this is what lets it slide and still block the way.
	sync_to_physics = false
	_refresh()
	_refresh_visual()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not _captured:
		_captured = true
		_closed_position = global_position
		_open = starts_open
		if _open:
			global_position = _closed_position + open_offset
		return
	if _open and auto_close_time > 0.0:
		_auto_close_left -= delta
		if _auto_close_left <= 0.0:
			_set_open(false)
	_slide(delta)


## called by the signal bus; a matching signal opens, closes or flips the door.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not open_signal.is_empty() and signal_name == open_signal:
		_set_open(true)
	elif not close_signal.is_empty() and signal_name == close_signal:
		_set_open(false)
	elif not toggle_signal.is_empty() and signal_name == toggle_signal:
		_set_open(not _open)


## true while the door is on its way open or standing open.
func is_open() -> bool:
	return _open


## changes the door's state, starts the auto-close wait, and announces it.
func _set_open(open: bool) -> void:
	if _open == open:
		return
	_open = open
	if open:
		if auto_close_time > 0.0:
			_auto_close_left = auto_close_time
		if not opened_signal.is_empty():
			_broadcast(opened_signal)
	else:
		if not closed_signal.is_empty():
			_broadcast(closed_signal)


## slides toward whichever end the door is meant for.
func _slide(delta: float) -> void:
	var target := _closed_position + open_offset if _open else _closed_position
	var to_target := target - global_position
	var distance := to_target.length()
	var step := speed * delta
	if step >= distance:
		global_position = target
	elif distance > 0.0001:
		global_position += to_target / distance * step


## builds the collision shape that blocks the way.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_shape()
	var shape := CollisionShape3D.new()
	shape.name = "DoorShape"
	var box := BoxShape3D.new()
	box.size = door_size
	shape.shape = box
	_shape = shape
	add_child(_shape, false, Node.INTERNAL_MODE_BACK)


## removes the generated collision shape.
func _clear_shape() -> void:
	if _shape != null and is_instance_valid(_shape):
		_shape.queue_free()
	_shape = null


## draws the box the door appears as.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _mesh != null and is_instance_valid(_mesh):
		_mesh.queue_free()
	_mesh = null
	var mesh := BoxMesh.new()
	mesh.size = door_size
	_mesh = MeshInstance3D.new()
	_mesh.name = "DoorMesh"
	_mesh.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	_mesh.material_override = material
	add_child(_mesh, false, Node.INTERNAL_MODE_BACK)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)