# WindShear — a platform that travels and carries whatever rides it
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
## a moving platform will not stay put. these checks prove it really travels: it
## heads for the far end, arrives, rests, turns around and heads back. it builds
## the collision shape and the box it appears as, and resizing rebuilds both. an
## elevator, a drawbridge and a floating island are all this one piece.
extends "res://tests/ws_test.gd"

## the moving platform entity.
const Platform := preload("res://world/kit/ws_kit_platform.gd")


func suite_name() -> String:
	return "a platform that travels and carries whatever rides it"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_it_heads_for_the_far_end(scene)
	_test_it_arrives_and_turns_around(scene)
	_test_it_rests_at_each_end(scene)
	_test_it_builds_its_shape_and_box(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new platform has two ends, a speed and a rest.
func _test_defaults() -> void:
	heading("defaults")
	var platform := Platform.new()
	ok(platform.point_a.is_equal_approx(Vector3.ZERO),
		"a new platform begins at the origin")
	ok(platform.point_b.is_equal_approx(Vector3(10.0, 0.0, 0.0)),
		"a new platform's far end is ten metres out")
	near(platform.speed, 4.0, 0.001, "a new platform has a travel speed")
	near(platform.pause_time, 1.0, 0.001, "a new platform rests at each end")
	platform.free()


## a platform moves toward its far end at the speed it was given.
func _test_it_heads_for_the_far_end(scene: Node) -> void:
	heading("it heads for the far end")
	var platform := _spawn(scene, "Mover")
	platform.point_a = Vector3.ZERO
	platform.point_b = Vector3(10.0, 0.0, 0.0)
	platform.speed = 5.0
	platform.pause_time = 0.0
	platform.global_position = Vector3.ZERO
	var before := platform.global_position.distance_to(platform.point_b)
	platform._process(1.0)
	var after := platform.global_position.distance_to(platform.point_b)
	ok(after < before, "the platform got closer to the far end")
	near(before - after, 5.0, 0.01, "it travelled speed times time")
	platform.free()


## a platform arrives at the far end and turns around toward the near one.
func _test_it_arrives_and_turns_around(scene: Node) -> void:
	heading("it arrives and turns around")
	var platform := _spawn(scene, "Turner")
	platform.point_a = Vector3.ZERO
	platform.point_b = Vector3(10.0, 0.0, 0.0)
	platform.speed = 10.0
	platform.pause_time = 0.0
	platform.global_position = Vector3.ZERO
	platform._process(1.0)
	near(platform.global_position.distance_to(platform.point_b), 0.0, 0.01,
		"the platform arrived at the far end")
	platform._process(0.5)
	near(platform.global_position.distance_to(platform.point_b), 5.0, 0.01,
		"it turned around and heads back")
	platform.free()


## a platform rests at each end for the pause before turning around.
func _test_it_rests_at_each_end(scene: Node) -> void:
	heading("it rests at each end")
	var platform := _spawn(scene, "Rester")
	platform.point_a = Vector3.ZERO
	platform.point_b = Vector3(10.0, 0.0, 0.0)
	platform.speed = 10.0
	platform.pause_time = 2.0
	platform.global_position = Vector3.ZERO
	platform._process(1.0)
	near(platform.global_position.distance_to(platform.point_b), 0.0, 0.01,
		"the platform arrived at the far end")
	platform._process(1.0)
	platform._process(0.5)
	near(platform.global_position.distance_to(platform.point_b), 0.0, 0.01,
		"it rests at the end during the pause")
	platform._process(0.6)
	platform._process(0.5)
	near(platform.global_position.distance_to(platform.point_b), 5.0, 0.01,
		"it leaves the end once the pause has lapsed")
	platform.free()


## a platform builds the collision shape and the box it appears as, and resizing
## rebuilds both.
func _test_it_builds_its_shape_and_box(scene: Node) -> void:
	heading("it builds its shape and box")
	var platform := _spawn(scene, "Builder")
	ok(_has(platform, "CollisionShape3D"),
		"the platform builds a collision shape")
	ok(_has(platform, "MeshInstance3D"),
		"the platform builds the box it appears as")
	platform.platform_size = Vector3(8.0, 1.0, 8.0)
	ok(_has(platform, "CollisionShape3D") and _has(platform, "MeshInstance3D"),
		"resizing rebuilds the shape and the box")
	platform.free()


## a platform does not travel while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var platform := _spawn(scene, "DormantPlatform")
	platform.speed = 5.0
	platform.pause_time = 0.0
	platform.global_position = Vector3.ZERO
	var start := platform.global_position
	Engine.remove_meta("ws_behaviors_live")
	platform._process(1.0)
	ok(platform.global_position.is_equal_approx(start),
		"an inactive platform does not move")
	Engine.set_meta("ws_behaviors_live", true)
	platform.free()


## adds a platform to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Platform:
	var platform := Platform.new()
	platform.name = node_name
	scene.add_child(platform)
	platform.set_process(false)
	return platform


## true when the node has a child of the given class, generated or not.
func _has(node: Node, type_name: String) -> bool:
	for child in node.get_children(true):
		if child.is_class(type_name):
			return true
	return false