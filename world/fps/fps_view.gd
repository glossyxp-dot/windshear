# WindShear — the first-person view: the camera on the eye, the mouse locked in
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
## The view the game is played in. The camera sits on the eye, the mouse is
## captured and locked to the middle of the screen, and a dot in the middle
## of the frame is the crosshair.
##
## The mouse is captured while the view is up, so it cannot leave the window.
## Escape gives it back and a click takes it again.
##
## The lens is 110 degrees. It is wide, because the game is about speed and
## the wide lens is what makes speed read.
extends Node3D

## The tuning numbers.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

## The field of view, in degrees. 110 is the game's lens.
@export var field_of_view := Tuning.CAMERA_BASE_FOV

## The camera on the eye.
@onready var _camera: Camera3D = $Player/Head/Camera3D
## The head pivot, which turns.
@onready var _head: Node3D = $Player/Head


func _ready() -> void:
	_camera.fov = field_of_view
	_capture_mouse()


func _exit_tree() -> void:
	_release_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_release_mouse()
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse()


## Takes the mouse and holds it in the middle of the screen.
func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Gives the mouse back to the player.
func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Whether the view is looking around.
func look_enabled() -> bool:
	return _head.look_enabled


## Turns the look off or on. A menu uses this so the room does not spin
## behind the panel.
func set_look_enabled(enabled: bool) -> void:
	_head.look_enabled = enabled
