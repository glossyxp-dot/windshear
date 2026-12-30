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
## the head is the pivot the camera turns on. it hangs under the body at the eye.
## the camera is a child of it at zero offset. if the camera were offset from the
## node that turns, looking up would swing it. it would swing round the body. the
## view would become an orbit.
##
## the mouse turns the head while it is captured. the right stick turns it when it
## is pushed. nothing else does. the keyboard leaves the camera alone. the player
## can never lose their heading.
extends Node3D

## the tuning numbers.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

## how far the head may look up or down, in degrees.
@export var pitch_limit_degrees := Tuning.CAMERA_PITCH_LIMIT_DEG

## whether the head turns. the view turns this off while a menu is up. the room
## does not spin behind the panel.
@export var look_enabled := true

## a mouse sensitivity in radians per pixel. zero means "ask the game",
## which is where the player's own setting lives.
@export var mouse_sensitivity_override := 0.0

## a controller sensitivity in radians per second. zero means "ask the game".
@export var controller_sensitivity_override := 0.0

## the heading, in radians. the body reads it so the walk is camera-relative.
var yaw := 0.0
## the pitch, in radians. positive is looking up.
var pitch := 0.0

## the game autoload, which holds the player's settings. null when the view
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
	# a mouse that is not captured has no business turning the view.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	look_by_mouse(motion.relative)


## turns the head by a mouse movement, in pixels.
##
## moving the mouse right turns the head right and moving it up looks up.
func look_by_mouse(relative: Vector2) -> void:
	if not look_enabled:
		return
	turn(Vector2(relative.x, -relative.y) * mouse_sensitivity())


## turns the head by an amount in radians.
##
## X is the yaw, and a positive yaw turns right. Y is the pitch, and a
## positive pitch looks up. the pitch is clamped, so the view never flips
## over the top.
func turn(delta_radians: Vector2) -> void:
	rotation.y -= delta_radians.x
	# the heading is wrapped so it cannot drift over a long session.
	rotation.y = wrapf(rotation.y, -PI, PI)
	rotation.x += delta_radians.y * _vertical_sign()
	_clamp_pitch()
	_refresh_angles()


## the heading the camera is looking along, in radians.
func look_yaw() -> float:
	return yaw


## the horizontal direction the camera is looking along, as a basis.
##
## the walk uses this: forward is wherever the camera is looking.
func look_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


## the mouse sensitivity in radians per pixel.
func mouse_sensitivity() -> float:
	if mouse_sensitivity_override > 0.0:
		return mouse_sensitivity_override
	var tweak := get_node_or_null("/root/WsTweak")
	if tweak != null and bool(tweak.call("is_overridden", "camera_mouse_sensitivity")):
		return float(tweak.call("value", "camera_mouse_sensitivity"))
	if _game != null:
		return float(_game.get("mouse_sensitivity"))
	return Tuning.CAMERA_MOUSE_SENSITIVITY


## the controller sensitivity in radians per second.
func controller_sensitivity() -> float:
	if controller_sensitivity_override > 0.0:
		return controller_sensitivity_override
	var tweak := get_node_or_null("/root/WsTweak")
	if tweak != null and bool(tweak.call("is_overridden", "camera_controller_sensitivity")):
		return float(tweak.call("value", "camera_controller_sensitivity"))
	if _game != null:
		return float(_game.get("controller_sensitivity"))
	return Tuning.CAMERA_CONTROLLER_SENSITIVITY


## whether the vertical axis is inverted.
func _inverted() -> bool:
	if _game != null:
		return bool(_game.get("invert_y"))
	return false


## the sign the vertical axis gets: a stick pushed down looks down.
func _vertical_sign() -> float:
	return -1.0 if _inverted() else 1.0


## the live pitch limit, in radians.
func _pitch_limit() -> float:
	var tweak := get_node_or_null("/root/WsTweak")
	if tweak != null and bool(tweak.call("is_overridden", "camera_pitch_limit_deg")):
		return deg_to_rad(float(tweak.call("value", "camera_pitch_limit_deg")))
	return deg_to_rad(pitch_limit_degrees)


## stops the head from going over the top.
func _clamp_pitch() -> void:
	var limit := _pitch_limit()
	rotation.x = clampf(rotation.x, -limit, limit)


## keeps the cached angles in step with the node.
func _refresh_angles() -> void:
	pitch = rotation.x
	if is_inside_tree():
		yaw = global_rotation.y
	else:
		yaw = rotation.y
