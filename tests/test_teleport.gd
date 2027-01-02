# WindShear — a doorway that moves whatever walks through it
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
## a teleport is a doorway. these checks prove it really moves things: walking in
## lands you at the destination, the offset shifts where you land, the group
## filter spares the wrong bodies, a cooldown stops it bouncing, and a missing
## destination leaves you be. warp pads, doors and respawn points are all this
## one piece.
extends "res://tests/ws_test.gd"

## the teleport entity.
const Teleport := preload("res://world/kit/ws_kit_teleport.gd")


func suite_name() -> String:
	return "a doorway that moves whatever walks through it"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_walking_in_lands_at_the_destination(scene)
	_test_the_offset_shifts_where_you_land(scene)
	_test_the_group_filter_spares_the_wrong_bodies(scene)
	_test_a_cooldown_stops_it_bouncing(scene)
	_test_a_move_announces_itself(scene)
	_test_a_missing_destination_leaves_you_be(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new teleport watches the player and heads nowhere until it is aimed.
func _test_defaults() -> void:
	heading("defaults")
	var warp := Teleport.new()
	text(warp.destination_name, "", "a new teleport heads nowhere yet")
	text(warp.only_group, "player", "a new teleport watches the player")
	near(warp.cooldown, 0.5, 0.001, "a new teleport waits between jumps")
	warp.free()


## walking into a teleport lands you at the destination.
func _test_walking_in_lands_at_the_destination(scene: Node) -> void:
	heading("walking in lands at the destination")
	var dest := _node(scene, "WarpDest", Vector3(50.0, 0.0, 50.0))
	var body := _traveler(scene, "Traveler")
	var warp := _spawn(scene, "WarpPad")
	warp.destination_name = "WarpDest"
	warp.only_group = "player"
	warp.cooldown = 0.0
	warp._on_body_entered(body)
	ok(body.global_position.distance_to(dest.global_position) < 0.01,
		"the traveler landed at the destination")
	_free(warp)
	_free(body)
	dest.free()


## the offset shifts where the traveler lands relative to the destination.
func _test_the_offset_shifts_where_you_land(scene: Node) -> void:
	heading("the offset shifts where you land")
	var dest := _node(scene, "OffsetDest", Vector3(20.0, 0.0, 0.0))
	var body := _traveler(scene, "OffsetTraveler")
	var warp := _spawn(scene, "OffsetPad")
	warp.destination_name = "OffsetDest"
	warp.only_group = "player"
	warp.cooldown = 0.0
	warp.offset = Vector3(0.0, 5.0, 0.0)
	warp._on_body_entered(body)
	near(body.global_position.y, dest.global_position.y + 5.0, 0.01,
		"the traveler landed above the destination")
	_free(warp)
	_free(body)
	dest.free()


## the group filter spares bodies that are not in the chosen group.
func _test_the_group_filter_spares_the_wrong_bodies(scene: Node) -> void:
	heading("the group filter spares the wrong bodies")
	var dest := _node(scene, "FilterDest", Vector3(30.0, 0.0, 0.0))
	var civilian := Node3D.new()
	civilian.name = "Civilian"
	civilian.position = Vector3(1.0, 0.0, 0.0)
	scene.add_child(civilian)
	var start := civilian.position
	var warp := _spawn(scene, "FilterPad")
	warp.destination_name = "FilterDest"
	warp.only_group = "player"
	warp.cooldown = 0.0
	warp._on_body_entered(civilian)
	ok(civilian.position.is_equal_approx(start),
		"a body outside the group is left where it was")
	_free(warp)
	_free(civilian)
	dest.free()


## a cooldown stops the teleport from bouncing a traveler back and forth.
func _test_a_cooldown_stops_it_bouncing(scene: Node) -> void:
	heading("a cooldown stops it bouncing")
	var dest := _node(scene, "BounceDest", Vector3(40.0, 0.0, 0.0))
	var body := _traveler(scene, "Bouncer")
	var warp := _spawn(scene, "BouncePad")
	warp.destination_name = "BounceDest"
	warp.only_group = "player"
	warp.cooldown = 1.0
	warp._on_body_entered(body)
	var landed := body.global_position
	dest.position = Vector3(90.0, 0.0, 0.0)
	warp._on_body_entered(body)
	ok(body.global_position.is_equal_approx(landed),
		"the cooldown blocks a second jump")
	warp._process(1.1)
	warp._on_body_entered(body)
	ok(body.global_position.distance_to(dest.global_position) < 0.01,
		"once the cooldown lapses it jumps again")
	_free(warp)
	_free(body)
	dest.free()


## a move broadcasts its signal onto the backbone.
func _test_a_move_announces_itself(scene: Node) -> void:
	heading("a move announces itself")
	var dest := _node(scene, "LoudDest", Vector3(10.0, 0.0, 0.0))
	var body := _traveler(scene, "LoudTraveler")
	var listener := _listener(scene, "warped")
	var warp := _spawn(scene, "LoudPad")
	warp.destination_name = "LoudDest"
	warp.only_group = "player"
	warp.cooldown = 0.0
	warp.teleport_signal = "warped"
	warp._on_body_entered(body)
	same(listener.count, 1, "the teleport signal reached a listener")
	_free(warp)
	_free(body)
	dest.free()
	listener.free()


## a teleport with nowhere to go leaves the traveler where they were.
func _test_a_missing_destination_leaves_you_be(scene: Node) -> void:
	heading("a missing destination leaves you be")
	var body := _traveler(scene, "LostTraveler")
	var start := body.position
	var warp := _spawn(scene, "BrokenPad")
	warp.destination_name = ""
	warp.only_group = "player"
	warp.cooldown = 0.0
	warp._on_body_entered(body)
	ok(body.position.is_equal_approx(start),
		"with no destination the traveler stays put")
	_free(warp)
	_free(body)


## a teleport does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var dest := _node(scene, "DormantDest", Vector3(60.0, 0.0, 0.0))
	var body := _traveler(scene, "DormantTraveler")
	var start := body.position
	var warp := _spawn(scene, "DormantPad")
	warp.destination_name = "DormantDest"
	warp.only_group = "player"
	warp.cooldown = 0.0
	Engine.remove_meta("ws_behaviors_live")
	warp._on_body_entered(body)
	ok(body.position.is_equal_approx(start), "an inactive teleport moves no one")
	Engine.set_meta("ws_behaviors_live", true)
	_free(warp)
	_free(body)
	dest.free()


## adds a teleport to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Teleport:
	var warp := Teleport.new()
	warp.name = node_name
	scene.add_child(warp)
	warp.set_process(false)
	return warp


## adds a plain node at a position.
func _node(scene: Node, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	scene.add_child(node)
	return node


## adds a body in the player group at the origin.
func _traveler(scene: Node, node_name: String) -> Node3D:
	var body := Node3D.new()
	body.name = node_name
	body.add_to_group("player")
	scene.add_child(body)
	return body


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "TeleportListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## frees a node safely.
func _free(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.free()


## a listener that joins the signal group and counts what it hears.
class _CountingListener extends Node:
	var signal_in := ""
	var count := 0

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			count += 1