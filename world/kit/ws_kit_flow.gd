# WindShear — the director that keeps track of what phase the game is in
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
## a flow director keeps track of what phase the game is in: menu, playing,
## won, lost, or any phases you invent. you write your own mapping from named
## signals to phases, one per line, and whenever a matching signal arrives the
## director moves to that phase. it writes the current phase into the shared
## game state, so a label can follow it and show the phase on screen, and it
## broadcasts a signal on every change, so music, UI and logic can all react.
## menu to playing to win or lose to restart is all built from this one piece.
## nothing is preset; the phases and the mapping are written by hand.
##
## the mapping lines look like this:
## [code]start_game=playing
## win=won
## lose=lost
## restart=menu[/code]
##
## like the rest of the studio's logic, a director only runs while the play tool
## says a map is live, so editing a map never changes the phase.
@tool
extends Node3D
class_name WSKitFlow

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and pickups share, so signals reach it.
const GROUP := "ws_behavior"
## the world metadata key the shared game state lives under.
const STATE_KEY := "ws_game_state"
## the game-state key the current phase is written to, for labels to follow.
const PHASE_KEY := "game_phase"

## the phase the game begins in.
@export var start_phase := "menu":
	set(value):
		start_phase = value
## the signal-to-phase mapping, one per line, like "start_game=playing".
@export_multiline var transitions := "":
	set(value):
		transitions = value
		_parse()
## whether the director moves to the starting phase the moment a map goes live.
@export var auto_start := false:
	set(value):
		auto_start = value

var _phase := ""
var _mapping: Dictionary = {}
var _started := false


func _ready() -> void:
	add_to_group(GROUP)
	_parse()
	set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if auto_start and not _started:
		_started = true
		set_phase(start_phase)


## called by the signal bus; a matching signal moves the director to its phase.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	var target: Variant = _mapping.get(signal_name)
	if target == null:
		return
	set_phase(str(target))


## the phase the game is in right now.
func current_phase() -> String:
	return _phase


## moves the game to a phase, records it in the shared state and announces it.
func set_phase(phase_name: String) -> void:
	if phase_name.is_empty() or phase_name == _phase:
		return
	_phase = phase_name
	_state()[PHASE_KEY] = phase_name
	_broadcast("phase_changed")
	_broadcast("phase_" + phase_name)


## turns the mapping text into a signal-to-phase dictionary.
func _parse() -> void:
	_mapping.clear()
	for raw_line in transitions.split("\n"):
		var line := str(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var pieces := line.split("=", false)
		if pieces.size() >= 2:
			var signal_name := str(pieces[0]).strip_edges()
			var phase_name := str(pieces[1]).strip_edges()
			if not signal_name.is_empty() and not phase_name.is_empty():
				_mapping[signal_name] = phase_name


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


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)