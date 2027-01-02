# WindShear — a shot that flies and hurts what it strikes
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
## a projectile is a shot. these checks prove it really flies and really hurts:
## it travels in its direction, gravity bends its path, its life runs out, a
## strike drains the health of what it hits, the group filter spares the wrong
## bodies, and a piercing shot keeps going. a bullet, an arrow and a fireball
## are all this one piece.
extends "res://tests/ws_test.gd"

## the projectile entity.
const Projectile := preload("res://world/kit/ws_kit_projectile.gd")
## the health component a strike damages.
const Health := preload("res://world/kit/ws_kit_health.gd")


func suite_name() -> String:
	return "a shot that flies and hurts what it strikes"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_it_flies_in_its_direction(scene)
	_test_gravity_bends_its_path(scene)
	_test_its_life_runs_out(scene)
	_test_a_strike_drains_health(scene)
	_test_a_strike_announces_itself(scene)
	_test_the_group_filter_spars_the_wrong_bodies(scene)
	_test_a_piercing_shot_keeps_flying(scene)
	_test_armed_delay_ignores_early_strikes(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new shot is ready to fly straight ahead with a sensible punch.
func _test_defaults() -> void:
	heading("defaults")
	var shot := Projectile.new()
	near(shot.speed, 20.0, 0.001, "a new shot has a flying speed")
	near(shot.damage, 10.0, 0.001, "a new shot has a sensible punch")
	ok(shot.auto_launch, "a new shot launches on its own")
	ok(not shot.piercing, "a new shot stops at its first strike")
	text(shot.hit_group, "", "a new shot strikes anyone with health")
	shot.free()


## a launched shot travels along its direction.
func _test_it_flies_in_its_direction(scene: Node) -> void:
	heading("it flies in its direction")
	var shot := _spawn(scene, "FlyShot")
	shot.direction = Vector3(0.0, 0.0, -1.0)
	shot.speed = 10.0
	shot.gravity_scale = 0.0
	shot.lifetime = 0.0
	shot.launch()
	var start := shot.global_position
	shot._fly(1.0)
	ok(shot.global_position.z < start.z - 9.0, "the shot flew forward")
	_free(shot)


## gravity pulls a shot down while it flies forward.
func _test_gravity_bends_its_path(scene: Node) -> void:
	heading("gravity bends its path")
	var shot := _spawn(scene, "GravityShot")
	shot.direction = Vector3(1.0, 0.0, 0.0)
	shot.speed = 10.0
	shot.gravity_scale = 1.0
	shot.lifetime = 0.0
	shot.launch()
	var start := shot.global_position
	shot._fly(0.5)
	ok(shot.global_position.x > start.x, "the shot still flies forward")
	ok(shot.global_position.y < start.y, "gravity pulled it down")
	_free(shot)


## a shot vanishes once its life runs out.
func _test_its_life_runs_out(scene: Node) -> void:
	heading("its life runs out")
	var shot := _spawn(scene, "TimedShot")
	shot.lifetime = 0.5
	shot.launch()
	shot._fly(0.6)
	ok(shot.is_queued_for_deletion(), "the shot retires when its life ends")
	_free(shot)


## a strike drains the health of the body it hits.
func _test_a_strike_drains_health(scene: Node) -> void:
	heading("a strike drains health")
	var body := _target(scene, "StruckTarget", 100.0, "")
	var shot := _spawn(scene, "DamageShot")
	shot.damage = 25.0
	shot.piercing = true
	shot.arm_delay = 0.0
	shot.launch()
	shot._on_body_entered(body)
	near(_health_of(body).health, 75.0, 0.001, "the strike dealt its damage")
	_free(shot)
	_free(body)


## a strike broadcasts its signal onto the backbone.
func _test_a_strike_announces_itself(scene: Node) -> void:
	heading("a strike announces itself")
	var body := _target(scene, "LoudTarget", 100.0, "")
	var listener := _listener(scene, "boom")
	var shot := _spawn(scene, "LoudShot")
	shot.piercing = true
	shot.arm_delay = 0.0
	shot.impact_signal = "boom"
	shot.launch()
	shot._on_body_entered(body)
	same(listener.count, 1, "the impact signal reached a listener")
	_free(shot)
	_free(body)
	listener.free()


## the group filter spares bodies that are not in the chosen group.
func _test_the_group_filter_spars_the_wrong_bodies(scene: Node) -> void:
	heading("the group filter spares the wrong bodies")
	var enemy := _target(scene, "Enemy", 100.0, "enemy")
	var civilian := _target(scene, "Civilian", 100.0, "")
	var shot := _spawn(scene, "FilterShot")
	shot.damage = 25.0
	shot.piercing = true
	shot.arm_delay = 0.0
	shot.hit_group = "enemy"
	shot.launch()
	shot._on_body_entered(civilian)
	near(_health_of(civilian).health, 100.0, 0.001,
		"a body outside the group is spared")
	shot._on_body_entered(enemy)
	near(_health_of(enemy).health, 75.0, 0.001,
		"a body in the group is struck")
	_free(shot)
	_free(enemy)
	_free(civilian)


## a piercing shot keeps flying and does not strike the same body twice.
func _test_a_piercing_shot_keeps_flying(scene: Node) -> void:
	heading("a piercing shot keeps flying")
	var body := _target(scene, "PierceTarget", 100.0, "")
	var shot := _spawn(scene, "PierceShot")
	shot.damage = 25.0
	shot.piercing = true
	shot.arm_delay = 0.0
	shot.launch()
	shot._on_body_entered(body)
	ok(not shot.is_queued_for_deletion(), "a piercing shot does not vanish")
	shot._on_body_entered(body)
	near(_health_of(body).health, 75.0, 0.001,
		"the same body is only struck once")
	_free(shot)
	_free(body)


## a shot ignores strikes for a moment after launch, so it spares its own gun.
func _test_armed_delay_ignores_early_strikes(scene: Node) -> void:
	heading("armed delay ignores early strikes")
	var body := _target(scene, "CloseTarget", 100.0, "")
	var shot := _spawn(scene, "DelayedShot")
	shot.arm_delay = 1.0
	shot.launch()
	shot._on_body_entered(body)
	near(_health_of(body).health, 100.0, 0.001,
		"a shot ignores strikes while it is arming")
	_free(shot)
	_free(body)


## a shot does not launch or fly while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var shot := _spawn(scene, "DormantShot")
	Engine.remove_meta("ws_behaviors_live")
	shot._process(0.01)
	ok(not shot.is_flying(), "an inactive shot does not launch")
	Engine.set_meta("ws_behaviors_live", true)
	_free(shot)


## adds a projectile to the scene.
func _spawn(scene: Node, node_name: String) -> Projectile:
	var shot := Projectile.new()
	shot.name = node_name
	scene.add_child(shot)
	shot.set_process(false)
	return shot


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
	listener.name = "ProjectileListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## frees a node safely, whether or not it was queued for deletion.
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