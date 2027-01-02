# WindShear — a thing you walk over and collect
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
## a pickup is a collectible. when the right thing walks into it, it hands over
## a gift: it adds to or sets a game variable, fires a signal, plays a sound, and
## vanishes. it can come back after a while, so a coin can respawn. a key, a
## coin, a health pack and a quest item are all the same piece, told apart only
## by the variable it gives and the sound it plays. nothing is preset; the gift,
## the sound and whether it returns are set by hand.
##
## like the rest of the studio's logic, a pickup only collects while the play
## tool says a map is live, so editing a map never picks anything up.
@tool
extends Node3D
class_name WSKitPickup

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so signals reach them.
const GROUP := "ws_behavior"
## the world metadata key the shared game state lives under.
const STATE_KEY := "ws_game_state"
## how the gift changes the variable: add to it, or set it.
const MODE_NAMES := ["add", "set"]

## the game variable the pickup gives.
@export var give_var := "coins":
	set(value):
		give_var = value
		_refresh()
## how much of the variable it gives.
@export var give_amount := 1.0:
	set(value):
		give_amount = value
		_refresh()
## whether the gift adds to the variable or sets it.
@export var give_mode := 0:
	set(value):
		give_mode = clampi(value, 0, MODE_NAMES.size() - 1)
		_refresh()
## the signal fired when it is collected.
@export var collect_signal := "":
	set(value):
		collect_signal = value
		_refresh()
## a sound played when it is collected.
@export_file("*.ogg", "*.wav", "*.mp3") var sound_path := "":
	set(value):
		sound_path = value
		_refresh()
## whether it comes back after being collected.
@export var respawn := false:
	set(value):
		respawn = value
		_refresh()
## how long before it returns, in seconds.
@export var respawn_time := 5.0:
	set(value):
		respawn_time = maxf(value, 0.1)
		_refresh()
## how far it can be collected from, in metres.
@export var size := 1.0:
	set(value):
		size = maxf(value, 0.1)
		_refresh()
## the group that collects it. empty lets anything collect it.
@export var only_group := "player":
	set(value):
		only_group = value
		_refresh()
## the colour of its orb.
@export var color := Color(1.0, 0.85, 0.3, 1.0):
	set(value):
		color = value
		_refresh()

var _area: Area3D
var _orb: MeshInstance3D
var _audio: AudioStreamPlayer3D
var _collected := false
var _respawn_left := 0.0


func _ready() -> void:
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not _collected or not respawn:
		return
	_respawn_left -= delta
	if _respawn_left <= 0.0:
		_respawn()


## rebuilds the orb, the sound and the collect zone when settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	if Engine.is_editor_hint():
		_build_orb()
		return
	_build_orb()
	_build_audio()
	_build_zone()


## draws the small glowing orb that marks the pickup.
func _build_orb() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = maxf(size, 0.1) * 0.5
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	_orb = MeshInstance3D.new()
	_orb.name = "Orb"
	_orb.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	_orb.material_override = material
	_orb.position = Vector3(0.0, size * 0.5, 0.0)
	_orb.set_meta("ws_pickup_generated", true)
	add_child(_orb, false, Node.INTERNAL_MODE_BACK)


## builds the sound played on collect.
func _build_audio() -> void:
	if sound_path.is_empty():
		return
	var stream := _load_stream(sound_path)
	if stream == null:
		return
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "PickupSound"
	_audio.stream = stream
	_audio.unit_size = 20.0
	_audio.set_meta("ws_pickup_generated", true)
	add_child(_audio, false, Node.INTERNAL_MODE_BACK)


## builds the zone that notices the collector.
func _build_zone() -> void:
	_area = Area3D.new()
	_area.name = "CollectZone"
	_area.set_meta("ws_pickup_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## called when a physics body enters the collect zone.
func _on_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or not Engine.has_meta(LIVE_KEY):
		return
	if _collected:
		return
	if not only_group.is_empty() and (body == null or not body.is_in_group(only_group)):
		return
	_collect()


## hands over the gift, plays the sound, fires the signal and hides.
func _collect() -> void:
	_collected = true
	_give()
	if not collect_signal.is_empty():
		_broadcast(collect_signal)
	if _audio != null:
		_audio.play()
	visible = false
	if _area != null and is_instance_valid(_area):
		_area.set_deferred("monitoring", false)
	if respawn:
		_respawn_left = respawn_time


## applies the gift to the shared game state.
func _give() -> void:
	if give_var.is_empty():
		return
	var state := _state()
	var current := float(state.get(give_var, 0.0))
	if give_mode == 1:
		state[give_var] = give_amount
	else:
		state[give_var] = current + give_amount


## brings the pickup back after a respawn.
func _respawn() -> void:
	_collected = false
	_respawn_left = 0.0
	visible = true
	if _area != null and is_instance_valid(_area):
		_area.set_deferred("monitoring", true)


## the shared game-state dictionary.
func _state() -> Dictionary:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return {}
	var world: Node = tree.current_scene
	var existing: Variant = world.get_meta(STATE_KEY)
	if existing is Dictionary:
		return existing as Dictionary
	var fresh := {}
	world.set_meta(STATE_KEY, fresh)
	return fresh


## loads an audio file as a stream.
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


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)


## removes the generated children.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_pickup_generated", false):
			remove_child(child)
			child.queue_free()
	_area = null
	_orb = null
	_audio = null
