# WindShear — one frame of controller input (the movement input record)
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
class_name LancerInput

## strafe on x and forward on y.
var move := Vector2.ZERO
## the camera yaw in radians.
var camera_yaw := 0.0
var jump_pressed := false
var jump_held := false
var jump_released := false
var slip_pressed := false
var slip_held := false
var sprint_held := false
var crouch_held := false
var on_floor := false
var wall_contact := false
var wall_normal := Vector3.ZERO


## clears every field.
func reset() -> void:
	move = Vector2.ZERO
	camera_yaw = 0.0
	jump_pressed = false
	jump_held = false
	jump_released = false
	slip_pressed = false
	slip_held = false
	sprint_held = false
	crouch_held = false
	on_floor = false
	wall_contact = false
	wall_normal = Vector3.ZERO
