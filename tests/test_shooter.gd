# WindShear — a gun or turret that launches shots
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
## a shooter launches projectile prefabs. these checks prove it really fires: a
## shot appears when it fires, the count is respected, a named target is aimed
## at, an interval spaces the shots out, and a signal pulls the trigger. a pistol,
## a turret and a volley are all this one piece. the projectile is built and saved
## here as a real scene, so firing is exercised for real.
extends "res://tests/ws_test.gd"

## the shooter entity.
const Shooter := preload("res://world/kit/ws_kit_shooter.gd")
## the projectile a shot is made of, for counting what was fired.
const Projectile := preload("res://world/kit/ws_kit_projectile.gd")
## where the fixture projectile prefab is written.
const FIXTURE_PREFAB := "user://shooter_fixture.tscn"


func suite_name() -> String:
	return "a gun or turret that launches shots"


func run_with_scene(scene: Node) -> void:
	_write_prefab()
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_trigger_names_line_up()
	_test_firing_launches_a_shot(scene)
	_test_the_count_is_respected(scene)
	_test_a_named_target_is_aimed_at(scene)
	_test_an_interval_spaces_the_shots_out(scene)
	_test_a_signal_pulls_the_trigger(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	_clear_shots(scene)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_PREFAB))


## a new shooter fires one shot on its own, straight ahead.
func _test_defaults() -> void:
	heading("defaults")
	var shooter := Shooter.new()
	same(int(shooter.trigger), int(Shooter.Trigger.START),
		"a new shooter fires on its own")
	same(shooter.count, 1, "a new shooter fires one shot")
	text(shooter.target_name, "", "a new shooter aims straight ahead")
	text(shooter.projectile_path, "", "a new shooter has no projectile yet")
	shooter.free()


## the dropdown names match the enum order.
func _test_the_trigger_names_line_up() -> void:
	heading("the trigger names line up")
	same(Shooter.TRIGGER_NAMES.size(), Shooter.Trigger.size(),
		"one name per trigger")
	text(str(Shooter.TRIGGER_NAMES[int(Shooter.Trigger.SIGNAL)]), "signal",
		"the signal trigger is named signal")


## firing launches exactly one projectile into the world.
func _test_firing_launches_a_shot(scene: Node) -> void:
	heading("firing launches a shot")
	var shooter := _spawn(scene, "SingleShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.START
	shooter.count = 1
	shooter.interval = 0.0
	var before := _count_shots(scene)
	shooter._process(0.01)
	same(_count_shots(scene) - before, 1, "one shot appeared in the world")
	same(shooter.fired_count(), 1, "the shooter reports one shot fired")
	_clear_shots(scene)
	shooter.free()


## the shooter fires as many shots as its count says, no more.
func _test_the_count_is_respected(scene: Node) -> void:
	heading("the count is respected")
	var shooter := _spawn(scene, "BurstShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.START
	shooter.count = 3
	shooter.interval = 0.0
	var before := _count_shots(scene)
	shooter._process(0.01)
	same(_count_shots(scene) - before, 3, "three shots appeared at once")
	shooter._process(0.01)
	same(_count_shots(scene) - before, 3, "and no more after the count")
	_clear_shots(scene)
	shooter.free()


## a shooter with a named target points its shot at that target.
func _test_a_named_target_is_aimed_at(scene: Node) -> void:
	heading("a named target is aimed at")
	var target := Node3D.new()
	target.name = "AimTarget"
	target.position = Vector3(0.0, 0.0, -20.0)
	scene.add_child(target)
	var shooter := _spawn(scene, "AimShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.START
	shooter.count = 1
	shooter.interval = 0.0
	shooter.muzzle_offset = Vector3.ZERO
	shooter.target_name = "AimTarget"
	shooter._process(0.01)
	var shot := _find_shot(scene)
	ok(shot != null, "the shooter launched a shot")
	if shot != null:
		var to_target := (target.global_position - shot.global_position).normalized()
		ok(shot.direction.dot(to_target) > 0.99,
			"the shot is aimed at the target")
	_clear_shots(scene)
	shooter.free()
	target.free()


## an interval releases the shots one per interval instead of all at once.
func _test_an_interval_spaces_the_shots_out(scene: Node) -> void:
	heading("an interval spaces the shots out")
	var shooter := _spawn(scene, "TimedShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.START
	shooter.count = 3
	shooter.interval = 0.5
	var before := _count_shots(scene)
	shooter._process(0.01)
	same(_count_shots(scene) - before, 0, "no shots before the first interval")
	shooter._process(0.6)
	same(_count_shots(scene) - before, 1, "one shot appears after one interval")
	_clear_shots(scene)
	shooter.free()


## a signal-triggered shooter stays quiet until it hears its name.
func _test_a_signal_pulls_the_trigger(scene: Node) -> void:
	heading("a signal pulls the trigger")
	var shooter := _spawn(scene, "SignalShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.SIGNAL
	shooter.signal_in = "fire"
	shooter.count = 1
	shooter.interval = 0.0
	var before := _count_shots(scene)
	shooter._process(0.01)
	same(_count_shots(scene) - before, 0, "no shots before the signal")
	shooter.receive_signal("fire")
	same(_count_shots(scene) - before, 1, "the signal fires the shooter")
	_clear_shots(scene)
	shooter.free()


## a shooter does nothing while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var shooter := _spawn(scene, "DormantShooter")
	shooter.projectile_path = FIXTURE_PREFAB
	shooter.trigger = Shooter.Trigger.START
	shooter.count = 1
	shooter.interval = 0.0
	var before := _count_shots(scene)
	Engine.remove_meta("ws_behaviors_live")
	shooter._process(0.01)
	same(_count_shots(scene) - before, 0, "an inactive shooter does not fire")
	Engine.set_meta("ws_behaviors_live", true)
	shooter.free()


## adds a shooter to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Shooter:
	var shooter := Shooter.new()
	shooter.name = node_name
	scene.add_child(shooter)
	shooter.set_process(false)
	return shooter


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


## builds a projectile prefab and saves it, so the shooter loads a real scene.
func _write_prefab() -> void:
	var shot := Projectile.new()
	shot.name = "ShooterShot"
	var packed := PackedScene.new()
	if packed.pack(shot) == OK:
		ResourceSaver.save(packed, FIXTURE_PREFAB)
	shot.free()