# WindShear — a gun or turret that launches shots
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
## a shooter is a gun or a turret. it takes a projectile prefab and launches it,
## aiming at a target you name or straight ahead the way it is pointed. it can
## fire one shot, a burst, or keep firing on a rhythm, and it starts on its own,
## when a named signal arrives, or both. a pistol, a turret and a rain of arrows
## are all built from this one piece. nothing is preset; the prefab, the aim and
## the rhythm are set by hand.
##
## like the rest of the studio's logic, a shooter only fires while the play tool
## says a map is live, and what it launches lives only for that run, so editing a
## map never sets shots flying.
@tool
extends Node3D
class_name WSKitShooter

## what starts a shooter.
enum Trigger {
	START,
	SIGNAL,
	START_AND_SIGNAL,
}

## the trigger names in enum order, for dropdowns.
const TRIGGER_NAMES := ["start", "signal", "start and signal"]
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can fire it.
const GROUP := "ws_behavior"

## the projectile prefab this shooter launches.
@export_file("*.tscn") var projectile_path := "":
	set(value):
		projectile_path = value
		_prefab = null
## what starts the shooter.
@export var trigger: Trigger = Trigger.START:
	set(value):
		trigger = value
## the signal that fires a shooter whose trigger hears signals.
@export var signal_in := "":
	set(value):
		signal_in = value
## how many shots to fire. zero fires without end.
@export var count := 1:
	set(value):
		count = value
## seconds between shots. zero fires them all at once.
@export var interval := 0.0:
	set(value):
		interval = maxf(value, 0.0)
## the node the shooter aims at, found by name. empty fires straight ahead.
@export var target_name := "":
	set(value):
		target_name = value
## how far ahead of the shooter the shot appears, in metres.
@export var muzzle_offset := Vector3(0.0, 0.0, -1.0):
	set(value):
		muzzle_offset = value

var _prefab: PackedScene
var _fired := 0
var _firing := false
var _timer := 0.0
var _started := false


func _ready() -> void:
	add_to_group(GROUP)
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger == Trigger.START or trigger == Trigger.START_AND_SIGNAL:
		if not _started:
			_started = true
			_begin()
	if _firing:
		_timer += delta
		while interval > 0.0 and _timer >= interval and _wants_more():
			_timer -= interval
			_fire_one()
		if not _wants_more():
			_firing = false


## called by the signal bus; a matching signal fires the shooter.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger == Trigger.SIGNAL or trigger == Trigger.START_AND_SIGNAL:
		if signal_in.is_empty() or signal_name != signal_in:
			return
		_begin()


## the number of shots fired so far this run.
func fired_count() -> int:
	return _fired


## true while the shooter still has shots to fire this run.
func _wants_more() -> bool:
	return count <= 0 or _fired < count


## starts firing: all at once when there is no interval, or one per interval.
func _begin() -> void:
	if projectile_path.is_empty():
		return
	_fired = 0
	_timer = 0.0
	if interval <= 0.0:
		while _wants_more():
			if not _fire_one():
				break
		_firing = false
	else:
		_firing = true


## launches one shot and returns true when it landed.
func _fire_one() -> bool:
	if not _wants_more():
		return false
	var scene := _load_prefab()
	if scene == null:
		return false
	var instance := scene.instantiate()
	if not (instance is Node3D):
		instance.free()
		return false
	var parent := get_parent()
	if parent == null:
		instance.free()
		return false
	var shot := instance as Node3D
	parent.add_child(shot)
	shot.global_position = global_position + \
		global_transform.basis * muzzle_offset
	if shot is WSKitProjectile:
		var projectile := shot as WSKitProjectile
		projectile.direction = _aim_direction(shot)
		projectile.launch()
	_fired += 1
	return true


## the world direction the shot should fly: at the target, or straight ahead.
func _aim_direction(shot: Node3D) -> Vector3:
	var target := _resolve_target()
	if target != null:
		var to_target := target.global_position - shot.global_position
		if to_target.length_squared() > 0.0001:
			return to_target.normalized()
	return -global_transform.basis.z


## finds the aim target by name under the current scene.
func _resolve_target() -> Node3D:
	if target_name.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var found := tree.current_scene.find_child(target_name, true, false)
	return found as Node3D


## loads and remembers the projectile prefab.
func _load_prefab() -> PackedScene:
	if _prefab != null and is_instance_valid(_prefab):
		return _prefab
	if projectile_path.is_empty() or not ResourceLoader.exists(projectile_path):
		return null
	var resource := ResourceLoader.load(projectile_path)
	if resource is PackedScene:
		_prefab = resource as PackedScene
	return _prefab