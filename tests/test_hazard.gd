# WindShear — a zone that keeps hurting whatever stands in it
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
## a hazard will not leave things alone. these checks prove it really hurts:
## walking in costs hit points at once, staying inside keeps costing them on a
## rhythm, walking out stops the bleeding, the group filter spares the wrong
## bodies, and a body with no health is simply ignored. lava, poison and grinders
## are all this one piece.
extends "res://tests/ws_test.gd"

## the hazard entity.
const Hazard := preload("res://world/kit/ws_kit_hazard.gd")
## the health component a hazard drains.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "a zone that keeps hurting whatever stands in it"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_walking_in_costs_health(scene)
	_test_staying_inside_keeps_costing(scene)
	_test_walking_out_stops_the_bleeding(scene)
	_test_the_group_filter_spares_the_wrong_bodies(scene)
	_test_a_strike_announces_itself(scene)
	_test_a_body_with_no_health_is_ignored(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new hazard burns for a sensible amount on a sensible rhythm.
func _test_defaults() -> void:
	heading("defaults")
	var hazard := Hazard.new()
	near(hazard.damage, 10.0, 0.001, "a new hazard has a sensible burn")
	near(hazard.interval, 0.5, 0.001, "a new hazard burns on a rhythm")
	text(hazard.only_group, "", "a new hazard hurts anyone with health")
	hazard.free()


## walking into a hazard costs hit points at once.
func _test_walking_in_costs_health(scene: Node) -> void:
	heading("walking in costs health")
	var body := _target(scene, "BurnTarget", 100.0, "")
	var hazard := _spawn(scene, "FireHazard")
	hazard.damage = 25.0
	hazard._on_body_entered(body)
	near(_health_of(body).health, 75.0, 0.001, "stepping in hurt at once")
	_free(hazard)
	_free(body)


## staying inside keeps costing hit points on the rhythm.
func _test_staying_inside_keeps_costing(scene: Node) -> void:
	heading("staying inside keeps costing")
	var body := _target(scene, "PoisonTarget", 100.0, "")
	var hazard := _spawn(scene, "PoisonHazard")
	hazard.damage = 10.0
	hazard.interval = 0.5
	hazard._on_body_entered(body)
	near(_health_of(body).health, 90.0, 0.001, "the first burn landed")
	hazard._process(0.6)
	near(_health_of(body).health, 80.0, 0.001, "the rhythm burned again")
	hazard._process(0.6)
	near(_health_of(body).health, 70.0, 0.001, "and again after that")
	_free(hazard)
	_free(body)


## walking out of a hazard stops the bleeding.
func _test_walking_out_stops_the_bleeding(scene: Node) -> void:
	heading("walking out stops the bleeding")
	var body := _target(scene, "EscapedTarget", 100.0, "")
	var hazard := _spawn(scene, "CooldownHazard")
	hazard.damage = 10.0
	hazard.interval = 0.5
	hazard._on_body_entered(body)
	near(_health_of(body).health, 90.0, 0.001, "the first burn landed")
	hazard._on_body_exited(body)
	hazard._process(1.0)
	near(_health_of(body).health, 90.0, 0.001,
		"once outside, the rhythm stops burning")
	_free(hazard)
	_free(body)


## the group filter spares bodies that are not in the chosen group.
func _test_the_group_filter_spares_the_wrong_bodies(scene: Node) -> void:
	heading("the group filter spares the wrong bodies")
	var enemy := _target(scene, "Enemy", 100.0, "enemy")
	var civilian := _target(scene, "Civilian", 100.0, "")
	var hazard := _spawn(scene, "SelectHazard")
	hazard.damage = 25.0
	hazard.only_group = "enemy"
	hazard._on_body_entered(civilian)
	near(_health_of(civilian).health, 100.0, 0.001,
		"a body outside the group is spared")
	hazard._on_body_entered(enemy)
	near(_health_of(enemy).health, 75.0, 0.001,
		"a body in the group is burned")
	_free(hazard)
	_free(enemy)
	_free(civilian)


## a strike broadcasts its signal onto the backbone.
func _test_a_strike_announces_itself(scene: Node) -> void:
	heading("a strike announces itself")
	var body := _target(scene, "LoudTarget", 100.0, "")
	var listener := _listener(scene, "burned")
	var hazard := _spawn(scene, "LoudHazard")
	hazard.damage_signal = "burned"
	hazard._on_body_entered(body)
	same(listener.count, 1, "the damage signal reached a listener")
	_free(hazard)
	_free(body)
	listener.free()


## a body with no health is walked through without harm or error.
func _test_a_body_with_no_health_is_ignored(scene: Node) -> void:
	heading("a body with no health is ignored")
	var rock := Node3D.new()
	rock.name = "Rock"
	scene.add_child(rock)
	var hazard := _spawn(scene, "RockHazard")
	hazard.damage = 25.0
	hazard._on_body_entered(rock)
	ok(true, "a hazard walks through a body with no health without error")
	_free(hazard)
	_free(rock)


## a hazard does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var body := _target(scene, "DormantTarget", 100.0, "")
	var hazard := _spawn(scene, "DormantHazard")
	hazard.damage = 25.0
	Engine.remove_meta("ws_behaviors_live")
	hazard._on_body_entered(body)
	near(_health_of(body).health, 100.0, 0.001,
		"an inactive hazard burns no one")
	Engine.set_meta("ws_behaviors_live", true)
	_free(hazard)
	_free(body)


## adds a hazard to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Hazard:
	var hazard := Hazard.new()
	hazard.name = node_name
	scene.add_child(hazard)
	hazard.set_process(false)
	return hazard


## adds a body with a health component, optionally in a group.
func _target(scene: Node, node_name: String, hp: float,
		group: String) -> Node3D:
	var body := Node3D.new()
	body.name = node_name
	if not group.is_empty():
		body.add_to_group(group)
	scene.add_child(body)
	var health := Health.new()
	health.name = "Health"
	health.max_health = hp
	health.health = hp
	health.flash_on_hit = false
	body.add_child(health)
	return body


## the health component carried by a body.
func _health_of(body: Node3D) -> Health:
	for child in body.get_children(true):
		if child is Health:
			return child as Health
	return null


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "HazardListener"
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