# WindShear — an object that takes damage and comes apart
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
## a breakable is an object that takes damage and comes apart. these checks
## prove the whole loop really works: it is a solid body carrying health, a shot
## that strikes it wears that health down, and when the health runs dry it
## shatters, announces itself and vanishes. a crate, a barrel and a window are
## all this one piece — and this is the first piece a projectile can really
## destroy, end to end.
extends "res://tests/ws_test.gd"

## the breakable entity.
const Breakable := preload("res://world/kit/ws_kit_breakable.gd")
## the projectile that strikes it.
const Projectile := preload("res://world/kit/ws_kit_projectile.gd")
## the health pool it carries.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "an object that takes damage and comes apart"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_it_builds_a_solid_body_with_health(scene)
	_test_a_wound_does_not_break_it(scene)
	_test_it_shatters_when_its_health_runs_dry(scene)
	_test_a_shot_wears_it_down(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new breakable is a sturdy little box that has not broken.
func _test_defaults() -> void:
	heading("defaults")
	var crate := Breakable.new()
	near(crate.max_health, 30.0, 0.001, "a new breakable has some strength")
	near(crate.size.x, 1.0, 0.001, "a new breakable is a metre across")
	text(crate.break_signal, "broke", "a new breakable announces its shattering")
	ok(not crate.is_broken(), "a new breakable is whole")
	crate.free()


## in the world it builds a collision shape, its box and a pool of health.
func _test_it_builds_a_solid_body_with_health(scene: Node) -> void:
	heading("it builds a solid body with health")
	var crate := _spawn(scene, "Crate")
	ok(_health_of(crate) != null, "the breakable carries health")
	ok(_has(crate, "CollisionShape3D"), "it builds a collision shape")
	ok(_has(crate, "MeshInstance3D"), "it builds the box it appears as")
	_free(crate)


## a breakable that has been wounded but still has health keeps standing.
func _test_a_wound_does_not_break_it(scene: Node) -> void:
	heading("a wound does not break it")
	var crate := _spawn(scene, "HurtCrate")
	var health := _health_of(crate)
	health.take_damage(10.0)
	near(health.health, 20.0, 0.001, "the damage landed")
	crate._process(0.01)
	ok(not crate.is_broken(), "a wounded crate still stands")
	_free(crate)


## when its health runs dry the breakable shatters and says so.
func _test_it_shatters_when_its_health_runs_dry(scene: Node) -> void:
	heading("it shatters when its health runs dry")
	var crate := _spawn(scene, "DoomedCrate")
	var listener := _listener(scene, "broke")
	_health_of(crate).take_damage(100.0)
	crate._process(0.01)
	ok(crate.is_broken(), "it broke when its health ran out")
	same(listener.count, 1, "the break signal was announced")
	listener.free()
	_free(crate)


## a shot that strikes the breakable wears its health down for real.
func _test_a_shot_wears_it_down(scene: Node) -> void:
	heading("a shot wears it down")
	var crate := _spawn(scene, "ShotCrate")
	var projectile := Projectile.new()
	projectile.name = "Shot"
	projectile.damage = 12.0
	projectile.arm_delay = 0.0
	scene.add_child(projectile)
	projectile.launch()
	projectile._on_body_entered(crate)
	near(_health_of(crate).health, 18.0, 0.001, "the shot damaged the crate")
	ok(not crate.is_broken(), "a single shot did not shatter it")
	projectile.free()
	_free(crate)


## a breakable does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var crate := _spawn(scene, "DormantCrate")
	_health_of(crate).take_damage(100.0)
	Engine.remove_meta("ws_behaviors_live")
	crate._process(0.01)
	ok(not crate.is_broken(), "an inactive crate does not shatter")
	Engine.set_meta("ws_behaviors_live", true)
	_free(crate)


## adds a breakable to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Breakable:
	var crate := Breakable.new()
	crate.name = node_name
	scene.add_child(crate)
	crate.set_process(false)
	return crate


## the health pool carried by a breakable, or null.
func _health_of(node: Node) -> Health:
	for child in node.get_children(true):
		if child is Health:
			return child as Health
	return null


## true when the node has a child of the given class.
func _has(node: Node, type_name: String) -> bool:
	for child in node.get_children(true):
		if child.is_class(type_name):
			return true
	return false


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "BreakableListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## frees a node safely, skipping one already queued for deletion.
func _free(node: Node) -> void:
	if node != null and is_instance_valid(node) \
			and not node.is_queued_for_deletion():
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