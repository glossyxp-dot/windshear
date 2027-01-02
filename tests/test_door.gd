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
## a door is a way closed and a way open. these checks prove it really moves:
## the open signal slides it aside and announces it, the close signal brings it
## back, a toggle flips it, a wait shuts it by itself, and a door that begins
## open starts at its open spot. a gate, a portcullis and a secret passage are
## all this one piece.
extends "res://tests/ws_test.gd"

## the door entity.
const Door := preload("res://world/kit/ws_kit_door.gd")


func suite_name() -> String:
	return "a barrier that slides open and shut"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_open_signal_slides_it_aside(scene)
	_test_the_close_signal_brings_it_back(scene)
	_test_a_toggle_flips_it(scene)
	_test_a_wait_shuts_it_by_itself(scene)
	_test_a_door_that_begins_open(scene)
	_test_it_builds_its_shape_and_box(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new door begins shut and listens for no signals yet.
func _test_defaults() -> void:
	heading("defaults")
	var door := Door.new()
	ok(not door.is_open(), "a new door begins shut")
	ok(not door.starts_open, "a new door does not begin open")
	text(door.open_signal, "", "a new door listens for no signal yet")
	door.free()


## the open signal slides the door aside and announces that it opened.
func _test_the_open_signal_slides_it_aside(scene: Node) -> void:
	heading("the open signal slides it aside")
	var door := _spawn(scene, "OpenDoor")
	door.open_offset = Vector3(0.0, 4.0, 0.0)
	door.speed = 10.0
	door.open_signal = "open"
	door.opened_signal = "opened"
	var listener := _listener(scene, "opened")
	var start := door.global_position
	door._process(0.01)
	door.receive_signal("open")
	ok(door.is_open(), "the open signal opened the door")
	same(listener.count, 1, "the opened signal was announced")
	door._process(0.5)
	ok(door.global_position.distance_to(start + door.open_offset) < 0.01,
		"the door slid to its open spot")
	door.free()
	listener.free()


## the close signal slides the door back and announces that it closed.
func _test_the_close_signal_brings_it_back(scene: Node) -> void:
	heading("the close signal brings it back")
	var door := _spawn(scene, "CloseDoor")
	door.open_offset = Vector3(0.0, 4.0, 0.0)
	door.speed = 10.0
	door.open_signal = "open"
	door.close_signal = "shut"
	door.closed_signal = "closed"
	var listener := _listener(scene, "closed")
	var start := door.global_position
	door._process(0.01)
	door.receive_signal("open")
	door._process(0.5)
	door.receive_signal("shut")
	ok(not door.is_open(), "the close signal shut the door")
	same(listener.count, 1, "the closed signal was announced")
	door._process(0.5)
	ok(door.global_position.distance_to(start) < 0.01,
		"the door slid back to its spot")
	door.free()
	listener.free()


## a toggle signal flips the door between open and shut.
func _test_a_toggle_flips_it(scene: Node) -> void:
	heading("a toggle flips it")
	var door := _spawn(scene, "ToggleDoor")
	door.toggle_signal = "flip"
	door._process(0.01)
	door.receive_signal("flip")
	ok(door.is_open(), "the first flip opened it")
	door.receive_signal("flip")
	ok(not door.is_open(), "the second flip shut it again")
	door.free()


## a door waits open for a moment and then shuts by itself.
func _test_a_wait_shuts_it_by_itself(scene: Node) -> void:
	heading("a wait shuts it by itself")
	var door := _spawn(scene, "WaitDoor")
	door.open_offset = Vector3(0.0, 4.0, 0.0)
	door.speed = 10.0
	door.auto_close_time = 0.5
	door.open_signal = "open"
	door._process(0.01)
	door.receive_signal("open")
	door._process(0.1)
	ok(door.is_open(), "it stays open during the wait")
	door._process(0.5)
	ok(not door.is_open(), "the wait ran out and it shut")
	door.free()


## a door that begins open starts out at its open spot.
func _test_a_door_that_begins_open(scene: Node) -> void:
	heading("a door that begins open")
	var door := _spawn(scene, "AlreadyOpenDoor")
	door.open_offset = Vector3(0.0, 4.0, 0.0)
	door.starts_open = true
	var start := door.global_position
	door._process(0.01)
	ok(door.is_open(), "a door that begins open is open")
	ok(door.global_position.distance_to(start + door.open_offset) < 0.01,
		"it began at its open spot")
	door.free()


## a door builds the collision shape and the box it appears as, and resizing
## rebuilds both.
func _test_it_builds_its_shape_and_box(scene: Node) -> void:
	heading("it builds its shape and box")
	var door := _spawn(scene, "Builder")
	ok(_has(door, "CollisionShape3D"), "the door builds a collision shape")
	ok(_has(door, "MeshInstance3D"), "the door builds the box it appears as")
	door.door_size = Vector3(3.0, 4.0, 1.0)
	ok(_has(door, "CollisionShape3D") and _has(door, "MeshInstance3D"),
		"resizing rebuilds the shape and the box")
	door.free()


## a door does not move or open while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var door := _spawn(scene, "DormantDoor")
	door.open_signal = "open"
	var start := door.global_position
	Engine.remove_meta("ws_behaviors_live")
	door._process(0.01)
	door.receive_signal("open")
	ok(door.global_position.is_equal_approx(start),
		"an inactive door does not move")
	ok(not door.is_open(), "an inactive door stays shut")
	Engine.set_meta("ws_behaviors_live", true)
	door.free()


## adds a door to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Door:
	var door := Door.new()
	door.name = node_name
	scene.add_child(door)
	door.set_process(false)
	return door


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "DoorListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## true when the node has a child of the given class, generated or not.
func _has(node: Node, type_name: String) -> bool:
	for child in node.get_children(true):
		if child.is_class(type_name):
			return true
	return false


## a listener that joins the signal group and counts what it hears.
class _CountingListener extends Node:
	var signal_in := ""
	var count := 0

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			count += 1