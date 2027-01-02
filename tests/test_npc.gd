# WindShear — NPCs move on their own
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
## an NPC is a character that moves on its own. these checks prove each behavior
## really moves it: a patrol walks between its points, a chase follows a target,
## a flee runs away, and an idle stays put. the behavior, the points and the
## target are all chosen by hand, so every character is built from scratch.
extends "res://tests/ws_test.gd"

## the NPC entity.
const NPC := preload("res://world/kit/ws_kit_npc.gd")


func suite_name() -> String:
	return "NPCs move on their own"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_npc_is_idle()
	_test_the_mode_names_line_up()
	_test_patrol_walks_between_its_points(scene)
	_test_chase_follows_a_target(scene)
	_test_flee_runs_from_a_target(scene)
	_test_idle_stays_put(scene)
	_test_it_faces_the_way_it_goes(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new NPC stands still with a sensible body.
func _test_a_new_npc_is_idle() -> void:
	heading("a new NPC is idle")
	var npc := NPC.new()
	same(int(npc.mode), int(NPC.Mode.IDLE), "a new NPC does nothing")
	near(npc.speed, 3.0, 0.001, "a new NPC has a walking speed")
	ok(npc.rotate_to_face, "a new NPC faces the way it goes")
	npc.free()


## the dropdown names match the enum order.
func _test_the_mode_names_line_up() -> void:
	heading("the mode names line up")
	same(NPC.MODE_NAMES.size(), NPC.Mode.size(), "one name per mode")
	text(str(NPC.MODE_NAMES[int(NPC.Mode.CHASE)]), "chase",
		"the chase mode is named chase")


## a patrol walks toward its far point.
func _test_patrol_walks_between_its_points(scene: Node) -> void:
	heading("patrol walks between its points")
	var npc := _spawn(scene, "PatrolNPC")
	npc.mode = NPC.Mode.PATROL
	npc.patrol_from = Vector3.ZERO
	npc.patrol_to = Vector3(10.0, 0.0, 0.0)
	npc.speed = 5.0
	npc.rotate_to_face = false
	npc.position = Vector3.ZERO
	npc._process(1.0)
	ok(npc.position.x > 0.0 and npc.position.x <= 10.0,
		"a patrol moves toward its far point")
	npc.free()


## a chase follows a target it can see.
func _test_chase_follows_a_target(scene: Node) -> void:
	heading("chase follows a target")
	var target := Node3D.new()
	target.name = "ChaseTarget"
	target.position = Vector3(10.0, 0.0, 0.0)
	scene.add_child(target)
	var npc := _spawn(scene, "ChaseNPC")
	npc.mode = NPC.Mode.CHASE
	npc.target_name = "ChaseTarget"
	npc.speed = 5.0
	npc.chase_range = 0.0
	npc.rotate_to_face = false
	npc.position = Vector3.ZERO
	npc._process(1.0)
	ok(npc.position.x > 0.0, "a chase moves toward its target")
	npc.free()
	target.free()


## a flee runs away from a target.
func _test_flee_runs_from_a_target(scene: Node) -> void:
	heading("flee runs from a target")
	var target := Node3D.new()
	target.name = "FleeTarget"
	target.position = Vector3(10.0, 0.0, 0.0)
	scene.add_child(target)
	var npc := _spawn(scene, "FleeNPC")
	npc.mode = NPC.Mode.FLEE
	npc.target_name = "FleeTarget"
	npc.speed = 5.0
	npc.rotate_to_face = false
	npc.position = Vector3.ZERO
	npc._process(1.0)
	ok(npc.position.x < 0.0, "a flee moves away from its target")
	npc.free()
	target.free()


## an idle NPC never moves.
func _test_idle_stays_put(scene: Node) -> void:
	heading("idle stays put")
	var npc := _spawn(scene, "IdleNPC")
	npc.mode = NPC.Mode.IDLE
	npc.position = Vector3(2.0, 0.0, 0.0)
	npc._process(1.0)
	ok(npc.position.is_equal_approx(Vector3(2.0, 0.0, 0.0)),
		"an idle NPC does not move")
	npc.free()


## an NPC that turns to face ends up looking the way it moved.
func _test_it_faces_the_way_it_goes(scene: Node) -> void:
	heading("it faces the way it goes")
	var npc := _spawn(scene, "FaceNPC")
	npc.mode = NPC.Mode.PATROL
	npc.patrol_from = Vector3.ZERO
	npc.patrol_to = Vector3(10.0, 0.0, 0.0)
	npc.speed = 5.0
	npc.rotate_to_face = true
	npc.position = Vector3.ZERO
	npc._process(1.0)
	near(npc.rotation_degrees.y, 90.0, 1.0,
		"moving along +X turns the NPC to face +X")
	npc.free()


## adds an NPC to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> NPC:
	var npc := NPC.new()
	npc.name = node_name
	scene.add_child(npc)
	npc.set_process(false)
	return npc
