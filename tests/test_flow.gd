# WindShear — the director that keeps track of what phase the game is in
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
## a flow director keeps the game's phases straight. these checks prove the
## director really moves: auto-start lands in the starting phase, a named signal
## moves to its mapped phase, the phase is written into the shared state so a
## label can follow it, and every change is announced with a signal. menu,
## playing, won and lost are all just phases you write down yourself.
extends "res://tests/ws_test.gd"

## the flow director.
const Flow := preload("res://world/kit/ws_kit_flow.gd")


func suite_name() -> String:
	return "the director that keeps track of what phase the game is in"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_auto_start_lands_in_the_starting_phase(scene)
	_test_a_signal_moves_to_its_phase(scene)
	_test_an_unknown_signal_changes_nothing(scene)
	_test_the_phase_is_written_into_the_state(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new director begins in the menu phase and maps nothing yet.
func _test_defaults() -> void:
	heading("defaults")
	var flow := Flow.new()
	text(flow.start_phase, "menu", "a new director begins in the menu")
	text(flow.transitions, "", "a new director maps no signals")
	ok(not flow.auto_start, "a new director does not start by itself")
	text(flow.current_phase(), "", "a new director is in no phase yet")
	flow.free()


## auto-start moves the director to its starting phase on the first live frame.
func _test_auto_start_lands_in_the_starting_phase(scene: Node) -> void:
	heading("auto start lands in the starting phase")
	var root := _root(scene)
	_fresh_state(root)
	var listener := _listener(scene, "phase_changed")
	var flow := _spawn(scene, "AutoFlow")
	flow.start_phase = "playing"
	flow.auto_start = true
	flow._process(0.01)
	text(flow.current_phase(), "playing", "the director begins in playing")
	same(listener.count, 1, "the change is announced once")
	flow.free()
	listener.free()


## a named signal moves the director to the phase it maps that signal to.
func _test_a_signal_moves_to_its_phase(scene: Node) -> void:
	heading("a signal moves to its phase")
	var root := _root(scene)
	_fresh_state(root)
	var win_listener := _listener(scene, "phase_won")
	var flow := _spawn(scene, "MappedFlow")
	flow.transitions = "start_game=playing\nwin=won\nrestart=menu"
	flow.receive_signal("start_game")
	text(flow.current_phase(), "playing", "the start signal begins the game")
	flow.receive_signal("win")
	text(flow.current_phase(), "won", "the win signal ends the game in victory")
	same(win_listener.count, 1, "the phase_won signal is announced")
	flow.receive_signal("restart")
	text(flow.current_phase(), "menu", "the restart signal returns to the menu")
	flow.free()
	win_listener.free()


## a signal that maps to no phase leaves the director where it was.
func _test_an_unknown_signal_changes_nothing(scene: Node) -> void:
	heading("an unknown signal changes nothing")
	var root := _root(scene)
	_fresh_state(root)
	var flow := _spawn(scene, "QuietFlow")
	flow.transitions = "start_game=playing"
	flow.receive_signal("start_game")
	flow.receive_signal("something_else")
	text(flow.current_phase(), "playing",
		"an unmapped signal leaves the phase alone")
	flow.free()


## the current phase is written into the shared state so a label can follow it.
func _test_the_phase_is_written_into_the_state(scene: Node) -> void:
	heading("the phase is written into the state")
	var root := _root(scene)
	_fresh_state(root)
	var flow := _spawn(scene, "StateFlow")
	flow.transitions = "win=won"
	flow.receive_signal("win")
	var state: Dictionary = root.get_meta(Flow.STATE_KEY)
	text(str(state.get(Flow.PHASE_KEY, "")), "won",
		"the phase lands in the shared game state")
	flow.free()


## a director says nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var root := _root(scene)
	_fresh_state(root)
	var flow := _spawn(scene, "DormantFlow")
	flow.transitions = "start_game=playing"
	Engine.remove_meta("ws_behaviors_live")
	flow.receive_signal("start_game")
	text(flow.current_phase(), "", "an inactive director stays in no phase")
	Engine.set_meta("ws_behaviors_live", true)
	flow.free()


## the running scene, where the shared game state lives.
func _root(scene: Node) -> Node:
	var root := scene.get_tree().current_scene
	return root if root != null else scene


## gives the running scene a fresh, empty game-state dictionary.
func _fresh_state(root: Node) -> void:
	root.set_meta(Flow.STATE_KEY, {})


## adds a flow director to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Flow:
	var flow := Flow.new()
	flow.name = node_name
	scene.add_child(flow)
	flow.set_process(false)
	return flow


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "FlowListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## a listener that joins the signal group and counts what it hears.
class _CountingListener extends Node:
	var signal_in := ""
	var count := 0

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			count += 1