# WindShear — a from-scratch logic entity that makes a map react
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
## a behavior is a from-scratch logic entity. the designer gives it one rule:
## when an event happens, do an action, and optionally fire a named signal.
## events are start, a repeating timer, a touch volume, or a named signal.
## actions hide, show, move, set speed, or emit a signal. wiring behaviors
## together by signal name is how a door opens a lift or a trigger fires an
## event: one behavior emits, the others listen.
##
## behaviors never run on their own. the play tool raises a global flag while a
## map is live, and a behavior only acts while that flag is up, so the map
## editor and the shipped game are untouched. nothing here is preset: the
## designer picks the event, the action and the signal names by hand.
@tool
extends Node3D
class_name WSKitBehavior

## what makes a behavior fire.
enum Event {
	START,
	TIMER,
	TOUCH,
	SIGNAL,
}

## what a behavior does when it fires.
enum Action {
	NONE,
	HIDE,
	SHOW,
	MOVE_TO,
	SET_SPEED,
	EMIT,
}

## the event names in enum order, for dropdowns and saved scenes.
const EVENT_NAMES := ["start", "timer", "touch", "signal"]
## the action names in enum order, for dropdowns and saved scenes.
const ACTION_NAMES := ["none", "hide", "show", "move to", "set speed", "emit signal"]
## the group every behavior joins, so signals can reach all of them.
const GROUP := "ws_behavior"

## whether this behavior takes part at all.
@export var enabled := true:
	set(value):
		enabled = value
		_refresh()
## what makes it fire.
@export var event: Event = Event.TIMER:
	set(value):
		event = value
		_refresh()
## seconds between timer fires.
@export var interval := 2.0:
	set(value):
		interval = maxf(value, 0.05)
		_refresh()
## the signal name this behavior waits for, when the event is signal.
@export var signal_in := "":
	set(value):
		signal_in = value
		_refresh()
## the signal name this behavior fires when it acts.
@export var signal_out := "":
	set(value):
		signal_out = value
		_refresh()
## what it does when it fires.
@export var action: Action = Action.NONE:
	set(value):
		action = value
		_refresh()
## the node it acts on, found by name under the map.
@export var target := "":
	set(value):
		target = value
		_refresh()
## where a move-to action sends the target.
@export var move_to := Vector3.ZERO:
	set(value):
		move_to = value
		_refresh()
## the speed a set-speed action gives the target.
@export var speed := 1.0:
	set(value):
		speed = value
		_refresh()
## how far the touch volume reaches, in metres.
@export var touch_size := 2.0:
	set(value):
		touch_size = maxf(value, 0.1)
		_refresh()

var _time := 0.0
var _started := false
var _last_cycle := 0
var _area: Area3D
var _touched := false
var _firing := false


func _ready() -> void:
	add_to_group(GROUP)
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if not enabled:
		return
	if Engine.is_editor_hint():
		return
	# behaviors only act while the play tool says a map is live.
	if not Engine.has_meta("ws_behaviors_live"):
		return
	_time += delta
	match event:
		Event.START:
			if not _started:
				_started = true
				_fire()
		Event.TIMER:
			var cycle := int(floor(_time / interval))
			if cycle != _last_cycle:
				_last_cycle = cycle
				_fire()
		Event.TOUCH:
			if _touched:
				_touched = false
				_fire()
		Event.SIGNAL:
			pass


## called by the signal bus when a named signal is broadcast. a behavior waits
## for its own signal_in and fires when it hears it.
func receive_signal(signal_name: String) -> void:
	if not enabled or _firing:
		return
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta("ws_behaviors_live"):
		return
	if signal_in.is_empty() or signal_name != signal_in:
		return
	_fire()


## runs the action and then broadcasts signal_out, if both are set.
func _fire() -> void:
	if _firing:
		return
	_firing = true
	_run_action()
	if not signal_out.is_empty():
		_broadcast(signal_out)
	_firing = false


## performs the chosen action on the chosen target.
func _run_action() -> void:
	match action:
		Action.HIDE:
			var hide_target := _resolve_target()
			if hide_target != null:
				hide_target.visible = false
		Action.SHOW:
			var show_target := _resolve_target()
			if show_target != null:
				show_target.visible = true
		Action.MOVE_TO:
			var move_target := _resolve_target() as Node3D
			if move_target != null:
				move_target.global_position = move_to
		Action.SET_SPEED:
			var speed_target := _resolve_target()
			if speed_target != null:
				_set_speed(speed_target, speed)
		Action.EMIT:
			pass
		Action.NONE:
			pass


## gives a vehicle, sky actor or particle effect a new speed, whichever it is.
func _set_speed(node: Node, value: float) -> void:
	if node is WSKitVehicle:
		(node as WSKitVehicle).drive_speed = value
	elif node.get("speed") != null:
		node.set("speed", value)


## broadcasts a named signal to every behavior in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)


## finds the target node by name under the current scene.
func _resolve_target() -> Node:
	if target.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.find_child(target, true, false)


## rebuilds the touch volume when the event or its size changes.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if event != Event.TOUCH or Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "TouchVolume"
	_area.set_meta("ws_behavior_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = touch_size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated touch volume.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## marks a touch when a physics body enters the volume.
func _on_body_entered(_body: Node3D) -> void:
	_touched = true
