# WindShear — measures the shape of a jump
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
## Flies the jump and says what it felt like.
##
## [codeblock]
## godot --headless --path . --script res://tools/measure_jump.gd
## [/codeblock]
##
## The numbers a room is built against: how long the jump hangs, how high it
## goes, how much ground it covers and how far the line can be moved in the
## air. Change a constant in `ws_tuning.gd`, run this again, and the shape of
## the movement moves in front of you.
extends SceneTree

## The movement simulation.
const Controller := preload("res://addons/windshear/movement/lancer_controller.gd")
## One frame of input.
const InputState := preload("res://addons/windshear/movement/lancer_input.gd")
## The movement numbers.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

## One physics frame, in seconds.
const DT := 1.0 / 60.0


func _init() -> void:
	print("gravity %.1f m/s2, jump %.1f m/s, air accel %.1f m/s2, air cap %.1f m/s" % [
		Tuning.GRAVITY, Tuning.JUMP_VELOCITY, Tuning.AIR_ACCEL,
		Tuning.AIR_ACCEL_MAX_CONTRIB])
	print("")
	_report("full-hold jump, from a dead stop", _fly(0.0, Vector2(0.0, 1.0), false))
	_report("full-hold jump, at the run speed", _fly(Tuning.MAX_RUN_SPEED, Vector2(0.0, 1.0), false))
	_report("short hop, button released early", _fly(0.0, Vector2(0.0, 1.0), true))
	_report("jump at the run speed, holding right", _fly(Tuning.MAX_RUN_SPEED, Vector2(1.0, 0.0), false))
	_report("jump at the run speed, holding forward and right", _fly(Tuning.MAX_RUN_SPEED, Vector2(1.0, 1.0), false))
	quit()


## Prints one measured jump.
func _report(name: String, result: Dictionary) -> void:
	print("%s" % name)
	print("  %.3f s in the air (%d frames), apex %.2f m" % [
		float(result["airtime"]), int(result["frames"]), float(result["apex"])])
	print("  %.2f m ahead, %.2f m to the right" % [
		float(result["ahead"]), float(result["across"])])


## Flies one jump and says what happened.
##
## [param start_speed] is the forward speed going into the jump.
## [param move] is the stick direction held through the whole flight.
## [param cut_early] releases the jump button after eight frames.
func _fly(start_speed: float, move: Vector2, cut_early: bool) -> Dictionary:
	var controller := Controller.new()
	var input := InputState.new()
	input.on_floor = true
	input.move = move
	controller.velocity = Vector3(0.0, 0.0, -start_speed)

	input.jump_pressed = true
	input.jump_held = true
	controller.simulate(DT, input)
	input.jump_pressed = false

	var frames := 0
	var apex := 0.0
	var height := 0.0
	var ahead := 0.0
	var across := 0.0
	for frame in range(240):
		input.on_floor = false
		if cut_early and frame == 8:
			input.jump_held = false
			input.jump_released = true
		controller.simulate(DT, input)
		input.jump_released = false
		frames += 1
		height += controller.velocity.y * DT
		apex = maxf(apex, height)
		ahead -= controller.velocity.z * DT
		across += controller.velocity.x * DT
		# back down to where it started
		if frames > 1 and height <= 0.0 and controller.velocity.y <= 0.0:
			break
	controller.free()
	return {
		"airtime": float(frames) * DT,
		"frames": frames,
		"apex": apex,
		"ahead": ahead,
		"across": across,
	}
