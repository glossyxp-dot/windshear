# WindShear — the studio camera rig: action offsets and user-authored bobbing
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
# more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## a studio-only camera rig. it nudges the camera position and roll while the
## player slides, lands or jumps, and it runs the player's own walking bob. it
## is zero at rest, so the camera sits on its pivot when nothing is happening.
## it never runs outside the studio.
##
## the action amounts come from WsTweak (slide drop/push/roll, land dip, jump
## kick, smoothing). the bob values come from WsTweak.bob_expressions and are
## written by the player in the studio panel. a plain number is an amplitude:
## a sine bob in metres for x and y, and in degrees for the roll. any other
## text is a Godot expression that reads phase, speed, ratio, slide and
## on_floor.
##
## the rig lives on the camera node, so its offset is local to the view and does
## not disturb the head's yaw. when the studio closes the rig is gone and the
## camera is exactly where fps_view left it.
extends Node3D
class_name CameraFX

## the movement controller.
const Controller := preload("res://addons/windshear/movement/lancer_controller.gd")
## the movement tuning constants.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")
## the tuning script the WsTweak autoload is built from.
const TweakScript := preload("res://addons/windshear/core/ws_tweak.gd")

## every name a bob expression may use: the five inputs, the maths helpers the
## Expression class actually provides, and its constants.
##
## Expression.parse() accepts an unknown name and only fails inside execute(),
## which prints an engine error. checking the names here first means a half
## typed or misspelled expression is quietly ignored instead.
const BOB_IDENTIFIERS := {
	"phase": true, "speed": true, "ratio": true, "slide": true, "on_floor": true,
	"crouching": true, "sprinting": true, "wall_kiss_count": true,
	"on_wall": true, "delta": true,
	"sin": true, "cos": true, "tan": true, "asin": true, "acos": true,
	"atan": true, "atan2": true, "sinh": true, "cosh": true, "tanh": true,
	"asinh": true, "acosh": true, "atanh": true, "sqrt": true, "pow": true,
	"exp": true, "log": true, "floor": true, "ceil": true, "round": true,
	"abs": true, "sign": true, "min": true, "max": true, "clamp": true,
	"lerp": true, "inverse_lerp": true, "remap": true, "smoothstep": true,
	"move_toward": true, "deg_to_rad": true, "rad_to_deg": true, "wrap": true,
	"wrapf": true, "wrapi": true, "snapped": true, "snappedf": true,
	"fmod": true, "fposmod": true, "posmod": true, "is_nan": true,
	"is_inf": true, "is_finite": true, "is_equal_approx": true,
	"is_zero_approx": true, "int": true, "float": true, "bool": true,
	"PI": true, "TAU": true, "INF": true, "NAN": true, "true": true,
	"false": true,
}

## the live tuning numbers.
var tweak: TweakScript = null
## the camera the rig nudges.
var camera: Camera3D = null
## the movement controller, for slide / jump / floor state.
var player: Node3D = null

var _expr_x := Expression.new()
var _expr_y := Expression.new()
var _expr_roll := Expression.new()
var _last_source := {}
var _valid := {}
var _numeric := {}
var _amplitude := {}
var _input_names := PackedStringArray([
	"phase", "speed", "ratio", "slide", "on_floor",
	"crouching", "sprinting", "wall_kiss_count", "on_wall", "delta",
])
var _bob_values := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _last_delta := 0.0

var _target := Vector3.ZERO
var _target_roll := 0.0
var _offset := Vector3.ZERO
var _roll := 0.0
var _phase := 0.0
var _speed_now := 0.0
var _was_on_floor := false
var _land_dip_until := 0.0
var _jump_kick_until := 0.0

## wires the rig to the camera, the player and the tuning autoload.
func set_targets(cam: Camera3D, plyr: Node3D, tw: TweakScript) -> void:
	camera = cam
	player = plyr
	tweak = tw
	if player is CharacterBody3D:
		_was_on_floor = (player as CharacterBody3D).is_on_floor()
	if player is Controller:
		var ctrl := player as Controller
		if not ctrl.jump_performed.is_connected(_on_jump_performed):
			ctrl.jump_performed.connect(_on_jump_performed)

## a jump just happened: kick the camera forward for a moment.
func _on_jump_performed() -> void:
	var kick := _fx_value("camera_fx_jump_kick")
	if kick > 0.0:
		_jump_kick_until = _time() + 0.25
		_target.z += kick

## the current time in seconds, for the dip and kick windows.
func _time() -> float:
	return Time.get_ticks_msec() / 1000.0

## the live value of one camera fx tunable. zero means "no effect".
func _fx_value(key: String) -> float:
	if tweak != null and tweak.is_overridden(key):
		return tweak.value(key)
	return 0.0

## true when every name in a bob expression is a known input, helper or
## constant, and every other character is a digit, operator or bracket.
static func expression_allowed(source: String) -> bool:
	var trimmed := source.strip_edges()
	if trimmed.is_empty():
		return false
	var i := 0
	var n := trimmed.length()
	while i < n:
		var ch := trimmed[i]
		if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
			i += 1
			continue
		if (ch >= "0" and ch <= "9") or ch == ".":
			var seen_dot := false
			while i < n:
				var digit := trimmed[i]
				if digit >= "0" and digit <= "9":
					i += 1
				elif digit == "." and not seen_dot:
					seen_dot = true
					i += 1
				else:
					break
			continue
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or ch == "_":
			var start := i
			while i < n:
				var letter := trimmed[i]
				if (letter >= "a" and letter <= "z") \
						or (letter >= "A" and letter <= "Z") \
						or (letter >= "0" and letter <= "9") or letter == "_":
					i += 1
				else:
					break
			var word := trimmed.substr(start, i - start)
			if not BOB_IDENTIFIERS.has(word):
				return false
			continue
		if "+-*/%(),".contains(ch):
			i += 1
			continue
		return false
	return true


## evaluates one bob axis, parsing it only when its text changes.
##
## a plain number is a walking-bob amplitude and swings with phase. anything
## else is a user expression over the same phase and inputs.
func _evaluate(expr: Expression, axis: String) -> float:
	if tweak == null:
		return 0.0
	var source := String(tweak.bob_expressions.get(axis, "0")).strip_edges()
	if String(_last_source.get(axis, "")) != source:
		_last_source[axis] = source
		if source.is_valid_float():
			_numeric[axis] = true
			_amplitude[axis] = float(source)
			_valid[axis] = true
		else:
			_numeric[axis] = false
			_amplitude[axis] = 0.0
			_valid[axis] = expression_allowed(source) \
				and expr.parse(source, _input_names) == OK
	if not bool(_valid.get(axis, false)):
		return 0.0
	if bool(_numeric.get(axis, false)):
		return sin(_phase) * float(_amplitude.get(axis, 0.0))
	var result: Variant = expr.execute(_bob_values)
	if typeof(result) == TYPE_FLOAT or typeof(result) == TYPE_INT:
		return float(result)
	return 0.0

## rebuilds the target offset and roll for this frame.
func _targets() -> void:
	_target = Vector3.ZERO
	_target_roll = 0.0

	var sliding := false
	var on_floor := false
	var ground_speed := 0.0
	var ratio := 0.0
	var crouching := false
	var sprinting := false
	var wall_kiss_count := 0
	var on_wall := false
	if player is Controller:
		var ctrl := player as Controller
		sliding = ctrl.sliding
		on_floor = ctrl.is_on_floor()
		crouching = ctrl.crouching
		sprinting = ctrl.sprinting
		wall_kiss_count = ctrl.wall_kiss_count
		on_wall = ctrl.is_on_wall()
		ground_speed = Vector2(ctrl.velocity.x, ctrl.velocity.z).length()
		var max_speed := tweak.value("max_run_speed") if tweak != null else Tuning.MAX_RUN_SPEED
		ratio = 0.0 if max_speed <= 0.0 else ground_speed / max_speed
	elif player is CharacterBody3D:
		on_floor = (player as CharacterBody3D).is_on_floor()
		on_wall = (player as CharacterBody3D).is_on_wall()

	# sliding: drop, push forward and roll into the turn.
	if sliding:
		var drop := _fx_value("camera_fx_slide_drop")
		var push := _fx_value("camera_fx_slide_push")
		var roll := _fx_value("camera_fx_slide_roll")
		_target.y -= drop
		_target.z -= push
		_target_roll += roll

	# landing dip: a brief sink when the player hits the floor.
	if not _was_on_floor and on_floor:
		var dip := _fx_value("camera_fx_land_dip")
		if dip > 0.0:
			_land_dip_until = _time() + 0.25
	_was_on_floor = on_floor
	if _time() < _land_dip_until:
		_target.y -= _fx_value("camera_fx_land_dip")

	# jump kick window.
	if _time() < _jump_kick_until:
		_target.z += _fx_value("camera_fx_jump_kick")

	# user-authored bobbing, scaled by speed so it is still at rest.
	if tweak != null:
		_bob_values[0] = _phase
		_bob_values[1] = ground_speed
		_bob_values[2] = ratio
		_bob_values[3] = 1.0 if sliding else 0.0
		_bob_values[4] = 1.0 if on_floor else 0.0
		_bob_values[5] = 1.0 if crouching else 0.0
		_bob_values[6] = 1.0 if sprinting else 0.0
		_bob_values[7] = float(wall_kiss_count)
		_bob_values[8] = 1.0 if on_wall else 0.0
		_bob_values[9] = _last_delta
		_target.x += _evaluate(_expr_x, "x") * ratio
		_target.y += _evaluate(_expr_y, "y") * ratio
		_target_roll += _evaluate(_expr_roll, "roll") * ratio

	_speed_now = ground_speed

## applies the smoothed offset and roll to the camera.
func _apply(delta: float) -> void:
	var smoothing := 0.1
	if tweak != null:
		smoothing = maxf(tweak.value("camera_fx_smoothing"), 0.001)
	var k := 1.0 - exp(-delta / smoothing)
	_offset = _offset.lerp(_target, k)
	_roll = lerp(_roll, _target_roll, k)
	if camera != null:
		camera.position = _offset
		camera.rotation.z = deg_to_rad(_roll)
	# phase always ticks, faster while moving, so the bob swings at a walking
	# pace instead of buzzing against the smoothing.
	_phase += delta * (0.5 + _speed_now * 0.8)

func _process(delta: float) -> void:
	if camera == null or player == null:
		return
	_last_delta = delta
	_targets()
	_apply(delta)
