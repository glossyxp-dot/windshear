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
	SET_VARIABLE,
	SAVE_GAME,
	LOAD_GAME,
}

## how a behavior's condition compares a stored variable to a value.
enum Op {
	EQUALS,
	NOT_EQUALS,
	GREATER,
	LESS,
	GREATER_EQUALS,
	LESS_EQUALS,
}

## the event names in enum order, for dropdowns and saved scenes.
const EVENT_NAMES := ["start", "timer", "touch", "signal"]
## the action names in enum order, for dropdowns and saved scenes.
const ACTION_NAMES := ["none", "hide", "show", "move to", "set speed",
	"emit signal", "set variable", "save game", "load game"]
## the comparison names in enum order, for dropdowns.
const OP_NAMES := ["==", "!=", ">", "<", ">=", "<="]
## the group every behavior joins, so signals can reach all of them.
const GROUP := "ws_behavior"
## the world metadata key the shared game-state dictionary lives under.
const STATE_KEY := "ws_game_state"
## the save and load helper, so a behavior can persist the game state.
const GameSave := preload("res://world/kit/ws_game_save.gd")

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
@export_category("Logic")
## the game-state variable this behavior checks before it fires. empty means
## there is no condition and the behavior always fires. this is what turns a
## plain trigger into a rule: "only open the door if has_key is true".
@export var condition_var := "":
	set(value):
		condition_var = value
		_refresh()
## how the stored variable is compared to the condition value.
@export var condition_op: Op = Op.EQUALS:
	set(value):
		condition_op = value
		_refresh()
## the value the variable is compared against. a number, true or false is
## stored with that type; anything else is stored as text.
@export var condition_value := "":
	set(value):
		condition_value = value
		_refresh()
## the game-state variable a "set variable" action writes.
@export var set_var_name := "":
	set(value):
		set_var_name = value
		_refresh()
## the value a "set variable" action stores.
@export var set_var_value := "":
	set(value):
		set_var_value = value
		_refresh()
## the file a "save game" or "load game" action reads and writes.
@export var save_file := "user://saves/checkpoint.json":
	set(value):
		save_file = value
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


## runs the action and then broadcasts signal_out, but only when the condition
## holds. a failed condition means the behavior stays completely silent.
func _fire() -> void:
	if _firing:
		return
	if not _condition_met():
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
		Action.SET_VARIABLE:
			if not set_var_name.is_empty():
				_state()[set_var_name] = _parse_value(set_var_value)
		Action.SAVE_GAME:
			GameSave.save_to_file(save_file, _state())
		Action.LOAD_GAME:
			var loaded := GameSave.load_state_from_file(save_file)
			if not loaded.is_empty():
				_state().clear()
				for key in loaded.keys():
					_state()[key] = loaded[key]
		Action.NONE:
			pass


## the shared game-state dictionary for the running map. every behavior reads and
## writes the same dictionary, so one behavior's flag is another behavior's
## condition. it lives on the scene root and is created the first time it is used.
func _state() -> Dictionary:
	var world := _world_root()
	if world == null:
		return {}
	var existing: Variant = world.get_meta(STATE_KEY)
	if existing is Dictionary:
		return existing as Dictionary
	var fresh := {}
	world.set_meta(STATE_KEY, fresh)
	return fresh


## the top of the running scene, where the shared game state lives.
func _world_root() -> Node:
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene
	var node: Node = self
	while node.get_parent() != null:
		node = node.get_parent()
	return node


## true when the behavior's condition holds. an empty condition_var always
## holds, so behaviors without a condition fire exactly as they did before.
func _condition_met() -> bool:
	if condition_var.is_empty():
		return true
	var state := _state()
	if not state.has(condition_var):
		return false
	return _compare(state[condition_var], condition_op,
		_parse_value(condition_value))


## compares a stored value to an expected one. numbers compare numerically,
## everything else compares as text, and == / != also work on booleans.
func _compare(actual: Variant, op: Op, expected: Variant) -> bool:
	var actual_number := actual is int or actual is float
	var expected_number := expected is int or expected is float
	if actual_number and expected_number:
		var a := float(actual)
		var b := float(expected)
		match op:
			Op.EQUALS:
				return is_equal_approx(a, b)
			Op.NOT_EQUALS:
				return not is_equal_approx(a, b)
			Op.GREATER:
				return a > b
			Op.LESS:
				return a < b
			Op.GREATER_EQUALS:
				return a >= b
			Op.LESS_EQUALS:
				return a <= b
		return false
	var a_text := str(actual)
	var b_text := str(expected)
	match op:
		Op.EQUALS:
			return a_text == b_text
		Op.NOT_EQUALS:
			return a_text != b_text
		_:
			return false


## turns typed text into the value a variable stores: a whole number, a decimal,
## true or false, or plain text.
func _parse_value(raw: String) -> Variant:
	var text := raw.strip_edges()
	if text.is_valid_int():
		return int(text)
	if text.is_valid_float():
		return float(text)
	if text.to_lower() == "true":
		return true
	if text.to_lower() == "false":
		return false
	return text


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
