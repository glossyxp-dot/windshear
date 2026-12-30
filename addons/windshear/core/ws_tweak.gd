# WindShear — live movement overrides for the workbench (the WsTweak autoload)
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
## the canonical movement numbers live in `ws_tuning.gd` and the test suite
## pins them against `TECH_SPEC.md`. this autoload sits on top of them.
##
## the movement workbench writes overrides here. the controller and the camera rig
## read them. the numbers go live while you are standing in the room. that is the
## whole point. you tune the movement by feel, not by editing code and re-running
## the suite.
##
## overrides are never loaded automatically. only the workbench loads them. the
## headless suite always runs on the documented numbers. even if somebody left a
## saved profile behind. the profile lives outside the repository, in the user
## data folder. a tuned number is not canon until it is written down. somebody
## writes it into the code and the documents.
extends Node

## the canonical tuning constants.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")

## where the saved profile lives. it is outside the repository on purpose.
const PROFILE_PATH := "user://movement_workbench.json"

## the file the profile is read from and written to.
##
## it is a property rather than a constant. the test suite can point it somewhere
## harmless. a test must never overwrite the real profile.
var profile_file := PROFILE_PATH

## every number the workbench can move.
##
## each entry carries the label, the unit, the range, the step and the default. it
## carries the name of the constant the default came from. the panel builds itself
## out of this table. adding a knob is one entry and no scene editing. the tuning
## suite checks every default against the constant it claims to come from. the
## panel cannot quietly start lying.
const TUNABLES := {
	"max_run_speed": {
		"label": "run speed", "unit": "m/s", "group": "ground",
		"min": 4.0, "max": 30.0, "step": 0.1, "integer": false,
		"default": Tuning.MAX_RUN_SPEED, "const": "MAX_RUN_SPEED",
	},
	"ground_accel": {
		"label": "ground accel", "unit": "m/s2", "group": "ground",
		"min": 10.0, "max": 300.0, "step": 1.0, "integer": false,
		"default": Tuning.GROUND_ACCEL, "const": "GROUND_ACCEL",
	},
	"ground_decel": {
		"label": "ground decel", "unit": "m/s2", "group": "ground",
		"min": 10.0, "max": 300.0, "step": 1.0, "integer": false,
		"default": Tuning.GROUND_DECEL, "const": "GROUND_DECEL",
	},
	"sprint_speed": {
		"label": "sprint speed", "unit": "m/s", "group": "sprint",
		"min": 14.0, "max": 40.0, "step": 0.1, "integer": false,
		"default": Tuning.SPRINT_SPEED, "const": "SPRINT_SPEED",
	},
	"sprint_accel": {
		"label": "sprint accel", "unit": "m/s2", "group": "sprint",
		"min": 10.0, "max": 400.0, "step": 1.0, "integer": false,
		"default": Tuning.SPRINT_ACCEL, "const": "SPRINT_ACCEL",
	},
	"sprint_decel": {
		"label": "sprint decel", "unit": "m/s2", "group": "sprint",
		"min": 10.0, "max": 300.0, "step": 1.0, "integer": false,
		"default": Tuning.SPRINT_DECEL, "const": "SPRINT_DECEL",
	},
	"crouch_speed": {
		"label": "crouch speed", "unit": "m/s", "group": "crouch",
		"min": 1.0, "max": 14.0, "step": 0.1, "integer": false,
		"default": Tuning.CROUCH_SPEED, "const": "CROUCH_SPEED",
	},
	"crouch_height": {
		"label": "crouch height", "unit": "m", "group": "crouch",
		"min": 0.5, "max": 2.0, "step": 0.05, "integer": false,
		"default": Tuning.CROUCH_HEIGHT, "const": "CROUCH_HEIGHT",
	},
	"crouch_eye_height": {
		"label": "crouch eye", "unit": "m", "group": "crouch",
		"min": 0.3, "max": 1.8, "step": 0.05, "integer": false,
		"default": Tuning.CROUCH_EYE_HEIGHT, "const": "CROUCH_EYE_HEIGHT",
	},
	"air_accel": {
		"label": "air accel", "unit": "m/s2", "group": "air",
		"min": 0.0, "max": 200.0, "step": 1.0, "integer": false,
		"default": Tuning.AIR_ACCEL, "const": "AIR_ACCEL",
	},
	"air_accel_max_contrib": {
		"label": "air cap", "unit": "m/s", "group": "air",
		"min": 0.0, "max": 10.0, "step": 0.1, "integer": false,
		"default": Tuning.AIR_ACCEL_MAX_CONTRIB, "const": "AIR_ACCEL_MAX_CONTRIB",
	},
	"gravity": {
		"label": "gravity", "unit": "m/s2", "group": "air",
		"min": 10.0, "max": 150.0, "step": 1.0, "integer": false,
		"default": Tuning.GRAVITY, "const": "GRAVITY",
	},
	"jump_velocity": {
		"label": "jump velocity", "unit": "m/s", "group": "jump",
		"min": 4.0, "max": 30.0, "step": 0.1, "integer": false,
		"default": Tuning.JUMP_VELOCITY, "const": "JUMP_VELOCITY",
	},
	"jump_cut": {
		"label": "jump cut", "unit": "x", "group": "jump",
		"min": 0.05, "max": 1.0, "step": 0.05, "integer": false,
		"default": Tuning.JUMP_CUT, "const": "JUMP_CUT",
	},
	"coyote_frames": {
		"label": "coyote", "unit": "frames", "group": "jump",
		"min": 0.0, "max": 30.0, "step": 1.0, "integer": true,
		"default": float(Tuning.COYOTE_FRAMES), "const": "COYOTE_FRAMES",
	},
	"jump_buffer_frames": {
		"label": "jump buffer", "unit": "frames", "group": "jump",
		"min": 0.0, "max": 30.0, "step": 1.0, "integer": true,
		"default": float(Tuning.JUMP_BUFFER_FRAMES), "const": "JUMP_BUFFER_FRAMES",
	},
	"slide_duration": {
		"label": "slide time", "unit": "s", "group": "slide",
		"min": 0.1, "max": 1.5, "step": 0.05, "integer": false,
		"default": Tuning.SLIDE_DURATION, "const": "SLIDE_DURATION",
	},
	"slide_friction": {
		"label": "slide friction", "unit": "m/s2", "group": "slide",
		"min": 0.0, "max": 40.0, "step": 0.5, "integer": false,
		"default": Tuning.SLIDE_FRICTION, "const": "SLIDE_FRICTION",
	},
	"slide_min_speed": {
		"label": "slide needs", "unit": "m/s", "group": "slide",
		"min": 0.0, "max": 29.0, "step": 0.5, "integer": false,
		"default": Tuning.SLIDE_MIN_SPEED, "const": "SLIDE_MIN_SPEED",
	},
	"slide_speed": {
		"label": "slide speed", "unit": "m/s", "group": "slide",
		"min": 0.0, "max": 60.0, "step": 0.5, "integer": false,
		"default": Tuning.SLIDE_SPEED, "const": "SLIDE_SPEED",
	},
	"wall_kiss_window_frames": {
		"label": "wall window", "unit": "frames", "group": "wall-jump",
		"min": 1.0, "max": 10.0, "step": 1.0, "integer": true,
		"default": float(Tuning.WALL_KISS_WINDOW_FRAMES), "const": "WALL_KISS_WINDOW_FRAMES",
	},
	"wall_kiss_boost": {
		"label": "wall boost", "unit": "m/s", "group": "wall-jump",
		"min": 0.0, "max": 3.0, "step": 0.05, "integer": false,
		"default": Tuning.WALL_KISS_BOOST, "const": "WALL_KISS_BOOST",
	},
	"wall_kiss_cap": {
		"label": "wall chain", "unit": "jumps", "group": "wall-jump",
		"min": 1.0, "max": 10.0, "step": 1.0, "integer": true,
		"default": float(Tuning.WALL_KISS_CAP), "const": "WALL_KISS_CAP",
	},
	"wall_kiss_chain_frames": {
		"label": "wall chain life", "unit": "frames", "group": "wall-jump",
		"min": 5.0, "max": 120.0, "step": 1.0, "integer": true,
		"default": float(Tuning.WALL_KISS_CHAIN_FRAMES), "const": "WALL_KISS_CHAIN_FRAMES",
	},
	"wall_kiss_speed_ceiling": {
		"label": "speed ceiling", "unit": "m/s", "group": "wall-jump",
		"min": 14.0, "max": 40.0, "step": 0.1, "integer": false,
		"default": Tuning.WALL_KISS_SPEED_CEILING, "const": "WALL_KISS_SPEED_CEILING",
	},
	"camera_mouse_sensitivity": {
		"label": "mouse speed", "unit": "rad/px", "group": "camera",
		"min": 0.0005, "max": 0.01, "step": 0.0001, "integer": false,
		"default": Tuning.CAMERA_MOUSE_SENSITIVITY, "const": "CAMERA_MOUSE_SENSITIVITY",
	},
	"camera_eye_height": {
		"label": "camera height", "unit": "m", "group": "camera",
		"min": 0.5, "max": 4.0, "step": 0.05, "integer": false,
		"default": Tuning.CAMERA_EYE_HEIGHT, "const": "CAMERA_EYE_HEIGHT",
	},
	"camera_base_fov": {
		"label": "fov", "unit": "deg", "group": "camera",
		"min": 50.0, "max": 110.0, "step": 1.0, "integer": false,
		"default": Tuning.CAMERA_BASE_FOV, "const": "CAMERA_BASE_FOV",
	},
	"camera_controller_sensitivity": {
		"label": "stick speed", "unit": "rad/s", "group": "camera",
		"min": 0.5, "max": 12.0, "step": 0.1, "integer": false,
		"default": Tuning.CAMERA_CONTROLLER_SENSITIVITY,
		"const": "CAMERA_CONTROLLER_SENSITIVITY",
	},
	"camera_pitch_limit_deg": {
		"label": "pitch limit", "unit": "deg", "group": "camera",
		"min": 10.0, "max": 89.0, "step": 1.0, "integer": false,
		"default": Tuning.CAMERA_PITCH_LIMIT_DEG, "const": "CAMERA_PITCH_LIMIT_DEG",
	},
	"camera_fx_slide_drop": {
		"label": "slide drop", "unit": "m", "group": "camera",
		"min": 0.0, "max": 1.0, "step": 0.01, "integer": false,
		"default": 0.0, "const": "",
	},
	"camera_fx_slide_push": {
		"label": "slide push", "unit": "m", "group": "camera",
		"min": 0.0, "max": 1.0, "step": 0.01, "integer": false,
		"default": 0.0, "const": "",
	},
	"camera_fx_slide_roll": {
		"label": "slide roll", "unit": "deg", "group": "camera",
		"min": 0.0, "max": 30.0, "step": 0.5, "integer": false,
		"default": 0.0, "const": "",
	},
	"camera_fx_land_dip": {
		"label": "land dip", "unit": "m", "group": "camera",
		"min": 0.0, "max": 1.0, "step": 0.01, "integer": false,
		"default": 0.0, "const": "",
	},
	"camera_fx_jump_kick": {
		"label": "jump kick", "unit": "m", "group": "camera",
		"min": 0.0, "max": 1.0, "step": 0.01, "integer": false,
		"default": 0.0, "const": "",
	},
	"camera_fx_smoothing": {
		"label": "fx smoothing", "unit": "s", "group": "camera",
		"min": 0.0, "max": 1.0, "step": 0.01, "integer": false,
		"default": 0.1, "const": "",
	},
	"wall_kiss_fracture": {
		"label": "fracture", "unit": "", "group": "wall-jump",
		"min": 0.0, "max": 1.0, "step": 1.0, "integer": true, "flag": true,
		"default": 0.0, "const": "",
	},
	"wall_kiss_fracture_cap": {
		"label": "fracture cap", "unit": "jumps", "group": "wall-jump",
		"min": 1.0, "max": 12.0, "step": 1.0, "integer": true,
		"default": float(Tuning.WALL_KISS_FRACTURE_CAP),
		"const": "WALL_KISS_FRACTURE_CAP",
	},
	"wall_kiss_fracture_ceiling": {
		"label": "fracture ceiling", "unit": "m/s", "group": "wall-jump",
		"min": 14.0, "max": 60.0, "step": 0.1, "integer": false,
		"default": Tuning.WALL_KISS_FRACTURE_SPEED_CEILING,
		"const": "WALL_KISS_FRACTURE_SPEED_CEILING",
	},
	"filament_lock_time": {
		"label": "lock time", "unit": "s", "group": "filament",
		"min": 0.0, "max": 2.0, "step": 0.01, "integer": false,
		"default": Tuning.FILAMENT_LOCK_TIME, "const": "FILAMENT_LOCK_TIME",
	},
	"filament_cone_degrees": {
		"label": "cone", "unit": "deg", "group": "filament",
		"min": 1.0, "max": 90.0, "step": 1.0, "integer": false,
		"default": Tuning.FILAMENT_CONE_DEGREES, "const": "FILAMENT_CONE_DEGREES",
	},
	"player_radius": {
		"label": "body radius", "unit": "m", "group": "player",
		"min": 0.1, "max": 2.0, "step": 0.05, "integer": false,
		"default": 0.4, "const": "",
	},
	"player_height": {
		"label": "body height", "unit": "m", "group": "player",
		"min": 0.8, "max": 6.0, "step": 0.05, "integer": false,
		"default": 1.8, "const": "",
	},
	"floor_max_angle": {
		"label": "floor angle", "unit": "deg", "group": "player",
		"min": 1.0, "max": 89.0, "step": 1.0, "integer": false,
		"default": 45.0, "const": "",
	},
	"floor_snap_length": {
		"label": "floor snap", "unit": "m", "group": "player",
		"min": 0.0, "max": 2.0, "step": 0.01, "integer": false,
		"default": 0.1, "const": "",
	},
	"wall_min_slide_angle": {
		"label": "wall slide", "unit": "deg", "group": "player",
		"min": 0.0, "max": 89.0, "step": 1.0, "integer": false,
		"default": 15.0, "const": "",
	},
	"safe_margin": {
		"label": "safe margin", "unit": "m", "group": "player",
		"min": 0.0, "max": 0.2, "step": 0.001, "integer": false,
		"default": 0.001, "const": "",
	},
	"time_scale": {
		"label": "time scale", "unit": "x", "group": "engine",
		"min": 0.05, "max": 4.0, "step": 0.05, "integer": false,
		"default": 1.0, "const": "",
	},
	"physics_tick": {
		"label": "physics tick", "unit": "Hz", "group": "engine",
		"min": 20.0, "max": 240.0, "step": 1.0, "integer": true,
		"default": float(Tuning.PHYSICS_TICK), "const": "PHYSICS_TICK",
	},
	"max_fps": {
		"label": "max fps", "unit": "fps", "group": "engine",
		"min": 0.0, "max": 480.0, "step": 1.0, "integer": true,
		"default": 0.0, "const": "",
	},
	"invert_y": {
		"label": "invert look", "unit": "", "group": "game",
		"min": 0.0, "max": 1.0, "step": 1.0, "integer": true, "flag": true,
		"default": 0.0, "const": "",
	},
	"master_volume": {
		"label": "volume", "unit": "", "group": "game",
		"min": 0.0, "max": 1.0, "step": 0.05, "integer": false,
		"default": 0.8, "const": "",
	},
	"sun_energy": {
		"label": "sun energy", "unit": "", "group": "world",
		"min": 0.0, "max": 10.0, "step": 0.1, "integer": false,
		"default": 0.55, "const": "",
	},
	"sun_pitch": {
		"label": "sun pitch", "unit": "deg", "group": "world",
		"min": -90.0, "max": 0.0, "step": 1.0, "integer": false,
		"default": -55.0, "const": "",
	},
	"sun_yaw": {
		"label": "sun yaw", "unit": "deg", "group": "world",
		"min": -180.0, "max": 180.0, "step": 1.0, "integer": false,
		"default": -30.0, "const": "",
	},
	"ambient_energy": {
		"label": "ambient", "unit": "", "group": "world",
		"min": 0.0, "max": 5.0, "step": 0.05, "integer": false,
		"default": 0.22, "const": "",
	},
	"fog_density": {
		"label": "fog", "unit": "", "group": "world",
		"min": 0.0, "max": 0.1, "step": 0.001, "integer": false,
		"default": 0.0, "const": "",
	},
}

## the groups, in the order the panel shows them.
const GROUPS := ["ground", "sprint", "crouch", "air", "jump", "slide",
	"wall-jump", "filament", "camera", "player", "engine", "game", "world"]

## the default speed feel of this workbench. the documented tuning numbers stay
## in ws_tuning.gd for the tests; the player's own defaults are these.
const DEFAULT_SPEEDS := {
	"max_run_speed": 20.0,
	"sprint_speed": 30.0,
	"slide_speed": 35.0,
}

## the live values, by tunable name. empty means "use the documented number".
##
## the controller and the camera rig hold a reference to this same dictionary. a
## slider that moves writes straight into the live simulation.
var overrides := {}

## the player's notes about this profile. they save with it.
var notes := ""

## the user-authored camera bob expressions, one per axis.
##
## each is a Godot expression the player wrote themselves. the camera rig
## evaluates them with the current phase, speed, ratio, slide and on_floor.
## the default "0" means no bobbing at all.
var bob_expressions := {
	"x": "0",
	"y": "0.5",
	"roll": "0.1",
}


func _ready() -> void:
	_apply_default_speeds()


## puts the default speed feel into the overrides wherever it is missing.
func _apply_default_speeds() -> void:
	for key in DEFAULT_SPEEDS.keys():
		if not overrides.has(key):
			overrides[key] = float(DEFAULT_SPEEDS[key])


## the live value of one tunable.
func value(key: String) -> float:
	if overrides.has(key):
		return float(overrides[key])
	return float(TUNABLES[key]["default"])


## the live value of one tunable, rounded to whole frames or whole jumps.
func int_value(key: String) -> int:
	return int(round(value(key)))


## true when this tunable has been moved off its documented value.
func is_overridden(key: String) -> bool:
	return overrides.has(key)


## moves one tunable.
func set_override(key: String, new_value: float) -> void:
	overrides[key] = new_value


## puts one tunable back to its documented value.
func clear_override(key: String) -> void:
	overrides.erase(key)
	if DEFAULT_SPEEDS.has(key):
		overrides[key] = float(DEFAULT_SPEEDS[key])


## puts every tunable back to its documented value.
func clear_all() -> void:
	overrides.clear()
	_apply_default_speeds()


## the absolute path of the profile file.
func profile_path() -> String:
	return ProjectSettings.globalize_path(profile_file)


## loads the saved profile. returns false when there isnt one.
func load_profile() -> bool:
	if not FileAccess.file_exists(profile_file):
		return false
	var file := FileAccess.open(profile_file, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	overrides.clear()
	var saved: Dictionary = parsed.get("overrides", {})
	for key in saved.keys():
		if TUNABLES.has(key):
			overrides[key] = float(saved[key])
	notes = String(parsed.get("notes", ""))
	var saved_expressions: Dictionary = parsed.get("bob_expressions", {})
	if typeof(saved_expressions) == TYPE_DICTIONARY:
		for key in bob_expressions.keys():
			if saved_expressions.has(key):
				bob_expressions[key] = String(saved_expressions[key])
	_apply_default_speeds()
	return true


## saves the profile. returns false when the file could not be written.
func save_profile() -> bool:
	var file := FileAccess.open(profile_file, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"overrides": overrides,
		"notes": notes,
		"bob_expressions": bob_expressions,
	}, "  "))
	return true


## the profile as a block of text, for pasting into a message.
func profile_text() -> String:
	return JSON.stringify({
		"overrides": overrides,
		"notes": notes,
	}, "  ")
