# WindShear — what the movement code actually permits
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
extends "res://tests/ws_test.gd"

const Probe := preload("res://tests/movement_probe.gd")
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

const SPEED_CEILING := 20.2
const EXPLOIT_MARGIN := 0.5

var _report: Array[Dictionary] = []

func suite_name() -> String:
	return "what the movement permits"

func run() -> void:
	_probe_plain_run()
	_probe_bunny_hop()
	_probe_slide_hop()
	_probe_air_flick()
	_probe_wall_kiss_chain()
	_probe_turnaround()
	_print_report()
	_assert_invariants()

func _probe_plain_run() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(300, func(_frame, input, _controller, _probe):
		input.move = Vector2(1.0, 0.0)
	)
	_record("plain run", probe, "the baseline: hold the stick")
	probe.release()

func _probe_bunny_hop() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(600, func(_frame, input, _controller, _probe):
		input.move = Vector2(1.0, 0.0)
		input.jump_pressed = _probe.grounded
	)
	_record("bunny hop", probe, "jump on every landing")
	probe.release()

func _probe_slide_hop() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(420, func(frame, input, _controller, _probe):
		input.move = Vector2(1.0, 0.0)
		if frame == 120:
			input.slip_pressed = true
		if frame == 121:
			input.jump_pressed = true
	)
	_record("slide-hop", probe, "slide, then jump on the next frame")
	probe.release()

func _probe_air_flick() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(300, func(frame, input, _controller, _probe):
		if frame < 60:
			input.move = Vector2(1.0, 0.0)
		elif frame == 60:
			input.move = Vector2(1.0, 0.0)
			input.jump_pressed = true
		else:
			input.move = Vector2(-1.0, 0.0)
	)
	_record("air flick", probe, "run right, pull left in the air")
	probe.release()

func _probe_wall_kiss_chain() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(600, func(frame, input, _controller, _probe):
		input.move = Vector2(1.0, 0.0)
		input.wall_contact = true
		input.wall_normal = Vector3(0.0, 0.0, 1.0)
		if _probe.grounded and frame > 120:
			input.slip_pressed = true
			input.jump_pressed = true
	)
	_record("wall-kiss chain", probe, "slide and jump against a wall")
	probe.release()

func _probe_turnaround() -> void:
	var probe: Object = Probe.new(Vector3(-24.0, 0.9, 0.0))
	probe.run(300, func(frame, input, _controller, _probe):
		input.move = Vector2(1.0 if frame < 120 else -1.0, 0.0)
	)
	_record("turnaround", probe, "reverse the stick at full speed")
	probe.release()

func _record(name: String, probe: Object, note: String) -> void:
	_report.append({
		"name": name,
		"note": note,
		"peak": probe.peak_speed,
		"final": probe.final_speed,
		"jumps": probe.jumps,
		"slides": probe.slides,
		"kisses": probe.kisses,
		"air": probe.max_air_bonus,
		"z": probe.max_z_velocity,
	})

func _print_report() -> void:
	print("")
	print("    movement discovery report")
	print("    %-16s %8s %8s %6s %6s %6s %8s" % [
		"technique", "peak", "final", "jumps", "slides", "kisses", "air"
	])
	for entry in _report:
		print("    %-16s %8.2f %8.2f %6d %6d %6d %8.2f" % [
			entry["name"], entry["peak"], entry["final"],
			entry["jumps"], entry["slides"], entry["kisses"], entry["air"]
		])
	print("")

func _assert_invariants() -> void:
	heading("the invariants")
	for entry in _report:
		var name: String = entry["name"]
		ok(entry["peak"] <= SPEED_CEILING,
			"%s stays under the %.1f m/s ceiling (%.2f)" % [name, SPEED_CEILING, entry["peak"]])
		ok(is_finite(float(entry["z"])), "%s keeps depth finite" % name)
		ok(entry["air"] <= Tuning.AIR_ACCEL_MAX_CONTRIB + 0.0001,
			"%s respects the air acceleration cap" % name)
		ok(entry["kisses"] <= Tuning.WALL_KISS_CAP,
			"%s respects the wall-jump chain cap." % name)

	heading("the promise")
	var plain := _entry("plain run")
	var hop := _entry("bunny hop")
	ok(hop["peak"] <= plain["peak"] + EXPLOIT_MARGIN,
		"bunny hopping is not a speed exploit (%.2f against %.2f)" % [hop["peak"], plain["peak"]])
	ok(hop["jumps"] > 5, "the bunny hop really did jump repeatedly (%d jumps)" % hop["jumps"])

func _entry(name: String) -> Dictionary:
	for entry in _report:
		if entry["name"] == name:
			return entry
	return {}
