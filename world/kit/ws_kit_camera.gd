# WindShear — a camera the designer places, tunes and cuts to
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
# for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## a camera is how the game sees the world. this piece can stand still, follow a
## target from behind, orbit around one, or keep its place and turn to watch it.
## any named signal can cut the view to it, so a button, a sensor, a sequence or
## a pickup can all take over the screen; it can also take the view the moment a
## map goes live. the field of view is yours to set. nothing is preset; the mode,
## the target and the numbers are all chosen by hand.
##
## like the rest of the studio's logic, a camera only drives the view while the
## play tool says a map is live, so editing a map never steals the editor's view.
@tool
extends Camera3D
class_name WSKitCamera

## how a camera moves on its own.
enum Mode {
	FIXED,
	FOLLOW,
	ORBIT,
	LOOK_AT,
}

## the mode names in enum order, for dropdowns.
const MODE_NAMES := ["fixed", "follow", "orbit", "look at"]
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and pickups share, so a signal can cut to it.
const GROUP := "ws_behavior"

## how the camera moves on its own.
@export var mode: Mode = Mode.FIXED:
	set(value):
		mode = value
## the node the camera follows, orbits or watches, found by name.
@export var target_name := "":
	set(value):
		target_name = value
## how far behind the target a follow camera sits, in metres.
@export var follow_distance := 6.0:
	set(value):
		follow_distance = maxf(value, 0.0)
## how far above the target a follow or orbit camera sits, in metres.
@export var follow_height := 3.0:
	set(value):
		follow_height = value
## how quickly a moving camera catches up. higher is snappier.
@export var follow_smooth := 8.0:
	set(value):
		follow_smooth = maxf(value, 0.0)
## how far from its target an orbit camera circles, in metres.
@export var orbit_radius := 8.0:
	set(value):
		orbit_radius = maxf(value, 0.0)
## how high an orbit camera flies above its target, in metres.
@export var orbit_height := 4.0:
	set(value):
		orbit_height = value
## how fast an orbit camera circles, in degrees per second.
@export var orbit_speed := 20.0:
	set(value):
		orbit_speed = value
## a signal that cuts the view to this camera.
@export var cut_signal := "":
	set(value):
		cut_signal = value
## whether this camera takes the view the moment a map goes live.
@export var active_on_start := false:
	set(value):
		active_on_start = value

var _orbit_angle := 0.0
var _started := false
var _cut_in := false


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not _started:
		_started = true
		if active_on_start:
			_cut_to_view()
	if mode == Mode.FIXED:
		return
	var target := _resolve_target()
	if target == null:
		return
	match mode:
		Mode.FOLLOW:
			_follow(target, delta)
		Mode.ORBIT:
			_orbit(target, delta)
		Mode.LOOK_AT:
			_watch(target)
		Mode.FIXED:
			pass


## called by the signal bus; a matching signal cuts the view to this camera.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if cut_signal.is_empty() or signal_name != cut_signal:
		return
	_cut_to_view()


## true once this camera has taken the view, by signal or by starting.
func is_cut_in() -> bool:
	return _cut_in


## takes the view: this camera becomes the current one.
func _cut_to_view() -> void:
	_cut_in = true
	make_current()


## moves behind the target, catching up at the smoothed rate.
func _follow(target: Node3D, delta: float) -> void:
	var desired := target.global_position + \
		target.global_transform.basis * Vector3(0.0, follow_height,
			follow_distance)
	global_position = global_position.lerp(desired,
		clampf(follow_smooth * delta, 0.0, 1.0))
	_watch(target)


## circles around the target at the chosen radius, height and speed.
func _orbit(target: Node3D, delta: float) -> void:
	_orbit_angle += orbit_speed * delta
	var angle := deg_to_rad(_orbit_angle)
	var desired := target.global_position + Vector3(
		cos(angle) * orbit_radius, orbit_height, sin(angle) * orbit_radius)
	global_position = global_position.lerp(desired,
		clampf(follow_smooth * delta, 0.0, 1.0))
	_watch(target)


## turns the camera to face its target, wherever it is.
func _watch(target: Node3D) -> void:
	var to_target := target.global_position - global_position
	if to_target.length_squared() <= 0.0001:
		return
	look_at(target.global_position, Vector3.UP)


## finds the target node by name under the current scene.
func _resolve_target() -> Node3D:
	if target_name.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var found := tree.current_scene.find_child(target_name, true, false)
	return found as Node3D