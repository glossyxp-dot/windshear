# WindShear — a shot that flies and hurts what it strikes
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
## a projectile is a shot: a bullet, an arrow, a fireball. it flies in a
## direction at a speed, can fall with gravity, and lives only so long. when it
## strikes something it deals damage to that thing's health, can make a sound and
## a flash, and can pass through or vanish on the hit. a shooter, a spawner or a
## signal can launch it, so a gun, a turret and a rain of meteors are all built
## from this one piece. nothing is preset; the speed, the damage and the way it
## flies are set by hand.
##
## like the rest of the studio's logic, a projectile only flies while the play
## tool says a map is live, so editing a map never sets shots flying.
@tool
extends Node3D
class_name WSKitProjectile

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can launch it.
const GROUP := "ws_behavior"
## how far gravity pulls, in metres per second squared, before scaling.
const GRAVITY := 9.8

## how fast the shot flies, in metres per second.
@export var speed := 20.0:
	set(value):
		speed = maxf(value, 0.0)
## the world direction the shot flies in.
@export var direction := Vector3(0.0, 0.0, -1.0):
	set(value):
		direction = value
## how strongly gravity bends the shot's path. zero flies dead straight.
@export var gravity_scale := 0.0:
	set(value):
		gravity_scale = maxf(value, 0.0)
## how many seconds the shot lives before it fizzles. zero lives forever.
@export var lifetime := 5.0:
	set(value):
		lifetime = maxf(value, 0.0)
## the damage the shot deals when it strikes something.
@export var damage := 10.0:
	set(value):
		damage = maxf(value, 0.0)
## only bodies in this group are struck. empty strikes anything with health.
@export var hit_group := "":
	set(value):
		hit_group = value
## whether the shot keeps flying after a hit instead of vanishing.
@export var piercing := false:
	set(value):
		piercing = value
## a signal broadcast when the shot strikes something.
@export var impact_signal := "":
	set(value):
		impact_signal = value
## a sound played when the shot strikes something.
@export_file("*.ogg", "*.wav", "*.mp3") var impact_sound := "":
	set(value):
		impact_sound = value
## the signal that launches the shot, empty to launch on its own.
@export var launch_signal := "":
	set(value):
		launch_signal = value
## whether the shot launches the moment a map goes live.
@export var auto_launch := true:
	set(value):
		auto_launch = value
## seconds the shot ignores strikes after launch, so it does not hit its own gun.
@export var arm_delay := 0.05:
	set(value):
		arm_delay = maxf(value, 0.0)
## how big the shot's strike zone is, in metres.
@export var size := 0.25:
	set(value):
		size = maxf(value, 0.05)
## the colour of the shot's orb.
@export var color := Color(1.0, 0.8, 0.3, 1.0):
	set(value):
		color = value
		_refresh_orb()

var _velocity := Vector3.ZERO
var _age := 0.0
var _armed_for := 0.0
var _launched := false
var _area: Area3D
var _orb: MeshInstance3D
var _hit_bodies: Array = []


func _ready() -> void:
	add_to_group(GROUP)
	_refresh_orb()
	_build_zone()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if not _launched:
		if auto_launch and launch_signal.is_empty():
			launch()
		else:
			return
	_fly(delta)


## called by the signal bus; a matching signal launches the shot.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if launch_signal.is_empty() or signal_name != launch_signal:
		return
	launch()


## true once the shot is flying.
func is_flying() -> bool:
	return _launched


## starts the shot flying in its direction. safe to call more than once.
func launch() -> void:
	if _launched:
		return
	_launched = true
	if direction.length_squared() > 0.0:
		_velocity = direction.normalized() * speed
	else:
		_velocity = Vector3.ZERO
	_armed_for = arm_delay


## moves the shot, bends it with gravity, and retires it when its life runs out.
func _fly(delta: float) -> void:
	_age += delta
	if _armed_for > 0.0:
		_armed_for -= delta
	if lifetime > 0.0 and _age >= lifetime:
		_retire()
		return
	_velocity += Vector3(0.0, -GRAVITY * gravity_scale, 0.0) * delta
	global_position += _velocity * delta


## called when the shot's strike zone overlaps a body.
func _on_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or not Engine.has_meta(LIVE_KEY):
		return
	if not _launched or _armed_for > 0.0:
		return
	if body == null or body == self:
		return
	if _hit_bodies.has(body.get_instance_id()):
		return
	if not hit_group.is_empty() and not body.is_in_group(hit_group):
		return
	_strike(body)
	if not piercing:
		_retire()


## deals the shot's damage to a struck body and announces the hit.
func _strike(body: Node3D) -> void:
	_hit_bodies.append(body.get_instance_id())
	var health := _find_health(body)
	if health != null and damage > 0.0:
		health.take_damage(damage)
	if not impact_signal.is_empty():
		_broadcast(impact_signal)
	_play_impact_sound()


## finds the health component on a struck body, or on one of its children.
func _find_health(body: Node) -> WSKitHealth:
	if body is WSKitHealth:
		return body as WSKitHealth
	for child in body.get_children(true):
		if child is WSKitHealth:
			return child as WSKitHealth
	return null


## removes the shot from the world.
func _retire() -> void:
	set_process(false)
	if not Engine.is_editor_hint():
		queue_free()


## draws the small glowing orb that marks the shot.
func _refresh_orb() -> void:
	if not is_inside_tree():
		return
	if _orb != null and is_instance_valid(_orb):
		_orb.queue_free()
	_orb = null
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	_orb = MeshInstance3D.new()
	_orb.name = "ProjectileOrb"
	_orb.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.2
	_orb.material_override = material
	_orb.set_meta("ws_projectile_generated", true)
	add_child(_orb, false, Node.INTERNAL_MODE_BACK)


## builds the zone that notices what the shot strikes.
func _build_zone() -> void:
	if not is_inside_tree():
		return
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = Area3D.new()
	_area.name = "StrikeZone"
	_area.set_meta("ws_projectile_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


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


## plays the impact sound, if one was chosen and loaded.
func _play_impact_sound() -> void:
	if impact_sound.is_empty():
		return
	var stream := _load_stream(impact_sound)
	if stream == null:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "ImpactSound"
	player.stream = stream
	player.global_position = global_position
	player.unit_size = 10.0
	player.finished.connect(player.queue_free)
	scene.add_child(player)
	player.play()


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)