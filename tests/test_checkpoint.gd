# WindShear — a place the player can begin again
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
## a checkpoint is a promise that falling is not the end. these checks prove it
## really keeps that promise: touching it remembers the spot and lights it up,
## the death signal puts the body back there, and a signal announces the
## respawn; an untouched checkpoint carries no one. a save room and a respawn
## flag are all this one piece.
extends "res://tests/ws_test.gd"

## the checkpoint entity.
const Checkpoint := preload("res://world/kit/ws_kit_checkpoint.gd")
## the group the test bodies run in, kept apart from the shared player group.
const RUNNER_GROUP := "checkpoint_runner"


func suite_name() -> String:
	return "a place the player can begin again"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_touching_it_remembers_and_announces(scene)
	_test_the_death_signal_puts_the_body_back(scene)
	_test_an_untouched_checkpoint_carries_no_one(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new checkpoint waits, watches the player, and holds no spot yet.
func _test_defaults() -> void:
	heading("defaults")
	var checkpoint := Checkpoint.new()
	near(checkpoint.size, 2.0, 0.001, "a new checkpoint reaches a couple of metres")
	text(checkpoint.only_group, "player", "a new checkpoint watches the player")
	text(checkpoint.death_signal, "player_died",
		"a new checkpoint listens for the player's end")
	text(checkpoint.respawn_signal, "respawn",
		"a new checkpoint announces its respawn")
	ok(not checkpoint.is_active(), "a new checkpoint holds no spot")
	checkpoint.free()


## touching a checkpoint remembers the spot, lights it and shouts.
func _test_touching_it_remembers_and_announces(scene: Node) -> void:
	heading("touching it remembers and announces")
	var runner := _runner(scene, "TouchRunner")
	var checkpoint := _spawn(scene, "TouchCheckpoint")
	checkpoint.only_group = RUNNER_GROUP
	var listener := _listener(scene, "checkpoint")
	checkpoint._on_body_entered(runner)
	ok(checkpoint.is_active(), "touching it activates the checkpoint")
	same(listener.count, 1, "the checkpoint signal was announced")
	_free(checkpoint)
	_free(runner)
	listener.free()


## the death signal puts a body back on the spot the checkpoint remembered.
func _test_the_death_signal_puts_the_body_back(scene: Node) -> void:
	heading("the death signal puts the body back")
	var runner := _runner(scene, "FallenRunner")
	var checkpoint := _spawn(scene, "RespawnCheckpoint")
	checkpoint.only_group = RUNNER_GROUP
	checkpoint._on_body_entered(runner)
	runner.global_position = Vector3(50.0, 0.0, 50.0)
	var listener := _listener(scene, "respawn")
	checkpoint.receive_signal("player_died")
	ok(runner.global_position.distance_to(checkpoint.global_position) < 0.01,
		"the body was carried back to the checkpoint")
	same(listener.count, 1, "the respawn signal was announced")
	_free(checkpoint)
	_free(runner)
	listener.free()


## a checkpoint that was never touched holds no spot and moves no one.
func _test_an_untouched_checkpoint_carries_no_one(scene: Node) -> void:
	heading("an untouched checkpoint carries no one")
	var runner := _runner(scene, "StrandedRunner")
	var checkpoint := _spawn(scene, "ColdCheckpoint")
	checkpoint.only_group = RUNNER_GROUP
	var start := runner.global_position
	checkpoint.receive_signal("player_died")
	ok(runner.global_position.is_equal_approx(start),
		"with no spot remembered the body stays put")
	ok(not checkpoint.is_active(), "the checkpoint is still inactive")
	_free(checkpoint)
	_free(runner)


## a checkpoint does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var runner := _runner(scene, "DormantRunner")
	var checkpoint := _spawn(scene, "DormantCheckpoint")
	checkpoint.only_group = RUNNER_GROUP
	Engine.remove_meta("ws_behaviors_live")
	checkpoint._on_body_entered(runner)
	ok(not checkpoint.is_active(), "an inactive checkpoint remembers nothing")
	Engine.set_meta("ws_behaviors_live", true)
	_free(checkpoint)
	_free(runner)


## adds a checkpoint to the scene.
func _spawn(scene: Node, node_name: String) -> Checkpoint:
	var checkpoint := Checkpoint.new()
	checkpoint.name = node_name
	scene.add_child(checkpoint)
	return checkpoint


## adds a body to the runner group.
func _runner(scene: Node, node_name: String) -> Node3D:
	var body := Node3D.new()
	body.name = node_name
	body.add_to_group(RUNNER_GROUP)
	scene.add_child(body)
	return body


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "CheckpointListener"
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