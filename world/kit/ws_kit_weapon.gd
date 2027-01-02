# WindShear — the gun the player carries and fires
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
## a weapon is how the player fights back. it takes a projectile prefab and
## launches it the moment the fire button is pressed, as fast or as slow as you
## set, out of the player's own eyes and along the line of their sight. it can
## also be fired by a named signal, so a trap, a script or another piece can pull
## the trigger. a pistol, a rifle and a slow heavy cannon are all built from this
## one piece. nothing is preset; the shot, the rate and the aim are set by hand.
##
## like the rest of the studio's logic, a weapon only fires while the play tool
## says a map is live, so editing a map never sets shots flying.
@tool
extends Node3D
class_name WSKitWeapon

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can fire it.
const GROUP := "ws_behavior"
## the input action the player presses to fire.
const FIRE_ACTION := "primary_fire"

## the projectile prefab this weapon launches.
@export_file("*.tscn") var projectile_path := "":
	set(value):
		projectile_path = value
		_prefab = null
## how many shots per second the weapon can fire.
@export var fire_rate := 3.0:
	set(value):
		fire_rate = maxf(value, 0.0)
## the node the weapon aims at, found by name. empty fires along the sight.
@export var target_name := "":
	set(value):
		target_name = value
## where the shot appears relative to the player's eye, in metres.
@export var muzzle_offset := Vector3.ZERO:
	set(value):
		muzzle_offset = value
## a signal that fires the weapon, empty for none.
@export var fire_signal := "":
	set(value):
		fire_signal = value
## a sound played each time the weapon fires.
@export_file("*.ogg", "*.wav", "*.mp3") var fire_sound := "":
	set(value):
		fire_sound = value

var _prefab: PackedScene
var _cooldown := 0.0
var _fired := 0


func _ready() -> void:
	add_to_group(GROUP)
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if _cooldown > 0.0:
		_cooldown -= delta
	if fire_rate <= 0.0:
		return
	if Input.is_action_pressed(FIRE_ACTION):
		try_fire()


## called by the signal bus; a matching signal pulls the trigger.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if fire_signal.is_empty() or signal_name != fire_signal:
		return
	try_fire()


## the number of shots fired so far this run.
func fired_count() -> int:
	return _fired


## true when the weapon is ready to fire again.
func is_ready() -> bool:
	return _cooldown <= 0.0 and not projectile_path.is_empty()


## fires one shot if the weapon is ready. true when a shot left the barrel.
func try_fire() -> bool:
	if not Engine.has_meta(LIVE_KEY):
		return false
	if _cooldown > 0.0 or projectile_path.is_empty():
		return false
	var shot := _launch()
	if not shot:
		return false
	_fired += 1
	_cooldown = 1.0 / fire_rate if fire_rate > 0.0 else 0.0
	_play_fire_sound()
	return true


## spawns the projectile out of the player's eye along their line of sight.
## returns the shot, or null when there was no prefab or nowhere to put it.
func _launch() -> Node3D:
	var scene := _load_prefab()
	if scene == null:
		return null
	var instance := scene.instantiate()
	if not (instance is Node3D):
		instance.free()
		return null
	var parent := get_parent()
	if parent == null:
		instance.free()
		return null
	var shot := instance as Node3D
	parent.add_child(shot)
	var origin := _muzzle_origin()
	shot.global_position = origin + muzzle_offset
	if shot is WSKitProjectile:
		var projectile := shot as WSKitProjectile
		projectile.direction = _aim_direction(origin)
		projectile.launch()
	return shot


## the point the shot leaves from: the player's eye, or the weapon's own place.
func _muzzle_origin() -> Vector3:
	var camera := _active_camera()
	if camera != null:
		return camera.global_position
	return global_position


## the world direction the shot flies: at the target, or along the sight.
func _aim_direction(origin: Vector3) -> Vector3:
	var target := _resolve_target()
	if target != null:
		var to_target := target.global_position - origin
		if to_target.length_squared() > 0.0001:
			return to_target.normalized()
	var camera := _active_camera()
	if camera != null:
		return -camera.global_transform.basis.z
	return -global_transform.basis.z


## the camera the player is looking through, or null when there is none.
func _active_camera() -> Camera3D:
	var viewport := get_viewport()
	if viewport != null:
		var current := viewport.get_camera_3d()
		if current != null and is_instance_valid(current):
			return current
	return null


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


## plays the fire sound, if one was chosen and loaded.
func _play_fire_sound() -> void:
	if fire_sound.is_empty():
		return
	var stream := _load_stream(fire_sound)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "FireSound"
	player.stream = stream
	player.global_position = _muzzle_origin()
	player.unit_size = 10.0
	var parent := get_parent()
	if parent == null:
		return
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()


## loads an audio file as a stream, or null when it cannot be read.
func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is AudioStream:
			return resource as AudioStream
	if not FileAccess.file_exists(path):
		return null
	var absolute := ProjectSettings.globalize_path(path)
	var ext := path.get_extension().to_lower()
	var raw: Resource = null
	match ext:
		"wav":
			raw = AudioStreamWAV.load_from_file(absolute)
		"ogg":
			raw = AudioStreamOggVorbis.load_from_file(absolute)
		"mp3":
			raw = AudioStreamMP3.load_from_file(absolute)
		_:
			return null
	if raw is AudioStream:
		return raw as AudioStream
	return null