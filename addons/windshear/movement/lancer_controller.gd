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
signal stair_stepped(height: float)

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
var sprinting := false
var crouching := false
var low_posture := false
## true while a ceiling is too low to stand up under.
var low_ceiling := false
## the speed carried out of a sprint or slide before uncrouching.
var carry_speed := 0.0
## true while the running slide is the frictionless momentum slide.
var momentum_slide := false

var wall_kiss_cap := Tuning.WALL_KISS_CAP
var wall_kiss_speed_ceiling := Tuning.WALL_KISS_SPEED_CEILING

## live overrides for the movement numbers.
var overrides := {}

var wall_kiss_fracture_active := false
## true while the player is hanging on a ladder.
var on_ladder := false
## the ladder volume the player is on, when [member on_ladder] is true.
var ladder_node: Node3D = null

## the node that carries the camera yaw.
@export var camera_yaw_node: NodePath

## how high a ledge the player can step up, in metres. stairs and small kerbs
## are climbed without jumping.
@export var stair_step_enabled := true
## the height of one step, in metres.
@export var stair_step_height := 0.45

# --- private state --------------------------------------------------------

# no allocation
var _input := LancerInputState.new()
var _was_on_floor := true
var _step_collision := KinematicCollision3D.new()
var _ladder_cooldown := 0.0


func _ready() -> void:
	# the workbench moves the live overrides. the controller reads the same
	# dictionary, so a slider is felt on the next frame.
	var tweak := get_node_or_null("/root/WsTweak")
	if tweak != null:
		overrides = tweak.get("overrides")


func _physics_process(delta: float) -> void:
	_gather_input()
	simulate(delta, _input)
	_update_ladder(delta)
	var wanted_horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var was_grounded := is_on_floor()
	var before_move := global_position
	move_and_slide()
	if stair_step_enabled and not on_ladder:
		var travelled := Vector2(global_position.x - before_move.x,
			global_position.z - before_move.z).length()
		var wanted_travel := wanted_horizontal.length() * delta
		if wanted_travel > 0.001 and travelled < wanted_travel * 0.5:
			if _try_stair_step(delta, wanted_horizontal):
				velocity.x = wanted_horizontal.x
				velocity.z = wanted_horizontal.z
		elif was_grounded and not is_on_floor() and velocity.y <= 1.0:
			_try_stair_down_step()


## climbs a small step when the horizontal move was blocked by a low ledge.
##
## the body is lifted by one step height, pushed forward along the wanted
## motion and dropped onto the first walkable surface. a wall higher than a
## step still blocks, because the forward test hits it again while lifted.
func _try_stair_step(delta: float, wanted_horizontal: Vector3) -> bool:
	if not is_on_floor():
		return false
	var speed := wanted_horizontal.length()
	if speed <= 0.1:
		return false
	var step_height := maxf(stair_step_height, 0.05)
	var up := Vector3.UP * step_height
	var start := global_transform
	if test_move(start, up):
		return false
	var raised := start.translated(up)
	var forward := wanted_horizontal.normalized() * maxf(
		speed * delta, _body_radius() + 0.12)
	if test_move(raised, forward):
		return false
	var ahead := raised.translated(forward)
	var down := Vector3.DOWN * (step_height + 0.12)
	if not test_move(ahead, down, _step_collision):
		return false
	var floor_normal := _step_collision.get_normal()
	if floor_normal.dot(Vector3.UP) < cos(floor_max_angle):
		return false
	var landed := ahead.origin + _step_collision.get_travel()
	var step_height_delta := landed.y - global_position.y
	global_position = landed
	velocity.y = 0.0
	if step_height_delta > 0.001:
		stair_stepped.emit(step_height_delta)
	return true


## snaps down a small step when the player walks off the edge of one, so
## descending stairs uses the same smooth settle as climbing them.
func _try_stair_down_step() -> bool:
	var step_height := maxf(stair_step_height, 0.05) + 0.15
	var down := Vector3.DOWN * step_height
	if not test_move(global_transform, down, _step_collision):
		return false
	if _step_collision.get_normal().dot(Vector3.UP) < cos(floor_max_angle):
		return false
	var travel := _step_collision.get_travel()
	if travel.y >= -0.001:
		return false
	var landed := global_position + travel
	var drop := landed.y - global_position.y
	global_position = landed
	velocity.y = 0.0
	stair_stepped.emit(drop)
	return true


## looks for a ladder the player is standing in and climbs it.
##
## a ladder is a plain box volume with its origin at the bottom centre. the
## player moves vertically with forward/back while inside it; jumping away
## leaves the ladder alone and gravity takes over again.
func _update_ladder(delta: float) -> void:
	if _ladder_cooldown > 0.0:
		_ladder_cooldown = maxf(0.0, _ladder_cooldown - delta)
	var ladder := _ladder_at_player()
	if ladder == null:
		on_ladder = false
		ladder_node = null
		return
	on_ladder = true
	ladder_node = ladder
	var climb_speed := float(ladder.get("climb_speed"))
	if _input.jump_pressed:
		velocity.y = _live_value("jump_velocity", Tuning.JUMP_VELOCITY)
		var push := _wish_direction(_input)
		if push.length_squared() <= 0.0:
			push = Vector3(global_position.x - ladder.global_position.x, 0.0,
				global_position.z - ladder.global_position.z)
		if push.length_squared() <= 0.0:
			push = Vector3(0.0, 0.0, 1.0)
		push = push.normalized()
		velocity.x = push.x * maxf(_live_value("max_run_speed",
			Tuning.MAX_RUN_SPEED), 6.0)
		velocity.z = push.z * maxf(_live_value("max_run_speed",
			Tuning.MAX_RUN_SPEED), 6.0)
		_ladder_cooldown = 0.4
		on_ladder = false
		ladder_node = null
		jump_performed.emit()
		return
	var vertical := _input.move.y
	if vertical > 0.1:
		velocity.y = climb_speed
	elif vertical < -0.1 or _input.crouch_held:
		velocity.y = -climb_speed
	else:
		velocity.y = 0.0
	var feet := global_position.y - _body_half_height()
	var ladder_top := ladder.global_position.y + (ladder.get("size") as Vector3).y
	# near the top the player can walk forward off the ladder onto the landing.
	if feet > ladder_top - 0.45:
		var wish := _wish_direction(_input)
		if wish != Vector3.ZERO:
			velocity.x = maxf(velocity.x, wish.x * climb_speed)
			velocity.z = maxf(velocity.z, wish.z * climb_speed)
	else:
		velocity.x *= 0.85
		velocity.z *= 0.85


## the ladder volume the player is currently inside, if any.
func _ladder_at_player() -> Node3D:
	if not is_inside_tree() or _ladder_cooldown > 0.0:
		return null
	var feet := global_position.y - _body_half_height()
	var head := feet + _body_full_height()
	for raw_ladder in get_tree().get_nodes_in_group("ws_ladder"):
		var ladder := raw_ladder as Node3D
		if ladder == null or not is_instance_valid(ladder):
			continue
		var size: Vector3 = ladder.get("size") as Vector3
		# work in the ladder's own space so both faces and rotated ladders work.
		var local := ladder.to_local(global_position)
		var half_width := size.x * 0.5 + _body_radius() + 0.4
		var half_depth := size.z * 0.5 + _body_radius() + 0.65
		if absf(local.x) > half_width or absf(local.z) > half_depth:
			continue
		var local_feet := local.y - _body_half_height()
		var local_head := local.y + _body_half_height()
		if local_head < -0.25 or local_feet > size.y + 0.2:
			continue
		return ladder
	return null


## the radius of the player capsule.
func _body_radius() -> float:
	for child in get_children(true):
		var collision := child as CollisionShape3D
		if collision != null and collision.shape is CapsuleShape3D:
			return (collision.shape as CapsuleShape3D).radius
	return 0.4


## the full height of the player capsule.
func _body_full_height() -> float:
	for child in get_children(true):
		var collision := child as CollisionShape3D
		if collision != null and collision.shape is CapsuleShape3D:
			return (collision.shape as CapsuleShape3D).height
	return 1.8


## half the player capsule height.
func _body_half_height() -> float:
	return _body_full_height() * 0.5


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
		# sprint is its own button. Ctrl only crouches. Q slides, and the
		# simulation still requires enough ground speed for the slide.
		var sprint := Input.is_action_pressed("sprint")
		_input.sprint_held = sprint
		_input.crouch_held = Input.is_action_pressed("slip")
		_input.slip_pressed = Input.is_action_just_pressed("slide")
		_input.slip_held = Input.is_action_pressed("slide")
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
	var run_speed := _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)
	var sprint_speed := _live_value("sprint_speed", Tuning.SPRINT_SPEED)
	var was_sprinting := sprinting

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
		var slide_dir := Vector3(velocity.x, 0.0, velocity.z)
		if slide_dir.length_squared() > 0.0:
			slide_dir = slide_dir.normalized()
			var launch := maxf(ground_speed,
				_live_value("slide_speed", 0.0))
			velocity.x = slide_dir.x * launch
			velocity.z = slide_dir.z * launch
			ground_speed = launch
		momentum_slide = inp.sprint_held or was_sprinting
		if momentum_slide:
			carry_speed = maxf(carry_speed, ground_speed)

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
		momentum_slide = false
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
		var sliding_now := slide_frames > 0
		var crouching_now := (inp.crouch_held and not inp.sprint_held \
			or low_ceiling) and not sliding_now
		if sliding_now:
			if momentum_slide:
				# the running slide keeps every bit of its momentum.
				pass
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO,
					_live_value("slide_friction", Tuning.SLIDE_FRICTION) * delta)
		elif crouching_now:
			var wish := _wish_direction(inp)
			var crouch_speed := _live_value("crouch_speed", Tuning.CROUCH_SPEED)
			if wish != Vector3.ZERO:
				if not _keeps_momentum(horizontal, wish, crouch_speed):
					horizontal = horizontal.move_toward(
						wish * crouch_speed,
						_live_value("ground_accel", Tuning.GROUND_ACCEL) * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO,
					_live_value("ground_decel", Tuning.GROUND_DECEL) * delta)
		elif inp.sprint_held:
			var wish := _wish_direction(inp)
			if wish != Vector3.ZERO:
				if not _keeps_momentum(horizontal, wish, sprint_speed):
					horizontal = horizontal.move_toward(
						wish * sprint_speed,
						_live_value("sprint_accel", Tuning.SPRINT_ACCEL) * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO,
					_live_value("sprint_decel", Tuning.SPRINT_DECEL) * delta)
		else:
			var wish := _wish_direction(inp)
			if wish != Vector3.ZERO:
				if not _keeps_momentum(horizontal, wish, run_speed):
					horizontal = horizontal.move_toward(
						wish * run_speed,
						_live_value("ground_accel", Tuning.GROUND_ACCEL) * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO,
					_live_value("ground_decel", Tuning.GROUND_DECEL) * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	else:
		_air_control(delta, inp)

	if slide_frames > 0 and momentum_slide:
		carry_speed = maxf(carry_speed, Vector3(velocity.x, 0.0, velocity.z).length())

	# --- vertical --------------------------------------------------------
	if inp.jump_released and velocity.y > 0.0:
		velocity.y *= _live_value("jump_cut", Tuning.JUMP_CUT)
	if not inp.on_floor:
		velocity.y -= _live_value("gravity", Tuning.GRAVITY) * delta

	# --- limit -----------------------------------------------------------
	var limit := _speed_limit()
	if inp.sprint_held or carry_speed > 0.0:
		limit = maxf(limit, sprint_speed)
	if slide_frames > 0:
		limit = maxf(limit, _live_value("slide_speed", 0.0))
	if carry_speed > 0.0:
		limit = maxf(limit, carry_speed)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var horizontal_speed := horizontal.length()
	if horizontal_speed > limit:
		horizontal *= limit / horizontal_speed
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	horizontal_speed = Vector2(velocity.x, velocity.z).length()

	# --- facing ----------------------------------------------------------
	var wish := _wish_direction(inp)
	if absf(wish.x) > 0.0:
		facing = signf(wish.x)
	speed_ratio = horizontal_speed \
		/ _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)

	# --- counters --------------------------------------------------------
	if slide_frames > 0:
		slide_frames -= 1
	sliding = slide_frames > 0
	if not sliding:
		# the slide is over
		wall_kiss_armed = false
		if not jumped:
			momentum_slide = false
	if wall_kiss_frames > 0 and slide_frames > 0:
		wall_kiss_frames -= 1
	if not inp.on_floor and coyote_frames > 0:
		coyote_frames -= 1
	if wall_kiss_count > 0:
		frames_since_kiss += 1
		if frames_since_kiss > _frames("wall_kiss_chain_frames", Tuning.WALL_KISS_CHAIN_FRAMES):
			wall_kiss_count = 0
			frames_since_kiss = 0
	crouching = ((inp.crouch_held and not inp.sprint_held) or low_ceiling) \
		and not sliding
	sprinting = inp.sprint_held and not crouching and not sliding
	low_posture = crouching or sliding
	# carry fades only when the movement itself has dropped back to a run.
	if carry_speed > 0.0 and not sliding and horizontal_speed <= run_speed + 0.001:
		carry_speed = 0.0
	_was_on_floor = inp.on_floor


## true when a carried slide above [param target_speed] is still pointing the
## way the player asks to go. the uncrouch keeps the momentum instead of
## clamping it back to the walking or crouching target.
func _keeps_momentum(horizontal: Vector3, wish: Vector3, target_speed: float) -> bool:
	if carry_speed <= target_speed + 0.001:
		return false
	if horizontal.length() <= target_speed + 0.001:
		return false
	return horizontal.normalized().dot(wish.normalized()) > 0.9


func _air_control(delta: float, inp: LancerInputState) -> void:
	var direction := _wish_direction(inp)
	if direction == Vector3.ZERO:
		return
	var top_speed := _live_value("max_run_speed", Tuning.MAX_RUN_SPEED)
	if inp.sprint_held and not inp.crouch_held:
		top_speed = _live_value("sprint_speed", Tuning.SPRINT_SPEED)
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
	sprinting = false
	crouching = false
	low_posture = false
	low_ceiling = false
	carry_speed = 0.0
	momentum_slide = false
	on_ladder = false
	ladder_node = null
	_was_on_floor = true
