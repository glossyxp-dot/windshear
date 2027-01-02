# WindShear — audio is a sound or a music track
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
## an audio node is a sound or a music track. these checks prove the file really
## loads into a player, a placed sound uses a 3D player and music a plain one,
## volume pitch and loop are written through, and a node with no file stays
## silent. the sound is generated here as a real WAV, so loading is exercised
## for real, not stubbed.
extends "res://tests/ws_test.gd"

## the audio entity.
const Audio := preload("res://world/kit/ws_kit_audio.gd")
## where the fixture WAV is written.
const FIXTURE_WAV := "user://audio_fixture.wav"


func suite_name() -> String:
	return "audio is a sound or a music track"


func run_with_scene(scene: Node) -> void:
	_parent = scene
	_write_fixture_wav()
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_audio_node_is_silent()
	_test_the_kind_names_line_up()
	_test_a_sound_uses_a_3D_player_and_is_ready()
	_test_music_uses_a_plain_player()
	_test_volume_pitch_and_loop_are_applied()
	_test_a_missing_file_stays_unready()
	Engine.remove_meta("ws_behaviors_live")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_WAV))


## a brand new audio node has no file and plays nothing.
func _test_a_new_audio_node_is_silent() -> void:
	heading("a new audio node is silent")
	var audio := Audio.new()
	same(int(audio.kind), int(Audio.Kind.SOUND),
		"a new audio node is a placed sound")
	text(audio.stream_path, "", "a new audio node has no file")
	ok(not audio.is_ready(), "a new audio node is not ready to play")
	audio.free()


## the dropdown names match the enum order.
func _test_the_kind_names_line_up() -> void:
	heading("the kind names line up")
	same(Audio.KIND_NAMES.size(), Audio.Kind.size(), "one name per kind")
	text(str(Audio.KIND_NAMES[int(Audio.Kind.MUSIC)]), "music",
		"the music kind is named music")


## a sound with a real file builds a 3D player and can play.
func _test_a_sound_uses_a_3D_player_and_is_ready() -> void:
	heading("a sound uses a 3D player")
	var audio := Audio.new()
	add_to_scene(audio)
	audio.kind = Audio.Kind.SOUND
	audio.stream_path = FIXTURE_WAV
	ok(audio.is_ready(), "a sound with a file is ready to play")
	var player: Node = audio.get("_player")
	ok(player is AudioStreamPlayer3D,
		"a placed sound uses a 3D player")
	ok(audio.play(), "a ready sound reports that it played")
	audio.free()


## music with a real file builds a plain, non-positional player.
func _test_music_uses_a_plain_player() -> void:
	heading("music uses a plain player")
	var audio := Audio.new()
	add_to_scene(audio)
	audio.kind = Audio.Kind.MUSIC
	audio.stream_path = FIXTURE_WAV
	ok(audio.is_ready(), "music with a file is ready to play")
	var player: Node = audio.get("_player")
	ok(player is AudioStreamPlayer and not (player is AudioStreamPlayer3D),
		"music uses a plain player")
	audio.free()


## volume, pitch and loop are written onto the player and its stream.
func _test_volume_pitch_and_loop_are_applied() -> void:
	heading("volume pitch and loop are applied")
	var audio := Audio.new()
	add_to_scene(audio)
	audio.kind = Audio.Kind.MUSIC
	audio.stream_path = FIXTURE_WAV
	audio.volume_db = -12.5
	audio.pitch = 1.5
	audio.loop = true
	var player := audio.get("_player") as AudioStreamPlayer
	near(player.volume_db, -12.5, 0.001, "the volume is applied")
	near(player.pitch_scale, 1.5, 0.001, "the pitch is applied")
	ok(player.stream is AudioStreamWAV
		and (player.stream as AudioStreamWAV).loop_mode
		== AudioStreamWAV.LOOP_FORWARD,
		"the loop flag reaches the stream")
	audio.free()


## an audio node whose file cannot be read stays unready and never crashes.
func _test_a_missing_file_stays_unready() -> void:
	heading("a missing file stays unready")
	var audio := Audio.new()
	add_to_scene(audio)
	audio.stream_path = "res://no/such/sound.wav"
	ok(not audio.is_ready(), "a missing file leaves the node unready")
	ok(not audio.play(), "an unready node does not claim to play")
	audio.free()


## the shared scene the fixture audio nodes are added to.
var _parent: Node

func add_to_scene(audio: Audio) -> void:
	_parent.add_child(audio)


## writes a small, valid mono 16-bit WAV so stream loading is real.
func _write_fixture_wav() -> void:
	var sample_rate := 8000
	var sample_count := 64
	var data_size := sample_count * 2
	var bytes := PackedByteArray()
	bytes.append_array("RIFF".to_ascii_buffer())
	bytes.append_array(_u32(36 + data_size))
	bytes.append_array("WAVE".to_ascii_buffer())
	bytes.append_array("fmt ".to_ascii_buffer())
	bytes.append_array(_u32(16))
	bytes.append_array(_u16(1))
	bytes.append_array(_u16(1))
	bytes.append_array(_u32(sample_rate))
	bytes.append_array(_u32(sample_rate * 2))
	bytes.append_array(_u16(2))
	bytes.append_array(_u16(16))
	bytes.append_array("data".to_ascii_buffer())
	bytes.append_array(_u32(data_size))
	for _i in sample_count:
		bytes.append_array(_u16(0))
	var file := FileAccess.open(FIXTURE_WAV, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


## a little-endian 16-bit value.
func _u16(value: int) -> PackedByteArray:
	return PackedByteArray([value & 0xFF, (value >> 8) & 0xFF])


## a little-endian 32-bit value.
func _u32(value: int) -> PackedByteArray:
	return PackedByteArray([value & 0xFF, (value >> 8) & 0xFF,
		(value >> 16) & 0xFF, (value >> 24) & 0xFF])
