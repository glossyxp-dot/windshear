# WindShear — behaviors make the map react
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
## a behavior is a from-scratch logic entity: an event, an action and a signal
## name. these checks prove the four events fire, that signals wire one behavior
## to another, and that nothing runs unless the play tool says a map is live.
## the gate is what keeps the map editor and the shipped game untouched.
extends "res://tests/ws_test.gd"

## the behavior entity.
const Behavior := preload("res://world/kit/ws_kit_behavior.gd")


func suite_name() -> String:
	return "behaviors make the map react"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_behavior_is_blank()
	_test_the_event_and_action_names()
	_test_the_gate_holds_when_no_map_is_live(scene)
	_test_a_timer_fires_after_its_interval(scene)
	_test_a_signal_wires_two_behaviors(scene)
	_test_touch_fires_when_a_body_enters(scene)
	_test_move_to_moves_a_target(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new behavior is enabled, on a timer, and does nothing yet.
func _test_a_new_behavior_is_blank() -> void:
	heading("a new behavior starts from scratch")
	var behavior := Behavior.new()
	ok(behavior.enabled, "a new behavior is enabled")
	same(int(behavior.event), int(Behavior.Event.TIMER),
		"a new behavior starts on the timer event")
	same(int(behavior.action), int(Behavior.Action.NONE),
		"a new behavior starts with no action")
	text(behavior.signal_in, "", "a new behavior listens for no signal")
	text(behavior.signal_out, "", "a new behavior fires no signal")
	behavior.free()


## the dropdown names line up with the enum order.
func _test_the_event_and_action_names() -> void:
	heading("the event and action names line up")
	same(Behavior.EVENT_NAMES.size(), Behavior.Event.size(),
		"there is one name per event")
	same(Behavior.ACTION_NAMES.size(), Behavior.Action.size(),
		"there is one name per action")
	text(str(Behavior.EVENT_NAMES[int(Behavior.Event.SIGNAL)]), "signal",
		"the signal event is named signal")
	text(str(Behavior.ACTION_NAMES[int(Behavior.Action.MOVE_TO)]), "move to",
		"the move action is named move to")


## with no live map the behavior never acts, even past its interval.
func _test_the_gate_holds_when_no_map_is_live(scene: Node) -> void:
	heading("the gate holds when no map is live")
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	var target := Node3D.new()
	target.name = "GateTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "GateBehavior")
	behavior.event = Behavior.Event.TIMER
	behavior.interval = 0.1
	behavior.action = Behavior.Action.HIDE
	behavior.target = "GateTarget"
	behavior._process(5.0)
	ok(target.visible, "a behavior does nothing while no map is live")
	target.free()
	behavior.free()
	Engine.set_meta("ws_behaviors_live", true)


## a timer waits one interval, then fires and keeps repeating.
func _test_a_timer_fires_after_its_interval(scene: Node) -> void:
	heading("a timer fires after its interval")
	var target := Node3D.new()
	target.name = "TimerTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "TimerBehavior")
	behavior.event = Behavior.Event.TIMER
	behavior.interval = 0.5
	behavior.action = Behavior.Action.HIDE
	behavior.target = "TimerTarget"
	behavior._process(0.4)
	ok(target.visible, "a timer does not fire before its interval")
	behavior._process(0.2)
	ok(not target.visible, "a timer fires once its interval passes")
	target.free()
	behavior.free()


## one behavior's signal reaches another, which acts on it.
func _test_a_signal_wires_two_behaviors(scene: Node) -> void:
	heading("a signal wires two behaviors")
	var target := Node3D.new()
	target.name = "SignalTarget"
	scene.add_child(target)
	var emitter := _spawn(scene, "SignalEmitter")
	emitter.event = Behavior.Event.START
	emitter.signal_out = "ping"
	var listener := _spawn(scene, "SignalListener")
	listener.event = Behavior.Event.SIGNAL
	listener.signal_in = "ping"
	listener.action = Behavior.Action.HIDE
	listener.target = "SignalTarget"
	emitter._process(0.0)
	ok(not target.visible, "the emitter's signal hides the listener's target")
	target.free()
	emitter.free()
	listener.free()


## a touch volume fires when a physics body enters it.
func _test_touch_fires_when_a_body_enters(scene: Node) -> void:
	heading("touch fires when a body enters")
	var target := Node3D.new()
	target.name = "TouchTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "TouchBehavior")
	behavior.event = Behavior.Event.TOUCH
	behavior.action = Behavior.Action.HIDE
	behavior.target = "TouchTarget"
	behavior._process(0.0)
	ok(target.visible, "touch does nothing before a body enters")
	var body := Node3D.new()
	scene.add_child(body)
	behavior._on_body_entered(body)
	behavior._process(0.0)
	ok(not target.visible, "touch fires when a body enters the volume")
	body.free()
	target.free()
	behavior.free()


## a move-to action sends its target to the chosen place.
func _test_move_to_moves_a_target(scene: Node) -> void:
	heading("move to moves a target")
	var target := Node3D.new()
	target.name = "MoveTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "MoveBehavior")
	behavior.event = Behavior.Event.START
	behavior.action = Behavior.Action.MOVE_TO
	behavior.target = "MoveTarget"
	behavior.move_to = Vector3(5.0, 0.0, 0.0)
	behavior._process(0.0)
	ok(target.global_position.is_equal_approx(Vector3(5.0, 0.0, 0.0)),
		"move to sends the target to the chosen place")
	target.free()
	behavior.free()


## adds a behavior to the scene and takes its automatic processing over by hand.
func _spawn(scene: Node, node_name: String) -> Behavior:
	var behavior := Behavior.new()
	behavior.name = node_name
	scene.add_child(behavior)
	behavior.set_process(false)
	return behavior
