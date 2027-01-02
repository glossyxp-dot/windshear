# WindShear — sequences play cutscenes and events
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
## a sequence is a cutscene or an event written as a short timeline. these
## checks prove the timeline really runs: a step moves a node, sets a variable
## and fires a signal, a wait really pauses, a signal really starts it, and a
## looping timeline really keeps going. the timeline is written by hand, so
## every cutscene is built from scratch.
extends "res://tests/ws_test.gd"

## the sequence entity.
const Sequence := preload("res://world/kit/ws_kit_sequence.gd")
## a logic entity that can listen for a sequence's signal.
const Behavior := preload("res://world/kit/ws_kit_behavior.gd")


func suite_name() -> String:
	return "sequences play cutscenes and events"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_sequence_is_blank()
	_test_the_trigger_names_line_up()
	_test_a_start_sequence_runs_its_steps(scene)
	_test_a_wait_step_pauses(scene)
	_test_a_signal_trigger_starts_it(scene)
	_test_loop_keeps_it_running(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new sequence has an empty timeline and waits for its trigger.
func _test_a_new_sequence_is_blank() -> void:
	heading("a new sequence is blank")
	var sequence := Sequence.new()
	text(sequence.timeline, "", "a new sequence has no timeline")
	same(int(sequence.trigger), int(Sequence.Trigger.START),
		"a new sequence starts on its own by default")
	ok(not sequence.loop, "a new sequence does not loop")
	sequence.free()


## the dropdown names match the enum order.
func _test_the_trigger_names_line_up() -> void:
	heading("the trigger names line up")
	same(Sequence.TRIGGER_NAMES.size(), Sequence.Trigger.size(),
		"one name per trigger")
	text(str(Sequence.TRIGGER_NAMES[int(Sequence.Trigger.SIGNAL)]), "signal",
		"the signal trigger is named signal")


## a sequence that starts on its own runs move, set and signal steps.
func _test_a_start_sequence_runs_its_steps(scene: Node) -> void:
	heading("a start sequence runs its steps")
	var root := _root(scene)
	root.set_meta(Sequence.STATE_KEY, {})
	var target := Node3D.new()
	target.name = "SeqTarget"
	scene.add_child(target)
	var listener := _listener(scene, "done")
	var sequence := _sequence(scene, "RunSequence")
	sequence.timeline = "move SeqTarget 5,0,0\nset score 10\nsignal done"
	sequence._process(0.01)
	ok(target.global_position.is_equal_approx(Vector3(5.0, 0.0, 0.0)),
		"a move step sends the target to its place")
	same(int(_state(root).get("score", 0)), 10,
		"a set step writes a game variable")
	ok(listener.fired, "a signal step fires a signal a behavior hears")
	sequence.free()
	listener.free()
	target.free()
	root.remove_meta(Sequence.STATE_KEY)


## a wait step pauses the timeline for its duration.
func _test_a_wait_step_pauses(scene: Node) -> void:
	heading("a wait step pauses")
	var target := Node3D.new()
	target.name = "WaitTarget"
	scene.add_child(target)
	var sequence := _sequence(scene, "WaitSequence")
	sequence.timeline = "wait 1.0\nmove WaitTarget 3,0,0"
	sequence._process(0.5)
	ok(target.global_position == Vector3.ZERO,
		"the timeline waits before its next step")
	sequence._process(0.6)
	ok(target.global_position.is_equal_approx(Vector3(3.0, 0.0, 0.0)),
		"the timeline continues once the wait is over")
	sequence.free()
	target.free()


## a signal-triggered sequence starts only when it hears its name.
func _test_a_signal_trigger_starts_it(scene: Node) -> void:
	heading("a signal trigger starts it")
	var target := Node3D.new()
	target.name = "SignalSeqTarget"
	scene.add_child(target)
	var sequence := _sequence(scene, "SignalSequence")
	sequence.trigger = Sequence.Trigger.SIGNAL
	sequence.signal_in = "go"
	sequence.timeline = "move SignalSeqTarget 4,0,0"
	sequence._process(0.01)
	ok(target.global_position == Vector3.ZERO,
		"a signal sequence does nothing before its signal")
	sequence.receive_signal("go")
	sequence._process(0.01)
	ok(target.global_position.is_equal_approx(Vector3(4.0, 0.0, 0.0)),
		"a signal sequence runs when it hears its signal")
	sequence.free()
	target.free()


## a looping timeline keeps running after it reaches the end.
func _test_loop_keeps_it_running(scene: Node) -> void:
	heading("a loop keeps it running")
	var sequence := _sequence(scene, "LoopSequence")
	sequence.loop = true
	sequence.timeline = "signal tick"
	sequence._process(0.01)
	ok(bool(sequence.get("_running")),
		"a looping sequence is still running after one pass")
	sequence.free()


## the running scene, where targets and state live.
func _root(scene: Node) -> Node:
	var root := scene.get_tree().current_scene
	return root if root != null else scene


## the shared game-state dictionary on the running scene.
func _state(root: Node) -> Dictionary:
	var existing: Variant = root.get_meta(Sequence.STATE_KEY)
	if existing is Dictionary:
		return existing as Dictionary
	return {}


## adds a sequence to the scene and takes its processing over by hand.
func _sequence(scene: Node, node_name: String) -> Sequence:
	var sequence := Sequence.new()
	sequence.name = node_name
	scene.add_child(sequence)
	sequence.set_process(false)
	return sequence


## adds a behavior that records when it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _SignalListener.new()
	listener.name = "SeqListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## a minimal listener that records when it hears a named signal. it joins the
## same group the sequence broadcasts to, exactly as a behavior would.
class _SignalListener extends Node:
	var signal_in := ""
	var fired := false

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			fired = true
