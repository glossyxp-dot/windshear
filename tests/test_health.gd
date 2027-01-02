# WindShear — health, damage and death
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
## health is what makes a target hurtable. these checks prove the pool really
## drains, that healing really refills it, that a hit and a death really fire
## their signals onto the backbone, and that damage can arrive from a signal as
## well as from code. an enemy that can be hurt is built from all of this.
extends "res://tests/ws_test.gd"

## the health entity.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "health, damage and death"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_damage_drains_the_pool(scene)
	_test_heal_refills()
	_test_death_fires_its_signal(scene)
	_test_damage_can_arrive_by_signal(scene)
	_test_a_dead_target_stays_dead(scene)
	Engine.remove_meta("ws_behaviors_live")


## a new health node starts full and alive.
func _test_defaults() -> void:
	heading("defaults")
	var health := Health.new()
	near(health.max_health, 100.0, 0.001, "a new target has 100 hit points")
	near(health.health_fraction(), 1.0, 0.001, "a new target is at full health")
	ok(not health.is_dead(), "a new target is alive")
	health.free()


## taking damage drains the pool and reports the fraction left.
func _test_damage_drains_the_pool(scene: Node) -> void:
	heading("damage drains the pool")
	var health := _spawn(scene, "HurtTarget")
	health.max_health = 100.0
	health.health = 100.0
	health.flash_on_hit = false
	var hurt := health.take_damage(30.0)
	ok(hurt, "taking damage reports that it landed")
	near(health.health, 70.0, 0.001, "the pool drains by the damage")
	near(health.health_fraction(), 0.7, 0.001, "the fraction left is right")
	health.free()


## healing refills the pool but never past the maximum.
func _test_heal_refills() -> void:
	heading("heal refills")
	var health := Health.new()
	health.max_health = 100.0
	health.health = 40.0
	health.heal(15.0)
	near(health.health, 55.0, 0.001, "healing adds hit points")
	health.heal(1000.0)
	near(health.health, 100.0, 0.001, "healing never passes the maximum")
	health.free()


## reaching zero dies and broadcasts the death signal.
func _test_death_fires_its_signal(scene: Node) -> void:
	heading("death fires its signal")
	var health := _spawn(scene, "DoomedTarget")
	health.max_health = 50.0
	health.health = 50.0
	health.flash_on_hit = false
	health.destroy_on_death = false
	health.on_death_signal = "enemy_died"
	var listener := _listener(scene, "enemy_died")
	health.take_damage(50.0)
	ok(health.is_dead(), "an empty pool is dead")
	ok(listener.fired, "the death signal reached a listener")
	health.free()


## damage can arrive from a named signal as well as from code.
func _test_damage_can_arrive_by_signal(scene: Node) -> void:
	heading("damage by signal")
	var health := _spawn(scene, "SignalHurtTarget")
	health.max_health = 100.0
	health.health = 100.0
	health.flash_on_hit = false
	health.damage_signal = "burn"
	health.damage_amount = 25.0
	health.receive_signal("burn")
	near(health.health, 75.0, 0.001, "the signal dealt its damage")
	health.receive_signal("other")
	near(health.health, 75.0, 0.001, "an unrelated signal does no harm")
	health.free()


## a dead target ignores further damage.
func _test_a_dead_target_stays_dead(scene: Node) -> void:
	heading("a dead target stays dead")
	var health := _spawn(scene, "CorpseTarget")
	health.max_health = 10.0
	health.health = 10.0
	health.flash_on_hit = false
	health.destroy_on_death = false
	health.take_damage(10.0)
	ok(health.is_dead(), "the target died")
	var again := health.take_damage(5.0)
	ok(not again, "a dead target takes no more damage")
	near(health.health, 0.0, 0.001, "the pool stays empty")
	health.free()


## adds a health node to the scene.
func _spawn(scene: Node, node_name: String) -> Health:
	var health := Health.new()
	health.name = node_name
	scene.add_child(health)
	return health


## a minimal listener that records when it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _SignalListener.new()
	listener.name = "HealthListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## a listener that joins the signal group and records what it hears.
class _SignalListener extends Node:
	var signal_in := ""
	var fired := false

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			fired = true
