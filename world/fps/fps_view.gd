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

## fired when the player is put back on the start checkpoint.
signal respawned

## the body height the scene ships with when there is no tuning table.
const BASE_BODY_HEIGHT := 1.8

## the lens in degrees, counted across the picture the way the old games
## counted it. the camera keeps the width, so the walls stand up straight.
## the lens stays where it is put: the view does not open with the speed.
@export var field_of_view := Tuning.CAMERA_BASE_FOV
## the section to load.
@export var section_id := "P1.02"

@onready var _camera: Camera3D = $Player/Head/Camera3D
@onready var _head: Node3D = $Player/Head
@onready var _player: CharacterBody3D = $Player

var _view_tweak: Node = null


func _ready() -> void:
	# the body posture follows the controller after it has moved this frame.
	process_physics_priority = 1
	_view_tweak = get_node_or_null("/root/WsTweak")
	_camera.fov = field_of_view
	_capture_mouse()
	_start_the_section()
	_update_posture(true)


func _physics_process(_delta: float) -> void:
	_update_posture()


func _start_the_section() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	manager.call("load_section", section_id)
	respawn_at_start()


## puts the player back on the start checkpoint of the running section.
func respawn_at_start() -> void:
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	if not bool(manager.call("has_spawn")):
		return
	var place: Vector3 = manager.call("spawn_position")
	_place_on_ground(place)


## puts the player's feet on [param place] with no momentum and standing up.
func _place_on_ground(place: Vector3) -> void:
	var player := _player as Controller
	if player != null:
		player.respawn(place + Vector3(0.0, _feet_to_origin(), 0.0))
	else:
		_player.global_position = place + Vector3(0.0, _feet_to_origin(), 0.0)
	_update_posture(true)
	respawned.emit()


## a live tuning number from WsTweak, or the documented fallback.
func _tuning_value(key: String, fallback: float) -> float:
	if _view_tweak != null and _view_tweak.has_method("value"):
		return float(_view_tweak.call("value", key))
	return fallback


## lowers and raises the capsule and the eye while crouching or sliding.
func _update_posture(force: bool = false) -> void:
	if _player == null:
		return
	var low := false
	var controller := _player as Controller
	if controller != null:
		low = controller.low_posture or controller.crouching or controller.sliding
	var height := _tuning_value("player_height", BASE_BODY_HEIGHT)
	var eye := _tuning_value("camera_eye_height", Tuning.CAMERA_EYE_HEIGHT)
	if low:
		height = minf(height, _tuning_value("crouch_height", Tuning.CROUCH_HEIGHT))
		eye = _tuning_value("crouch_eye_height", Tuning.CROUCH_EYE_HEIGHT)
	var collision := _player.get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var capsule := collision.shape as CapsuleShape3D
		if capsule != null:
			height = maxf(height, capsule.radius * 2.0)
			if force or not is_equal_approx(capsule.height, height):
				var old_height := capsule.height
				capsule.height = height
				if not is_equal_approx(old_height, height):
					_player.global_position.y += (height - old_height) * 0.5
	if eye > height - 0.02:
		eye = maxf(height - 0.02, 0.05)
	if _head != null:
		var target_y := eye - height * 0.5
		if force or not is_equal_approx(_head.position.y, target_y):
			_head.position.y = target_y


## half the capsule.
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
	if event.is_action_pressed("reset_to_checkpoint"):
		respawn_at_start()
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
