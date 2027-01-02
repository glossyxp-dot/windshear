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
## how long the eye takes to sink or rise between standing and crouched.
const POSTURE_TRANSITION_TIME := 0.18
## how long the eye takes to catch up after a stair step.
const STEP_SMOOTH_TIME := 0.11
## clearance shaved off the standing probe so a ceiling at the exact height fits.
const HEADROOM_MARGIN := 0.02
## gap kept between the probe's feet and the floor so the floor is not a hit.
const HEADROOM_FLOOR_GAP := 0.05
## falling below this height is death.
const FALL_DEATH_Y := -20.0
## how long the black death screen takes to fade in.
const DEATH_FADE_TIME := 0.22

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

## the eye height above the feet, smoothed between standing and crouched.
var _eye_height := Tuning.CAMERA_EYE_HEIGHT
var _eye_from := Tuning.CAMERA_EYE_HEIGHT
var _eye_to := Tuning.CAMERA_EYE_HEIGHT
var _eye_time := 1.0
## the stair step camera offset, eased back to zero after a step.
var _step_offset := Vector3.ZERO
var _step_total := Vector3.ZERO
var _step_time := 1.0
## true while the player has fallen out of the map and is waiting to respawn.
var dead := false
var _death_rect: ColorRect = null
var _death_alpha := 0.0
## the rigid physics prop currently carried in front of the camera.
var _held_body: RigidBody3D = null
var _held_layers := 1
var _held_mask := 1
## the reusable headroom probe: a standing capsule over the player's feet.
var _ceiling_shape: CapsuleShape3D = null
var _ceiling_query: PhysicsShapeQueryParameters3D = null
var _ceiling_exclude: Array[RID] = []


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# sensors, pickups and hazards can look for the player by this group name.
	if _player != null:
		_player.add_to_group("player")
	# the body posture follows the controller after it has moved this frame.
	process_physics_priority = 1
	_view_tweak = get_node_or_null("/root/WsTweak")
	_camera.fov = field_of_view
	_build_death_screen()
	_prepare_ceiling_probe()
	if _player is Controller:
		var controller := _player as Controller
		if not controller.stair_stepped.is_connected(_on_stair_stepped):
			controller.stair_stepped.connect(_on_stair_stepped)
	_capture_mouse()
	_start_the_section()
	_update_posture(true)


func _physics_process(delta: float) -> void:
	if not dead and _player != null and _player.global_position.y < FALL_DEATH_Y:
		_die()
	_update_posture(false, delta)
	_update_held_body()


## picks up a physics prop under the crosshair, or drops the carried one.
func try_pick_or_drop() -> void:
	if _held_body != null:
		if is_instance_valid(_held_body):
			_drop_held()
		else:
			_held_body = null
		return
	if _camera == null or _player == null:
		return
	var from := _camera.global_position
	var forward := -_camera.global_transform.basis.z
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * 4.0)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.exclude = [(_player as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var node := hit.get("collider") as Node
	while node != null and not (node is RigidBody3D):
		node = node.get_parent()
	if node is RigidBody3D:
		_hold_body(node as RigidBody3D)


func _hold_body(body: RigidBody3D) -> void:
	_held_body = body
	_held_layers = body.collision_layer
	_held_mask = body.collision_mask
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.collision_layer = 0
	body.collision_mask = 0
	_update_held_body()


func _update_held_body() -> void:
	if _held_body == null or not is_instance_valid(_held_body) or _camera == null:
		return
	var forward := -_camera.global_transform.basis.z
	_held_body.global_position = _camera.global_position + forward * 1.4


func _drop_held() -> void:
	if _held_body == null or not is_instance_valid(_held_body):
		_held_body = null
		return
	var body := _held_body
	body.collision_layer = _held_layers
	body.collision_mask = _held_mask
	body.freeze = false
	if _camera != null:
		var forward := -_camera.global_transform.basis.z
		body.linear_velocity = forward * 2.0
		if _player is CharacterBody3D:
			body.linear_velocity += (_player as CharacterBody3D).velocity * 0.5
	_held_body = null


## builds the black screen shown when the player falls out of the map.
func _build_death_screen() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DeathLayer"
	layer.layer = 100
	add_child(layer)
	_death_rect = ColorRect.new()
	_death_rect.name = "DeathScreen"
	_death_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_death_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death_rect.visible = false
	layer.add_child(_death_rect)


## falls out of the world: freeze the body and fade to black.
func _die() -> void:
	if dead:
		return
	dead = true
	_death_alpha = 0.0
	if _player != null:
		_player.set_physics_process(false)
	if _death_rect != null:
		_death_rect.visible = true
		_death_rect.color = Color(0.0, 0.0, 0.0, 0.0)


## brings the player back after a death or a reset.
func _revive() -> void:
	dead = false
	_death_alpha = 0.0
	_drop_held()
	if _death_rect != null:
		_death_rect.visible = false
		_death_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	if _player != null and not _player.is_physics_processing():
		_player.set_physics_process(true)


func _process(delta: float) -> void:
	if not dead or _death_rect == null:
		return
	_death_alpha = minf(1.0, _death_alpha + delta / DEATH_FADE_TIME)
	_death_rect.color = Color(0.0, 0.0, 0.0, _death_alpha)


## the body stepped up or down a stair; let the eye glide instead of snapping.
func _on_stair_stepped(step: Vector3) -> void:
	var local := step
	if _player != null:
		local = _player.global_transform.basis.orthonormalized().inverse() * step
	_step_total += local
	_step_offset -= local
	_step_time = 0.0


## builds the shape query used to see whether the player can stand up here.
func _prepare_ceiling_probe() -> void:
	if _player == null:
		return
	_ceiling_shape = CapsuleShape3D.new()
	_ceiling_query = PhysicsShapeQueryParameters3D.new()
	_ceiling_query.shape = _ceiling_shape
	_ceiling_query.collision_mask = _player.collision_mask
	_ceiling_query.collide_with_areas = false
	_ceiling_query.collide_with_bodies = true
	_ceiling_exclude.append(_player.get_rid())
	_ceiling_query.exclude = _ceiling_exclude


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
	_revive()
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
##
## the capsule changes at once so collisions stay honest, while the eye glides
## between its standing and crouched heights. the head sits in the body's local
## space, so its offset is measured from the feet and the capsule shift is taken
## out of it: the view moves smoothly and the feet never leave the floor.
func _update_posture(force: bool = false, delta: float = 0.0) -> void:
	if _player == null:
		return
	var low := false
	var controller := _player as Controller
	if controller != null:
		low = controller.low_posture or controller.crouching or controller.sliding
	var standing_height := _tuning_value("player_height", BASE_BODY_HEIGHT)
	var standing_eye := _tuning_value("camera_eye_height", Tuning.CAMERA_EYE_HEIGHT)
	if controller != null and low and not force:
		controller.low_ceiling = _ceiling_blocks_standing(standing_height)
	var height := standing_height
	var eye := standing_eye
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
	if force:
		_eye_height = eye
		_eye_from = eye
		_eye_to = eye
		_eye_time = 1.0
	elif not is_equal_approx(eye, _eye_to):
		_eye_from = _eye_height
		_eye_to = eye
		_eye_time = 0.0
	if _eye_time < 1.0:
		_eye_time = minf(1.0, _eye_time + delta / POSTURE_TRANSITION_TIME)
		var eased := _eye_time * _eye_time * (3.0 - 2.0 * _eye_time)
		_eye_height = lerpf(_eye_from, _eye_to, eased)
		if _eye_time >= 1.0:
			_eye_height = _eye_to
	if force:
		_step_offset = Vector3.ZERO
		_step_total = Vector3.ZERO
		_step_time = 1.0
	elif _step_time < 1.0:
		_step_time = minf(1.0, _step_time + delta / STEP_SMOOTH_TIME)
		var step_eased := _step_time * _step_time * (3.0 - 2.0 * _step_time)
		_step_offset = (-_step_total).lerp(Vector3.ZERO, step_eased)
		if _step_time >= 1.0:
			_step_offset = Vector3.ZERO
	if _head != null:
		var target := Vector3(_step_offset.x,
			_eye_height - height * 0.5 + _step_offset.y, _step_offset.z)
		if force or not _head.position.is_equal_approx(target):
			_head.position = target


## true when a standing capsule over the player's feet would hit geometry.
func _ceiling_blocks_standing(standing_height: float) -> bool:
	if _ceiling_query == null or _ceiling_shape == null or not is_inside_tree():
		return false
	var collision := _player.get_node_or_null("Collision") as CollisionShape3D
	if collision == null:
		return false
	var capsule := collision.shape as CapsuleShape3D
	if capsule == null:
		return false
	var probe_height := maxf(
		standing_height - HEADROOM_MARGIN - HEADROOM_FLOOR_GAP, capsule.radius * 2.0)
	if probe_height <= capsule.height:
		return false
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return false
	_ceiling_shape.radius = capsule.radius
	_ceiling_shape.height = probe_height
	var feet_y := collision.global_position.y - capsule.height * 0.5
	_ceiling_query.transform = Transform3D(Basis.IDENTITY, Vector3(
		collision.global_position.x,
		feet_y + HEADROOM_FLOOR_GAP + probe_height * 0.5,
		collision.global_position.z))
	var hits := space_state.intersect_shape(_ceiling_query, 1)
	return not hits.is_empty()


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
	if dead:
		if event.is_action_pressed("jump") \
				or event.is_action_pressed("reset_to_checkpoint"):
			respawn_at_start()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		_release_mouse()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("reset_to_checkpoint"):
		respawn_at_start()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		try_pick_or_drop()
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
