# WindShear — a zone that notices what walks into and out of it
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
## a sensor is a zone of space that notices when something enters and when
## something leaves. it fires a named signal on each, so stepping on a plate can
## open a door, walking into a room can start music, and leaving can stop it. by
## default it watches for the player, but it can watch for any group or for
## anything at all, and it can fire only once for a one-way trigger. nothing is
## preset; the signals, the size and who it watches are set by hand.
##
## like the rest of the studio's logic, a sensor only speaks while the play tool
## says a map is live, so editing a map never trips its triggers.
@tool
extends Node3D
class_name WSKitSensor

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so signals reach them.
const GROUP := "ws_behavior"

## the signal fired when something enters the zone.
@export var signal_enter := "":
	set(value):
		signal_enter = value
		_refresh()
## the signal fired when something leaves the zone.
@export var signal_exit := "":
	set(value):
		signal_exit = value
		_refresh()
## the group a body must be in to be noticed. empty watches for anything.
@export var only_group := "player":
	set(value):
		only_group = value
		_refresh()
## whether entering fires only the first time, for a one-way trigger.
@export var once := false:
	set(value):
		once = value
		_refresh()
## how far the zone reaches, in metres.
@export var size := 2.0:
	set(value):
		size = maxf(value, 0.1)
		_refresh()

var _area: Area3D
var _entered := false


func _ready() -> void:
	_refresh()


## rebuilds the zone volume when its settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "SensorZone"
	_area.set_meta("ws_sensor_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated zone.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## called when a physics body enters the zone.
func _on_body_entered(body: Node3D) -> void:
	if not _live() or not _matches(body):
		return
	if once and _entered:
		return
	_entered = true
	if not signal_enter.is_empty():
		_broadcast(signal_enter)


## called when a physics body leaves the zone.
func _on_body_exited(body: Node3D) -> void:
	if not _live() or not _matches(body):
		return
	if not signal_exit.is_empty():
		_broadcast(signal_exit)


## true while the play tool says a map is live.
func _live() -> bool:
	return not Engine.is_editor_hint() and Engine.has_meta(LIVE_KEY)


## true when a body is one this sensor watches for.
func _matches(body: Node3D) -> bool:
	if only_group.is_empty():
		return true
	return body != null and body.is_in_group(only_group)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)
