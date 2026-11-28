# WindShear — the head pivot: the mouse and the right stick turn it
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
## The head is the pivot the camera turns on. It hangs under the body at the
## eye, and the camera is a child of it at zero offset: if the camera were
## offset from the node that turns, looking up would swing it round the body
## and the view would become an orbit.
##
## The mouse turns the head while it is captured. The right stick turns it
## when it is pushed. Nothing else does — the keyboard leaves the camera
## alone, so the player can never lose their heading.
extends Node3D

## The tuning numbers.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

## How far the head may look up or down, in degrees.
@export var pitch_limit_degrees := Tuning.CAMERA_PITCH_LIMIT_DEG

## Whether the head turns. The view turns this off while a menu is up, so
## the room does not spin behind the panel.
@export var look_enabled := true

## A mouse sensitivity in radians per pixel. Zero means "ask the game",
## which is where the player's own setting lives.
@export var mouse_sensitivity_override := 0.0

## A controller sensitivity in radians per second. Zero means "ask the game".
@export var controller_sensitivity_override := 0.0

## The heading, in radians. The body reads it so the walk is camera-relative.
var yaw := 0.0
## The pitch, in radians. Positive is looking up.
var pitch := 0.0

## The game autoload, which holds the player's settings. Null when the view
## runs without it.
var _game = null


func _ready() -> void:
	_game = get_node_or_null("/root/WsGame")
	_refresh_angles()


func _process(delta: float) -> void:
	if not look_enabled:
		return
	var horizontal := Input.get_axis("look_left", "look_right")
	var vertical := Input.get_axis("look_up", "look_down")
	if is_zero_approx(horizontal) and is_zero_approx(vertical):
		return
	turn(Vector2(horizontal, -vertical) * controller_sensitivity() * delta)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	# A mouse that is not captured has no business turning the view.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	look_by_mouse(motion.relative)


## Turns the head by a mouse movement, in pixels.
##
## Moving the mouse right turns the head right and moving it up looks up.
func look_by_mouse(relative: Vector2) -> void:
	if not look_enabled:
		return
	turn(Vector2(relative.x, -relative.y) * mouse_sensitivity())


## Turns the head by an amount in radians.
##
## X is the yaw, and a positive yaw turns right. Y is the pitch, and a
## positive pitch looks up. The pitch is clamped, so the view never flips
## over the top.
func turn(delta_radians: Vector2) -> void:
	rotation.y -= delta_radians.x
	# The heading is wrapped so it cannot drift over a long session.
	rotation.y = wrapf(rotation.y, -PI, PI)
	rotation.x += delta_radians.y * _vertical_sign()
	_clamp_pitch()
	_refresh_angles()


## The heading the camera is looking along, in radians.
func look_yaw() -> float:
	return yaw


## The horizontal direction the camera is looking along, as a basis.
##
## The walk uses this: forward is wherever the camera is looking.
func look_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


## The mouse sensitivity in radians per pixel.
func mouse_sensitivity() -> float:
	if mouse_sensitivity_override > 0.0:
		return mouse_sensitivity_override
	if _game != null:
		return float(_game.get("mouse_sensitivity"))
	return Tuning.CAMERA_MOUSE_SENSITIVITY


## The controller sensitivity in radians per second.
func controller_sensitivity() -> float:
	if controller_sensitivity_override > 0.0:
		return controller_sensitivity_override
	if _game != null:
		return float(_game.get("controller_sensitivity"))
	return Tuning.CAMERA_CONTROLLER_SENSITIVITY


## Whether the vertical axis is inverted.
func _inverted() -> bool:
	if _game != null:
		return bool(_game.get("invert_y"))
	return false


## The sign the vertical axis gets: a stick pushed down looks down.
func _vertical_sign() -> float:
	return -1.0 if _inverted() else 1.0


## Stops the head from going over the top.
func _clamp_pitch() -> void:
	var limit := deg_to_rad(pitch_limit_degrees)
	rotation.x = clampf(rotation.x, -limit, limit)


## Keeps the cached angles in step with the node.
func _refresh_angles() -> void:
	pitch = rotation.x
	if is_inside_tree():
		yaw = global_rotation.y
	else:
		yaw = rotation.y
