# WindShear — pickups are things you walk over and collect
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
## a pickup hands over a gift when the right thing walks into it. these checks
## prove the gift really lands: a coin adds to a counter, a key sets one, the
## collect signal reaches the backbone, the pickup vanishes, and a respawning one
## comes back. a coin, a key and a health pack are all this one piece.
extends "res://tests/ws_test.gd"

## the pickup entity.
const Pickup := preload("res://world/kit/ws_kit_pickup.gd")


func suite_name() -> String:
	return "pickups are things you walk over and collect"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_collecting_adds_to_a_variable(scene)
	_test_collecting_can_set_a_variable(scene)
	_test_collect_fires_its_signal(scene)
	_test_the_wrong_group_does_not_collect(scene)
	_test_respawn_brigs_it_back(scene)
	_test_it_is_silent_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	_free_made_bodies()


## a new pickup is a coin that adds, watches the player, and does not respawn.
func _test_defaults() -> void:
	heading("defaults")
	var pickup := Pickup.new()
	text(pickup.give_var, "coins", "a new pickup gives coins by default")
	same(pickup.give_mode, 0, "a new pickup adds rather than sets")
	text(pickup.only_group, "player", "a new pickup watches the player")
	ok(not pickup.respawn, "a new pickup does not respawn")
	pickup.free()


## collecting a coin adds its amount to the counter.
func _test_collecting_adds_to_a_variable(scene: Node) -> void:
	heading("collecting adds to a variable")
	var root := _root(scene)
	root.set_meta("ws_game_state", {"coins": 5})
	var pickup := _spawn(scene, "Coin")
	pickup.give_var = "coins"
	pickup.give_amount = 3.0
	pickup.give_mode = 0
	pickup._on_body_entered(_body(scene, "player"))
	var state: Dictionary = root.get_meta("ws_game_state")
	same(int(state.get("coins", 0)), 8, "the counter went up by the amount")
	ok(not pickup.visible, "a collected pickup hides")
	pickup.free()
	root.remove_meta("ws_game_state")


## a pickup in set mode writes the value instead of adding to it.
func _test_collecting_can_set_a_variable(scene: Node) -> void:
	heading("collecting can set a variable")
	var root := _root(scene)
	root.set_meta("ws_game_state", {"keys": 4})
	var pickup := _spawn(scene, "Key")
	pickup.give_var = "keys"
	pickup.give_amount = 1.0
	pickup.give_mode = 1
	pickup._on_body_entered(_body(scene, "player"))
	var state: Dictionary = root.get_meta("ws_game_state")
	same(int(state.get("keys", 0)), 1, "set mode writes the value, not the sum")
	pickup.free()
	root.remove_meta("ws_game_state")


## collecting fires its signal onto the backbone.
func _test_collect_fires_its_signal(scene: Node) -> void:
	heading("collect fires its signal")
	var root := _root(scene)
	root.set_meta("ws_game_state", {})
	var pickup := _spawn(scene, "Signaler")
	pickup.collect_signal = "got_it"
	var listener := _listener(scene, "got_it")
	pickup._on_body_entered(_body(scene, "player"))
	same(listener.count, 1, "the collect signal reached a listener")
	pickup.free()
	root.remove_meta("ws_game_state")


## a body that is not the one it watches leaves it alone.
func _test_the_wrong_group_does_not_collect(scene: Node) -> void:
	heading("the wrong group does not collect")
	var root := _root(scene)
	root.set_meta("ws_game_state", {"coins": 0})
	var pickup := _spawn(scene, "Untouchable")
	pickup.only_group = "player"
	pickup._on_body_entered(_body(scene, "crate"))
	ok(pickup.visible, "it is still there for the wrong body")
	var state: Dictionary = root.get_meta("ws_game_state")
	same(int(state.get("coins", 0)), 0, "and it gave nothing")
	pickup.free()
	root.remove_meta("ws_game_state")


## a respawning pickup comes back after its wait.
func _test_respawn_brigs_it_back(scene: Node) -> void:
	heading("respawn brings it back")
	var root := _root(scene)
	root.set_meta("ws_game_state", {})
	var pickup := _spawn(scene, "Respawner")
	pickup.respawn = true
	pickup.respawn_time = 0.1
	pickup._on_body_entered(_body(scene, "player"))
	ok(not pickup.visible, "it hid when collected")
	pickup._process(0.2)
	ok(pickup.visible, "it is back after the wait")
	pickup.free()
	root.remove_meta("ws_game_state")


## a pickup collects nothing while no map is live.
func _test_it_is_silent_when_no_map_is_live(scene: Node) -> void:
	heading("silent when no map is live")
	var root := _root(scene)
	root.set_meta("ws_game_state", {"coins": 0})
	var pickup := _spawn(scene, "Dormant")
	Engine.remove_meta("ws_behaviors_live")
	pickup._on_body_entered(_body(scene, "player"))
	ok(pickup.visible, "it did not collect while inactive")
	Engine.set_meta("ws_behaviors_live", true)
	pickup.free()
	root.remove_meta("ws_game_state")


## the running scene, where the shared game state lives.
func _root(scene: Node) -> Node:
	var root := scene.get_tree().current_scene
	return root if root != null else scene


## adds a pickup to the scene.
func _spawn(scene: Node, node_name: String) -> Pickup:
	var pickup := Pickup.new()
	pickup.name = node_name
	scene.add_child(pickup)
	return pickup


## bodies made during this suite, freed at the end so the player group stays
## clean for the suites that run after this one.
var _made_bodies: Array = []


## adds a body to the scene, in the given group.
func _body(scene: Node, group: String) -> Node3D:
	var body := Node3D.new()
	body.name = "Body"
	if not group.is_empty():
		body.add_to_group(group)
	scene.add_child(body)
	_made_bodies.append(body)
	return body


## frees every body this suite made.
func _free_made_bodies() -> void:
	for body in _made_bodies:
		if body != null and is_instance_valid(body):
			body.free()
	_made_bodies.clear()


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "PickupListener"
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
