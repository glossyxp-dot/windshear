# WindShear — headless test runner
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General
# Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program.  If not, see <https://www.gnu.org/licenses/>.
##
## runs every suite and exits with a non-zero status if anything failed.
##
## godot --headless --path . res://tests/run_all.tscn
##
## 1266 checks in forty suites
##
## the suites cover the things that break a speed game. frame-exact movement.
## camera behaviour. the performance budget. the code policy. the actors.
##
## a "does the node exist" test would not catch a one-frame coyote time bug. that
## is the bug that ruins a speedrun.
##
## the runner is a scene and not a `--script` main loop. a script main loop does
## not register the autoload singletons. a suite that touches the menu would not
## even compile. the scene loads the game the way the game loads.
extends Node

## the base test class.
const TestCase := preload("res://tests/ws_test.gd")

## the suites, in the order they run.
const SUITES := [
	preload("res://tests/test_tuning.gd"),
	preload("res://tests/test_code_policy.gd"),
	preload("res://tests/test_world_data.gd"),
	preload("res://tests/test_canon.gd"),
	preload("res://tests/test_trenchbroom.gd"),
	preload("res://tests/test_surface.gd"),
	preload("res://tests/test_movement.gd"),
	preload("res://tests/test_movement_characterization.gd"),
	preload("res://tests/test_movement_discovery.gd"),
	preload("res://tests/test_speed_meter.gd"),
	preload("res://tests/test_studio_tools.gd"),
	preload("res://tests/test_custom_entities.gd"),
]

## suites that need a live scene tree.
const SCENE_SUITES := [
	preload("res://tests/test_level_tools.gd"),
	preload("res://tests/test_fps_view.gd"),
	preload("res://tests/test_sandbox.gd"),
	preload("res://tests/test_actors.gd"),
	preload("res://tests/test_behaviors.gd"),
	preload("res://tests/test_fx.gd"),
	preload("res://tests/test_ui.gd"),
	preload("res://tests/test_sequences.gd"),
	preload("res://tests/test_npc.gd"),
	preload("res://tests/test_audio.gd"),
	preload("res://tests/test_spawners.gd"),
	preload("res://tests/test_health.gd"),
	preload("res://tests/test_sensor.gd"),
	preload("res://tests/test_pickup.gd"),
	preload("res://tests/test_camera.gd"),
	preload("res://tests/test_flow.gd"),
	preload("res://tests/test_projectile.gd"),
	preload("res://tests/test_shooter.gd"),
	preload("res://tests/test_hazard.gd"),
	preload("res://tests/test_teleport.gd"),
	preload("res://tests/test_platform.gd"),
	preload("res://tests/test_door.gd"),
	preload("res://tests/test_dialog.gd"),
	preload("res://tests/test_weapon.gd"),
	preload("res://tests/test_heal.gd"),
	preload("res://tests/test_player_health.gd"),
	preload("res://tests/test_checkpoint.gd"),
	preload("res://tests/test_breakable.gd"),
]


func _ready() -> void:
	_run()


func _run() -> void:
	print("")
	print("=== WindShear test suite ===")
	var total_checks := 0
	var total_failures := 0
	var failed_names: PackedStringArray = []

	for suite_script in SUITES:
		var suite: TestCase = suite_script.new()
		print("[ RUN      ] " + suite.suite_name())
		suite.run()
		total_checks += suite.checks
		total_failures += suite.failures.size()
		if suite.failures.size() > 0:
			failed_names.append(suite.suite_name())
			for failure in suite.failures:
				print("[   FAIL   ] " + failure)
		print("[       OK  ] %d checks, %d failures" % [suite.checks, suite.failures.size()])

	# the scene suites need a real scene tree, so they run after the plain
	# ones. there is no room in the project yet, so they get an empty one and
	# build what they need themselves.
	var scene := Node3D.new()
	add_child(scene)
	for _frame in 12:
		await get_tree().physics_frame

	for suite_script in SCENE_SUITES:
		var suite: TestCase = suite_script.new()
		print("[ RUN      ] " + suite.suite_name())
		suite.run_with_scene(scene)
		total_checks += suite.checks
		total_failures += suite.failures.size()
		if suite.failures.size() > 0:
			failed_names.append(suite.suite_name())
			for failure in suite.failures:
				print("[   FAIL   ] " + failure)
		print("[       OK  ] %d checks, %d failures" % [suite.checks, suite.failures.size()])

	scene.free()
	await get_tree().process_frame

	print("")
	if total_failures == 0:
		print("=== %d checks passed ===" % total_checks)
		get_tree().quit(0)
		return

	print("=== %d checks, %d FAILURES ===" % [total_checks, total_failures])
	for name in failed_names:
		print("    failed suite: " + name)
	get_tree().quit(1)
