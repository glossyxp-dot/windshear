# WindShear — the health the player carries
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
## this piece gives the player a pool of hit points. these checks prove it
## really does: the player gains health, a blow wears them down and is
## announced, the last blow announces the end, and a signal puts them back on
## their feet with a full pool. the things that hurt other things can now hurt
## the player too, through the studio's usual pipeline.
extends "res://tests/ws_test.gd"

## the player health piece.
const PlayerHealth := preload("res://world/kit/ws_kit_player_health.gd")
## the health component it fastens onto the player.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "the health the player carries"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_player_gains_health(scene)
	_test_a_blown_wears_the_player_down_and_is_announced(scene)
	_test_the_last_blow_announces_the_end(scene)
	_test_a_signal_puts_the_player_back_on_their_feet(scene)
	_test_it_is_silent_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new piece holds a full pool and announces blows and death by default.
func _test_defaults() -> void:
	heading("defaults")
	var piece := PlayerHealth.new()
	near(piece.max_health, 100.0, 0.001, "a new piece holds a full pool")
	text(piece.hurt_signal, "player_hurt", "blows are announced by default")
	text(piece.death_signal, "player_died", "death is announced by default")
	text(piece.respawn_signal, "", "no respawn signal by default")
	ok(not piece.is_dead(), "the player starts alive")
	piece.free()


## the piece fastens a health component onto the player.
func _test_the_player_gains_health(scene: Node) -> void:
	heading("the player gains health")
	var player := _player(scene, "HealthyPlayer")
	var piece := _spawn(scene, "HealthPiece")
	piece._process(0.01)
	near(piece.current_health(), 100.0, 0.001,
		"the player now carries a full pool")
	ok(_health_of(player) != null, "the health sits on the player")
	_free(piece)
	_free(player)


## a blow wears the player down and is announced with the hurt signal.
func _test_a_blown_wears_the_player_down_and_is_announced(scene: Node) -> void:
	heading("a blow wears the player down")
	var player := _player(scene, "BlownPlayer")
	var piece := _spawn(scene, "BlownPiece")
	piece._process(0.01)
	var listener := _listener(scene, "player_hurt")
	_health_of(player).take_damage(30.0)
	near(piece.current_health(), 70.0, 0.001, "the blow landed")
	same(listener.count, 1, "the hurt signal was announced")
	_free(piece)
	_free(player)
	listener.free()


## the last blow announces the end, and the player is marked dead.
func _test_the_last_blow_announces_the_end(scene: Node) -> void:
	heading("the last blow announces the end")
	var player := _player(scene, "DoomedPlayer")
	var piece := _spawn(scene, "DoomedPiece")
	piece._process(0.01)
	var listener := _listener(scene, "player_died")
	_health_of(player).take_damage(100.0)
	ok(piece.is_dead(), "the player is dead")
	same(listener.count, 1, "the death signal was announced")
	_free(piece)
	_free(player)
	listener.free()


## a signal puts the player back on their feet with a full pool.
func _test_a_signal_puts_the_player_back_on_their_feet(scene: Node) -> void:
	heading("a signal puts the player back up")
	var player := _player(scene, "RevivedPlayer")
	var piece := _spawn(scene, "RevivePiece")
	piece.respawn_signal = "revive"
	piece._process(0.01)
	_health_of(player).take_damage(100.0)
	ok(piece.is_dead(), "the player fell")
	piece.receive_signal("revive")
	ok(not piece.is_dead(), "the signal lifted them back up")
	near(piece.current_health(), 100.0, 0.001, "with a full pool")
	_free(piece)
	_free(player)


## the piece does nothing while no map is live.
func _test_it_is_silent_when_no_map_is_live(scene: Node) -> void:
	heading("silent when no map is live")
	var player := _player(scene, "DormantPlayer")
	var piece := _spawn(scene, "DormantPiece")
	Engine.remove_meta("ws_behaviors_live")
	piece._process(0.01)
	near(piece.current_health(), 0.0, 0.001,
		"no health is attached while inactive")
	Engine.set_meta("ws_behaviors_live", true)
	_free(piece)
	_free(player)


## adds a player health piece to the scene and takes its processing over.
func _spawn(scene: Node, node_name: String) -> PlayerHealth:
	var piece := PlayerHealth.new()
	piece.name = node_name
	scene.add_child(piece)
	piece.set_process(false)
	return piece


## adds a body to the player group, so the piece can find it.
func _player(scene: Node, node_name: String) -> Node3D:
	var player := Node3D.new()
	player.name = node_name
	player.add_to_group("player")
	scene.add_child(player)
	return player


## the health component carried by a body, or null.
func _health_of(body: Node3D) -> Health:
	for child in body.get_children(true):
		if child is Health:
			return child as Health
	return null


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "PlayerHealthListener"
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