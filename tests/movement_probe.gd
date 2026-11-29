# WindShear — movement probe harness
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
extends RefCounted
class_name MovementProbe

const Controller := preload("res://addons/windshear/movement/lancer_controller.gd")
const InputState := preload("res://addons/windshear/movement/lancer_input.gd")
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

const DT := 1.0 / 60.0
const FLOOR_Y := 0.9

var peak_speed := 0.0
var final_speed := 0.0
var jumps := 0
var slides := 0
var kisses := 0
var max_air_bonus := 0.0
var max_z_velocity := 0.0
var position := Vector3.ZERO
var grounded := true

var _controller := Controller.new()
var _input := InputState.new()

func _init(start: Vector3 = Vector3.ZERO) -> void:
	position = start

func run(frames: int, script: Callable) -> void:
	for frame in range(frames):
		script.call(frame, _input, _controller, self)
		_input.on_floor = grounded
		var vertical_before := _controller.velocity.y
		_controller.simulate(DT, _input)
		if vertical_before <= 0.0 and _controller.velocity.y > 0.0:
			jumps += 1
		if _controller.sliding and slides == 0:
			slides += 1
		kisses = maxi(kisses, _controller.wall_kiss_count)
		max_air_bonus = maxf(max_air_bonus, _controller.air_bonus)
		max_z_velocity = maxf(max_z_velocity, absf(_controller.velocity.z))
		peak_speed = maxf(peak_speed,
			Vector2(_controller.velocity.x, _controller.velocity.z).length())
		_update_ground()
	final_speed = Vector2(_controller.velocity.x, _controller.velocity.z).length()

func controller() -> Object:
	return _controller

func release() -> void:
	if is_instance_valid(_controller):
		_controller.free()

func _update_ground() -> void:
	if grounded and _controller.velocity.y > 0.0:
		grounded = false
	if grounded:
		_controller.velocity.y = 0.0
		position.x += _controller.velocity.x * DT
		position.z += _controller.velocity.z * DT
	else:
		position += _controller.velocity * DT
		if position.y <= FLOOR_Y and _controller.velocity.y <= 0.0:
			grounded = true
			position.y = FLOOR_Y
			_controller.velocity.y = 0.0
