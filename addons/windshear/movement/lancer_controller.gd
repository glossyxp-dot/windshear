# WindShear — Lancer's movement controller (the FPS and platformer core)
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
extends CharacterBody3D
class_name LancerController

## movement tuning constants.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")
## the per frame input record.
const LancerInputState := preload("res://addons/windshear/movement/lancer_input.gd")

signal wall_kiss_registered(count: int)
signal jump_performed()

## the suite pushes its own frames.
var live_input := true

# --- public state ---------------------------------------------------------

var facing := 1.0
var coyote_frames := 0
var jump_buffer_frames := 0
var slide_frames := 0
var wall_kiss_frames := 0
var wall_kiss_armed := false
var wall_kiss_count := 0
var frames_since_kiss := 0
var air_bonus := 0.0
var airborne_frames := 0
var speed_ratio := 0.0
var sliding := false

var wall_kiss_cap := Tuning.WALL_KISS_CAP
var wall_kiss_speed_ceiling := Tuning.WALL_KISS_SPEED_CEILING

## live overrides for the movement numbers.
var overrides := {}

var wall_kiss_fracture_active := false

## the node that carries the camera yaw.
@export var camera_yaw_node: NodePath

# --- private state --------------------------------------------------------

# no allocation
var _input := LancerInputState.new()
var _was_on_floor := true


func _ready() -> void:
	# the workbench moves the live overrides. the controller reads the same
	# dictionary, so a slider is felt on the next frame.
	var tweak := get_node_or_null("/root/WsTweak")
	if tweak != null:
		overrides = tweak.get("overrides")


func _physics_process(delta: float) -> void:
	_gather_input()
	simulate(delta, _input)
	move_and_slide()


## reads the live input devices into the reusable input record.
func _gather_input() -> void:
	_input.reset()
	if live_input:
		_input.move = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_back", "move_forward"))
		_input.jump_pressed = Input.is_action_just_pressed("jump")
		_input.jump_held = Input.is_action_pressed("jump")
		_input.jump_released = Input.is_action_just_released("jump")
		_input.slip_pressed = Input.is_action_just_pressed("slip")
		_input.slip_held = Input.is_action_pressed("slip")
		_input.camera_yaw = _camera_yaw()
	_input.on_floor = is_on_floor()
	_input.wall_contact = is_on_wall()
	if _input.wall_contact:
		_input.wall_normal = get_wall_normal()


## the yaw of the camera in radians.
func _camera_yaw() -> float:
	if camera_yaw_node.is_empty():
		return 0.0
	var node := get_node_or_null(camera_yaw_node)
	if node is Node3D:
		return (node as Node3D).global_rotation.y
	return 0.0


## advances the movement simulation by one frame.
func simulate(delta: float, inp: LancerInputState) -> void:
	var jumped := false
	_refresh_wall_kiss_limits()

	# --- timers ----------------------------------------------------------
	if inp.on_floor:
		coyote_frames = _frames("coyote_frames", Tuning.COYOTE_FRAMES)
	var can_jump := inp.on_floor or coyote_frames > 0
	if inp.jump_pressed:
		jump_buffer_frames = _frames("jump_buffer_frames", Tuning.JUMP_BUFFER_FRAMES)

	# --- landing ---------------------------------------------------------
	if inp.on_floor:
		if not _was_on_floor:
			air_bonus = 0.0
			airborne_frames = 0
	else:
		airborne_frames += 1

	# --- slide -----------------------------------------------------------
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if inp.slip_pressed and inp.on_floor and slide_frames <= 0 \
			and ground_speed >= _live_value("slide_min_speed", Tuning.SLIDE_MIN_SPEED):
		slide_frames = _slide_frames()
		wall_kiss_frames = _frames("wall_kiss_window_frames", Tuning.WALL_KISS_WINDOW_FRAMES)
		wall_kiss_armed = false

	# --- contact ---------------------------------------------------------
	if inp.wall_contact:
		# into the wall
		var into_wall := velocity.dot(inp.wall_normal)
		if into_wall < 0.0:
			velocity -= inp.wall_normal * into_wall
		if slide_frames > 0 and wall_kiss_frames > 0:
			wall_kiss_armed = true
	# the arming stays once the wall gave it

	# --- jump ------------------------------------------------------------
	if jump_buffer_frames > 0 and can_jump:
		velocity.y = _live_value("jump_velocity", Tuning.JUMP_VELOCITY)
		jump_buffer_frames = 0
		coyote_frames = 0
		slide_frames = 0
		sliding = false
		jumped = true
		jump_performed.emit()
		if wall_kiss_armed and wall_kiss_count < wall_kiss_cap:
			_apply_wall_kiss(inp)
	elif jump_buffer_frames > 0:
		jump_buffer_frames -= 1

	# --- ground ----------------------------------------------------------
	if jumped:
		# the jump frame
		pass
	elif inp.on_floor:
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)
		if slide_frames > 0:
			horizontal = horizontal.move_toward(Vector3.ZERO,
				_live_value("slide_friction", Tuning.SLIDE_FRICTION) * delta)
		else:
			var wish := _wish_direction(inp)
			if wish != Vector3.ZERO:
				horizontal = horizontal.move_toward(
					wish * _live_value("max_run_speed", Tuning.MAX_RUN_SPEED),
					_live_value("ground_accel", Tuning.GROUND_ACCEL) * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO,
					_live_value("ground_decel", Tuning.GROUND_DECEL) * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	else:
		_air_control(delta, inp)

	# --- vertical --------------------------------------------------------
	if inp.jump_released and velocity.y > 0.0:
		velocity.y *= _live_value("jump_cut", Tuning.JUMP_CUT)
	if not inp.on_floor:
		velocity.y -= _live_value("gravity", Tuning.GRAVITY) * delta

	# --- limit -----------------------------------------------------------
	var limit := _speed_limit()
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var horizontal_speed := horizontal.length()
	if horizontal_speed > limit:
		horizontal *= limit / horizontal_speed
		velocity.x = horizontal.x
		velocity.z = horizontal.z

	# --- facing ----------------------------------------------------------
	var wish := _wish_direction(inp)
	if absf(wish.x) > 0.0:
		facing = signf(wish.x)
	speed_ratio = Vector2(velocity.x, velocity.z).length() \
		/ _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)

	# --- counters --------------------------------------------------------
	if slide_frames > 0:
		slide_frames -= 1
	sliding = slide_frames > 0
	if not sliding:
		# the slide is over
		wall_kiss_armed = false
	if wall_kiss_frames > 0 and slide_frames > 0:
		wall_kiss_frames -= 1
	if not inp.on_floor and coyote_frames > 0:
		coyote_frames -= 1
	if wall_kiss_count > 0:
		frames_since_kiss += 1
		if frames_since_kiss > _frames("wall_kiss_chain_frames", Tuning.WALL_KISS_CHAIN_FRAMES):
			wall_kiss_count = 0
			frames_since_kiss = 0
	_was_on_floor = inp.on_floor


func _air_control(delta: float, inp: LancerInputState) -> void:
	var direction := _wish_direction(inp)
	if direction == Vector3.ZERO:
		return
	var top_speed := _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)
	var current := velocity.dot(direction)
	if top_speed - current <= 0.0:
		return
	var add := minf(
		_live_value("air_accel", Tuning.AIR_ACCEL) * delta,
		_live_value("air_accel_max_contrib", Tuning.AIR_ACCEL_MAX_CONTRIB) - air_bonus)
	if add <= 0.0:
		return
	velocity += direction * add
	air_bonus += add


## turns the input into a world space direction on the ground plane.
func _wish_direction(inp: LancerInputState) -> Vector3:
	var move := inp.move
	if move.length_squared() <= 0.0:
		return Vector3.ZERO
	# a diagonal is longer
	if move.length() > 1.0:
		move = move.normalized()
	var forward := Vector3(-sin(inp.camera_yaw), 0.0, -cos(inp.camera_yaw))
	var right := Vector3(cos(inp.camera_yaw), 0.0, -sin(inp.camera_yaw))
	return forward * move.y + right * move.x


func _apply_wall_kiss(inp: LancerInputState) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var direction := horizontal.normalized()
	if direction == Vector3.ZERO:
		var fallback := _wish_direction(inp)
		if fallback != Vector3.ZERO:
			direction = fallback.normalized()
	if direction == Vector3.ZERO:
		direction = Vector3(facing, 0.0, 0.0)
	var boost := minf(
		_live_value("wall_kiss_boost", Tuning.WALL_KISS_BOOST),
		_speed_limit() - horizontal.length())
	wall_kiss_armed = false
	if boost <= 0.0:
		return
	velocity += direction * boost
	wall_kiss_count += 1
	frames_since_kiss = 0
	wall_kiss_registered.emit(wall_kiss_count)


func enable_wall_kiss_chain_fracture() -> void:
	wall_kiss_fracture_active = true
	_refresh_wall_kiss_limits()


func disable_wall_kiss_chain_fracture() -> void:
	wall_kiss_fracture_active = false
	_refresh_wall_kiss_limits()


func _refresh_wall_kiss_limits() -> void:
	if wall_kiss_fracture_active \
			or _live_value("wall_kiss_fracture", 0.0) > 0.5:
		wall_kiss_cap = _frames("wall_kiss_fracture_cap", Tuning.WALL_KISS_FRACTURE_CAP)
		wall_kiss_speed_ceiling = _live_value("wall_kiss_fracture_ceiling",
			Tuning.WALL_KISS_FRACTURE_SPEED_CEILING)
		return
	wall_kiss_cap = _frames("wall_kiss_cap", Tuning.WALL_KISS_CAP)
	wall_kiss_speed_ceiling = _live_value(
		"wall_kiss_speed_ceiling", Tuning.WALL_KISS_SPEED_CEILING)


func _speed_limit() -> float:
	var run_speed := _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)
	var boost := _live_value("wall_kiss_boost", Tuning.WALL_KISS_BOOST)
	var chain := float(wall_kiss_cap) * boost
	return maxf(wall_kiss_speed_ceiling, run_speed + chain)


## the live value of one movement number.
func _live_value(key: String, fallback: float) -> float:
	if overrides.has(key):
		return float(overrides[key])
	return fallback


## the live value of one movement number in whole frames.
func _frames(key: String, fallback: int) -> int:
	return int(round(_live_value(key, float(fallback))))


func _slide_frames() -> int:
	var seconds := _live_value("slide_duration", Tuning.SLIDE_DURATION)
	var tick := _live_value("physics_tick", float(Tuning.PHYSICS_TICK))
	return int(round(seconds * tick))


## puts Lancer back at [param spawn_position] with no momentum.
func respawn(spawn_position: Vector3) -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	facing = 1.0
	coyote_frames = 0
	jump_buffer_frames = 0
	slide_frames = 0
	wall_kiss_frames = 0
	wall_kiss_armed = false
	wall_kiss_count = 0
	frames_since_kiss = 0
	air_bonus = 0.0
	airborne_frames = 0
	speed_ratio = 0.0
	sliding = false
	_was_on_floor = true
