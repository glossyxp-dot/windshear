# WindShear — a sound or a music track an object or event can play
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
## an audio node is a sound or a music track. it plays on its own when the map
## starts, when a named signal arrives, or both. a sound is placed in the world
## and heard from where it sits; music plays everywhere at once. volume, pitch
## and looping are all yours to set. nothing is preset; the file and the way it
## plays are chosen by hand.
##
## like the rest of the studio's logic, an audio node only sounds while the play
## tool says a map is live, so editing a map never starts music.
@tool
extends Node3D
class_name WSKitAudio

## how a sound is heard.
enum Kind {
	SOUND,
	MUSIC,
}

## the kind names in enum order, for dropdowns.
const KIND_NAMES := ["sound", "music"]
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences and behaviors share, so a signal can start a sound.
const GROUP := "ws_behavior"

## whether this is a placed sound or global music.
@export var kind: Kind = Kind.SOUND:
	set(value):
		kind = value
		_refresh()
## an audio file: .ogg, .wav or .mp3.
@export_file("*.ogg", "*.wav", "*.mp3") var stream_path := "":
	set(value):
		stream_path = value
		_refresh()
## how loud it is, in decibels.
@export_range(-60.0, 12.0, 0.5) var volume_db := 0.0:
	set(value):
		volume_db = value
		_apply_volume()
## the playback pitch, 1 is normal.
@export_range(0.1, 4.0, 0.05) var pitch := 1.0:
	set(value):
		pitch = clampf(value, 0.1, 4.0)
		_apply_pitch()
## whether it starts again whenever it ends.
@export var loop := false:
	set(value):
		loop = value
		_apply_loop()
## whether it plays as soon as the map is live.
@export var autoplay := false:
	set(value):
		autoplay = value
		_refresh()
## a signal that makes it play, empty for none.
@export var trigger_signal := "":
	set(value):
		trigger_signal = value
		_refresh()
## how far a sound can be heard, in metres.
@export var max_distance := 60.0:
	set(value):
		max_distance = maxf(value, 1.0)
		_refresh()

## the playback node: an AudioStreamPlayer for music, an AudioStreamPlayer3D for
## a placed sound. they share no common base, so it is held as a node and cast.
var _player: Node
## the loaded sound, kept apart from the player so readiness does not depend on
## the player's concrete type.
var _stream: AudioStream
var _started := false


func _ready() -> void:
	add_to_group(GROUP)
	_refresh()
	set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if autoplay and not _started:
		_started = true
		play()


## called by the signal bus; a matching signal makes the node play.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger_signal.is_empty() or signal_name != trigger_signal:
		return
	play()


## starts playback. true when a stream was ready to play.
func play() -> bool:
	if _stream == null or _player == null:
		return false
	if _player is AudioStreamPlayer:
		(_player as AudioStreamPlayer).play()
	elif _player is AudioStreamPlayer3D:
		(_player as AudioStreamPlayer3D).play()
	return true


## stops playback.
func stop() -> void:
	if _player is AudioStreamPlayer:
		(_player as AudioStreamPlayer).stop()
	elif _player is AudioStreamPlayer3D:
		(_player as AudioStreamPlayer3D).stop()


## true when the node has a stream loaded and can play.
func is_ready() -> bool:
	return _stream != null and _player != null


## rebuilds the player and loads the chosen file when settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_player()
	if stream_path.is_empty():
		return
	var stream := _load_stream(stream_path)
	if stream == null:
		return
	_stream = stream
	if kind == Kind.MUSIC:
		_player = AudioStreamPlayer.new()
	else:
		var spatial := AudioStreamPlayer3D.new()
		spatial.max_distance = max_distance
		spatial.unit_size = 30.0
		_player = spatial
	_player.name = "Audio"
	_player.stream = stream
	_player.set_meta("ws_audio_generated", true)
	add_child(_player, false, Node.INTERNAL_MODE_BACK)
	_apply_volume()
	_apply_pitch()
	_apply_loop()


## loads an audio file, imported or raw, as a stream.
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


## removes the generated player and the stream it held.
func _clear_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.queue_free()
	_player = null
	_stream = null


## writes the volume onto the player.
func _apply_volume() -> void:
	if _player is AudioStreamPlayer:
		(_player as AudioStreamPlayer).volume_db = volume_db
	elif _player is AudioStreamPlayer3D:
		(_player as AudioStreamPlayer3D).volume_db = volume_db


## writes the pitch onto the player.
func _apply_pitch() -> void:
	if _player is AudioStreamPlayer:
		(_player as AudioStreamPlayer).pitch_scale = pitch
	elif _player is AudioStreamPlayer3D:
		(_player as AudioStreamPlayer3D).pitch_scale = pitch


## writes the loop flag onto the loaded stream.
func _apply_loop() -> void:
	if _stream is AudioStreamWAV:
		var wav := _stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop \
				else AudioStreamWAV.LOOP_DISABLED
	elif _stream is AudioStreamOggVorbis:
		(_stream as AudioStreamOggVorbis).looping = loop
	elif _stream is AudioStreamMP3:
		(_stream as AudioStreamMP3).loop = loop
