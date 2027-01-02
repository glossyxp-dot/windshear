# WindShear — the gun the player carries and fires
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
## a weapon is how the player fights back. these checks prove it really fires:
## pulling the trigger launches a projectile, the rate of fire spaces the shots,
## a named target is aimed at, and a signal can pull the trigger too. a pistol,
## a rifle and a slow heavy cannon are all this one piece. the projectile is
## built and saved here as a real scene, so firing is exercised for real.
extends "res://tests/ws_test.gd"

## the weapon entity.
const Weapon := preload("res://world/kit/ws_kit_weapon.gd")
## the projectile a shot is made of, for counting what was fired.
const Projectile := preload("res://world/kit/ws_kit_projectile.gd")
## where the fixture projectile prefab is written.
const FIXTURE_PREFAB := "user://weapon_fixture.tscn"


func suite_name() -> String:
	return "the gun the player carries and fires"


func run_with_scene(scene: Node) -> void:
	_write_prefab()
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_firing_launches_a_shot(scene)
	_test_the_rate_of_fire_spaces_the_shots(scene)
	_test_a_named_target_is_aimed_at(scene)
	_test_a_signal_pulls_the_trigger(scene)
	_test_it_is_not_ready_while_cooling(scene)
	_test_it_is_silent_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	_clear_shots(scene)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_PREFAB))


## a new weapon holds no shot and has fired nothing.
func _test_defaults() -> void:
	heading("defaults")
	var weapon := Weapon.new()
	text(weapon.projectile_path, "", "a new weapon holds no projectile yet")
	near(weapon.fire_rate, 3.0, 0.001, "a new weapon has a rate of fire")
	ok(not weapon.is_ready(), "with no projectile it is not ready")
	same(weapon.fired_count(), 0, "a new weapon has fired nothing")
	weapon.free()


## pulling the trigger launches a projectile into the world.
func _test_firing_launches_a_shot(scene: Node) -> void:
	heading("firing launches a shot")
	var weapon := _spawn(scene, "TestWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 100.0
	var before := _count_shots(scene)
	var fired := weapon.try_fire()
	ok(fired, "firing reports a shot left the barrel")
	same(_count_shots(scene) - before, 1, "a projectile appeared in the world")
	same(weapon.fired_count(), 1, "the weapon counts the shot")
	_clear_shots(scene)
	weapon.free()


## the rate of fire blocks a second shot until the cooldown has lapsed.
func _test_the_rate_of_fire_spaces_the_shots(scene: Node) -> void:
	heading("the rate of fire spaces the shots")
	var weapon := _spawn(scene, "RateWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 1.0
	weapon.try_fire()
	weapon.try_fire()
	same(weapon.fired_count(), 1, "the cooldown blocks a second shot")
	weapon._process(1.1)
	weapon.try_fire()
	same(weapon.fired_count(), 2, "once the cooldown lapses it fires again")
	_clear_shots(scene)
	weapon.free()


## a weapon with a named target points its shot at that target.
func _test_a_named_target_is_aimed_at(scene: Node) -> void:
	heading("a named target is aimed at")
	var target := Node3D.new()
	target.name = "WeaponTarget"
	target.position = Vector3(0.0, 0.0, -20.0)
	scene.add_child(target)
	var weapon := _spawn(scene, "AimWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 100.0
	weapon.target_name = "WeaponTarget"
	weapon.try_fire()
	var shot := _find_shot(scene)
	ok(shot != null, "the weapon launched a shot")
	if shot != null:
		var to_target := (target.global_position
			- shot.global_position).normalized()
		ok(shot.direction.dot(to_target) > 0.99, "the shot is aimed at the target")
	_clear_shots(scene)
	weapon.free()
	target.free()


## a signal can pull the trigger just as the fire button can.
func _test_a_signal_pulls_the_trigger(scene: Node) -> void:
	heading("a signal pulls the trigger")
	var weapon := _spawn(scene, "SignalWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 100.0
	weapon.fire_signal = "shoot"
	var before := _count_shots(scene)
	weapon.receive_signal("shoot")
	same(_count_shots(scene) - before, 1, "the signal fired the weapon")
	_clear_shots(scene)
	weapon.free()


## a weapon is not ready again until its cooldown has run out.
func _test_it_is_not_ready_while_cooling(scene: Node) -> void:
	heading("it is not ready while cooling")
	var weapon := _spawn(scene, "CoolWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 10.0
	ok(weapon.is_ready(), "a weapon with a projectile is ready")
	weapon.try_fire()
	ok(not weapon.is_ready(), "after firing it is cooling, not ready")
	_clear_shots(scene)
	weapon.free()


## a weapon does not fire while no map is live.
func _test_it_is_silent_when_no_map_is_live(scene: Node) -> void:
	heading("silent when no map is live")
	var weapon := _spawn(scene, "DormantWeapon")
	weapon.projectile_path = FIXTURE_PREFAB
	weapon.fire_rate = 100.0
	Engine.remove_meta("ws_behaviors_live")
	var fired := weapon.try_fire()
	ok(not fired, "an inactive weapon does not fire")
	same(weapon.fired_count(), 0, "an inactive weapon counts no shots")
	Engine.set_meta("ws_behaviors_live", true)
	weapon.free()


## adds a weapon to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Weapon:
	var weapon := Weapon.new()
	weapon.name = node_name
	scene.add_child(weapon)
	weapon.set_process(false)
	return weapon


## builds a projectile prefab and saves it, so the weapon loads a real scene.
func _write_prefab() -> void:
	var shot := Projectile.new()
	shot.name = "WeaponShot"
	var packed := PackedScene.new()
	if packed.pack(shot) == OK:
		ResourceSaver.save(packed, FIXTURE_PREFAB)
	shot.free()


## counts the projectile shots currently in the scene.
func _count_shots(scene: Node) -> int:
	var total := 0
	for child in scene.get_children():
		if child is Projectile:
			total += 1
	return total


## the first projectile shot in the scene, or null.
func _find_shot(scene: Node) -> Projectile:
	for child in scene.get_children():
		if child is Projectile:
			return child as Projectile
	return null


## frees every projectile shot in the scene.
func _clear_shots(scene: Node) -> void:
	for child in scene.get_children():
		if child is Projectile:
			child.free()