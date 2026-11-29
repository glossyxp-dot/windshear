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

## The section the view starts in.
##
## The section is loaded from the campaign index, and the player is put at
## its start checkpoint. The room the mapper drew in TrenchBroom is the
## room the player stands in.
@export var section_id := "P1.02"

## The camera on the eye.
@onready var _camera: Camera3D = $Player/Head/Camera3D
## The head pivot, which turns.
@onready var _head: Node3D = $Player/Head
## The body.
@onready var _player: CharacterBody3D = $Player


func _ready() -> void:
	_camera.fov = field_of_view
	_capture_mouse()
	_start_the_section()


## Loads the section and puts the player where the section says to start.
func _start_the_section() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	manager.call("load_section", section_id)
	var start_id := str(manager.get("start_checkpoint_id"))
	if start_id.is_empty():
		return
	var place: Vector3 = manager.call("checkpoint_position", start_id)
	_player.global_position = place + Vector3(0.0, _feet_to_origin(), 0.0)


## How far the origin of the body is above the feet: half the capsule.
func _feet_to_origin() -> float:
	var collision := _player.get_node_or_null("Collision") as CollisionShape3D
	var capsule := collision.shape as CapsuleShape3D
	if capsule == null:
		return 0.0
	return capsule.height * 0.5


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
