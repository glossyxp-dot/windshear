# WindShear — a zone that mends whatever stands in it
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
## a heal zone is the opposite of a hazard. these checks prove it really mends:
## walking in restores hit points at once, staying inside keeps restoring them on
## a rhythm, walking out stops the mending, it never overfills the pool, the
## group filter spares the wrong bodies, and a body with no health is ignored. a
## health fountain, a respawn room and a regen aura are all this one piece.
extends "res://tests/ws_test.gd"

## the heal zone entity.
const Heal := preload("res://world/kit/ws_kit_heal.gd")
## the health component a zone mends.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "a zone that mends whatever stands in it"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_walking_in_mends_health(scene)
	_test_staying_inside_keeps_mending(scene)
	_test_it_never_overfills_the_pool(scene)
	_test_walking_out_stops_the_mending(scene)
	_test_the_group_filter_spares_the_wrong_bodies(scene)
	_test_a_mend_announces_itself(scene)
	_test_a_body_with_no_health_is_ignored(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new zone mends a sensible amount on a sensible rhythm, watching the player.
func _test_defaults() -> void:
	heading("defaults")
	var zone := Heal.new()
	near(zone.heal_amount, 10.0, 0.001, "a new zone has a sensible mend")
	near(zone.interval, 1.0, 0.001, "a new zone mends on a rhythm")
	text(zone.only_group, "player", "a new zone watches the player")
	zone.free()


## walking into a heal zone restores hit points at once.
func _test_walking_in_mends_health(scene: Node) -> void:
	heading("walking in mends health")
	var body := _target(scene, "MendedTarget", 100.0, 50.0, "player")
	var zone := _spawn(scene, "HealZone")
	zone.heal_amount = 25.0
	zone._on_body_entered(body)
	near(_health_of(body).health, 75.0, 0.001, "stepping in healed at once")
	_free(zone)
	_free(body)


## staying inside keeps restoring hit points on the rhythm.
func _test_staying_inside_keeps_mending(scene: Node) -> void:
	heading("staying inside keeps mending")
	var body := _target(scene, "RegenTarget", 100.0, 50.0, "player")
	var zone := _spawn(scene, "RegenZone")
	zone.heal_amount = 10.0
	zone.interval = 0.5
	zone._on_body_entered(body)
	near(_health_of(body).health, 60.0, 0.001, "the first mend landed")
	zone._process(0.6)
	near(_health_of(body).health, 70.0, 0.001, "the rhythm mended again")
	zone._process(0.6)
	near(_health_of(body).health, 80.0, 0.001, "and again after that")
	_free(zone)
	_free(body)


## mending never pushes a body's health past its maximum.
func _test_it_never_overfills_the_pool(scene: Node) -> void:
	heading("it never overfills the pool")
	var body := _target(scene, "FullTarget", 100.0, 95.0, "player")
	var zone := _spawn(scene, "FullZone")
	zone.heal_amount = 25.0
	zone._on_body_entered(body)
	near(_health_of(body).health, 100.0, 0.001,
		"healing stops at the maximum, not beyond it")
	_free(zone)
	_free(body)


## walking out of a heal zone stops the mending.
func _test_walking_out_stops_the_mending(scene: Node) -> void:
	heading("walking out stops the mending")
	var body := _target(scene, "LeftTarget", 100.0, 50.0, "player")
	var zone := _spawn(scene, "LeaveZone")
	zone.heal_amount = 10.0
	zone.interval = 0.5
	zone._on_body_entered(body)
	near(_health_of(body).health, 60.0, 0.001, "the first mend landed")
	zone._on_body_exited(body)
	zone._process(1.0)
	near(_health_of(body).health, 60.0, 0.001,
		"once outside, the rhythm stops mending")
	_free(zone)
	_free(body)


## the group filter spares bodies that are not in the chosen group.
func _test_the_group_filter_spares_the_wrong_bodies(scene: Node) -> void:
	heading("the group filter spares the wrong bodies")
	var hero := _target(scene, "Hero", 100.0, 50.0, "player")
	var civilian := _target(scene, "Civilian", 100.0, 50.0, "")
	var zone := _spawn(scene, "FilterZone")
	zone.heal_amount = 25.0
	zone.only_group = "player"
	zone._on_body_entered(civilian)
	near(_health_of(civilian).health, 50.0, 0.001,
		"a body outside the group is spared")
	zone._on_body_entered(hero)
	near(_health_of(hero).health, 75.0, 0.001, "a body in the group is mended")
	_free(zone)
	_free(hero)
	_free(civilian)


## a mend broadcasts its signal onto the backbone.
func _test_a_mend_announces_itself(scene: Node) -> void:
	heading("a mend announces itself")
	var body := _target(scene, "LoudTarget", 100.0, 50.0, "player")
	var listener := _listener(scene, "mended")
	var zone := _spawn(scene, "LoudZone")
	zone.heal_signal = "mended"
	zone._on_body_entered(body)
	same(listener.count, 1, "the heal signal reached a listener")
	_free(zone)
	_free(body)
	listener.free()


## a body with no health is walked through without harm or error.
func _test_a_body_with_no_health_is_ignored(scene: Node) -> void:
	heading("a body with no health is ignored")
	var rock := Node3D.new()
	rock.name = "Rock"
	scene.add_child(rock)
	var zone := _spawn(scene, "RockZone")
	zone._on_body_entered(rock)
	ok(true, "a heal zone walks through a body with no health without error")
	_free(zone)
	_free(rock)


## a heal zone does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var body := _target(scene, "DormantTarget", 100.0, 50.0, "player")
	var zone := _spawn(scene, "DormantZone")
	zone.heal_amount = 25.0
	Engine.remove_meta("ws_behaviors_live")
	zone._on_body_entered(body)
	near(_health_of(body).health, 50.0, 0.001,
		"an inactive zone mends no one")
	Engine.set_meta("ws_behaviors_live", true)
	_free(zone)
	_free(body)


## adds a heal zone to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Heal:
	var zone := Heal.new()
	zone.name = node_name
	scene.add_child(zone)
	zone.set_process(false)
	return zone


## adds a body with a health component, optionally in a group.
func _target(scene: Node, node_name: String, max_hp: float,
		current_hp: float, group: String) -> Node3D:
	var body := Node3D.new()
	body.name = node_name
	if not group.is_empty():
		body.add_to_group(group)
	scene.add_child(body)
	var health := Health.new()
	health.name = "Health"
	health.max_health = max_hp
	health.health = current_hp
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
	listener.name = "HealListener"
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