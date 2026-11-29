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
extends Node3D

const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")
const Controller := preload("res://addons/windshear/movement/lancer_controller.gd")

## The lens in degrees.
@export var field_of_view := Tuning.CAMERA_BASE_FOV
## The lens at top speed.
@export var fast_field_of_view := Tuning.CAMERA_FAST_FOV
## The section to load.
@export var section_id := "P1.02"

@onready var _camera: Camera3D = $Player/Head/Camera3D
@onready var _head: Node3D = $Player/Head
@onready var _player: CharacterBody3D = $Player


func _ready() -> void:
	_camera.fov = field_of_view
	_capture_mouse()
	_start_the_section()


func _process(_delta: float) -> void:
	_open_the_lens()


## Opens the lens with the speed.
func _open_the_lens() -> void:
	var player := _player as Controller
	if player == null:
		return
	var ratio := clampf(player.speed_ratio, 0.0, 1.0)
	_camera.fov = lerpf(field_of_view, fast_field_of_view, ratio)


func _start_the_section() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	manager.call("load_section", section_id)
	var start_id := str(manager.get("start_checkpoint_id"))
	if start_id.is_empty():
		return
	var place: Vector3 = manager.call("checkpoint_position", start_id)
	var player := _player as Controller
	if player != null:
		player.respawn(place + Vector3(0.0, _feet_to_origin(), 0.0))
		return
	_player.global_position = place + Vector3(0.0, _feet_to_origin(), 0.0)


## Half the capsule.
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


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func look_enabled() -> bool:
	return _head.look_enabled


func set_look_enabled(enabled: bool) -> void:
	_head.look_enabled = enabled
