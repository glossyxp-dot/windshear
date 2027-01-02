# WindShear — a cutscene or event written as a short timeline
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
## a sequence plays a cutscene or an event: a short timeline the designer writes
## by hand, one step per line. it can wait, move a node, show or hide it, set a
## game variable, or fire a signal into the same bus the behaviors and UI listen
## on. a sequence starts on its own, when a named signal arrives, or when
## something walks into it, so an event can be timed, wired, or triggered by the
## player. nothing is preset; the timeline is written from scratch.
##
## the lines are plain text:
## [code]wait 1.5
## move Door 0,3,0
## show KeyIcon
## set has_key true
## signal door_open[/code]
@tool
extends Node3D
class_name WSKitSequence

## what starts a sequence.
enum Trigger {
	START,
	SIGNAL,
	TOUCH,
}

## the trigger names in enum order, for dropdowns.
const TRIGGER_NAMES := ["start", "signal", "touch"]
## the world metadata key the shared game state lives under.
const STATE_KEY := "ws_game_state"
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences and behaviors share, so a signal step reaches them all.
const GROUP := "ws_behavior"

## the timeline, one step per line. see the class docs for the line format.
@export_multiline var timeline := "":
	set(value):
		timeline = value
		_parse()
## what starts the sequence.
@export var trigger: Trigger = Trigger.START:
	set(value):
		trigger = value
		_refresh()
## the signal that starts a sequence whose trigger is signal.
@export var signal_in := "":
	set(value):
		signal_in = value
		_refresh()
## how far the touch trigger reaches, in metres.
@export var touch_size := 2.0:
	set(value):
		touch_size = maxf(value, 0.1)
		_refresh()
## whether the timeline plays again once it reaches the end.
@export var loop := false:
	set(value):
		loop = value

var _steps: Array = []
var _index := 0
var _elapsed := 0.0
var _running := false
var _started := false
var _area: Area3D
var _touched := false


func _ready() -> void:
	add_to_group(GROUP)
	_parse()
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger == Trigger.TOUCH and _touched:
		_touched = false
		_start()
	if trigger == Trigger.START and not _started:
		_started = true
		_start()
	if _running:
		_tick(delta)


## called by the signal bus; a signal-triggered sequence starts on its name.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger != Trigger.SIGNAL or signal_in.is_empty():
		return
	if signal_name == signal_in:
		_start()


## begins playing the timeline from the top.
func _start() -> void:
	_parse()
	if _steps.is_empty():
		return
	_index = 0
	_elapsed = 0.0
	_running = true


## restarts a looping timeline.
func _restart() -> void:
	_index = 0
	_elapsed = 0.0


## advances the timeline, running steps until it must wait or it ends.
func _tick(delta: float) -> void:
	var guard := 0
	while _index < _steps.size() and guard < 256:
		guard += 1
		var step: Dictionary = _steps[_index]
		var duration := float(step.get("duration", 0.0))
		if duration > 0.0:
			_elapsed += delta
			if _elapsed < duration:
				return
			_elapsed = 0.0
			_index += 1
			delta = 0.0
		else:
			_execute(step)
			_index += 1
	if _index >= _steps.size():
		if loop:
			_restart()
		else:
			_running = false


## runs one step of the timeline.
func _execute(step: Dictionary) -> void:
	var kind := str(step.get("kind", ""))
	match kind:
		"move":
			var target := _resolve(str(step.get("target", ""))) as Node3D
			if target != null:
				target.global_position = step.get("value")
		"show":
			var show_target := _resolve(str(step.get("target", "")))
			if show_target != null:
				show_target.visible = true
		"hide":
			var hide_target := _resolve(str(step.get("target", "")))
			if hide_target != null:
				hide_target.visible = false
		"signal":
			_broadcast(str(step.get("value", "")))
		"set":
			if not str(step.get("target", "")).is_empty():
				_state()[str(step.get("target", ""))] = _parse_value(
					str(step.get("value", "")))
		_:
			pass


## turns the script text into a list of steps.
func _parse() -> void:
	_steps.clear()
	for raw_line in timeline.split("\n"):
		var line := str(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var step := _parse_line(line)
		if not step.is_empty():
			_steps.append(step)


## turns one line of the timeline into a step dictionary.
func _parse_line(line: String) -> Dictionary:
	var parts := line.split(" ", false)
	var kind := str(parts[0]).to_lower()
	match kind:
		"wait":
			if parts.size() >= 2 and parts[1].is_valid_float():
				return {"kind": "wait", "duration": float(parts[1])}
		"move":
			if parts.size() >= 3:
				var value: Variant = _parse_vector(parts, 2)
				if value != null:
					return {"kind": "move", "target": parts[1], "value": value}
		"show", "hide":
			if parts.size() >= 2:
				return {"kind": kind, "target": parts[1]}
		"signal":
			if parts.size() >= 2:
				return {"kind": "signal", "value": parts[1]}
		"set":
			if parts.size() >= 3:
				return {"kind": "set", "target": parts[1],
					"value": " ".join(parts.slice(2))}
	return {}


## reads a vector from the parts starting at index, as "x,y,z" or "x y z".
func _parse_vector(parts: Array, index: int) -> Variant:
	if index >= parts.size():
		return null
	var first := str(parts[index])
	if first.contains(","):
		var pieces := first.split(",", false)
		if pieces.size() >= 3 and pieces[0].is_valid_float() \
				and pieces[1].is_valid_float() and pieces[2].is_valid_float():
			return Vector3(float(pieces[0]), float(pieces[1]), float(pieces[2]))
		return null
	if index + 2 < parts.size() and parts[index + 1].is_valid_float() \
			and parts[index + 2].is_valid_float():
		return Vector3(float(parts[index]), float(parts[index + 1]),
			float(parts[index + 2]))
	return null


## turns typed text into a value a variable stores.
func _parse_value(raw: String) -> Variant:
	var text := raw.strip_edges()
	if text.is_valid_int():
		return int(text)
	if text.is_valid_float():
		return float(text)
	if text.to_lower() == "true":
		return true
	if text.to_lower() == "false":
		return false
	return text


## finds a node by name under the current scene.
func _resolve(target: String) -> Node:
	if target.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.find_child(target, true, false)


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
	if signal_name.is_empty():
		return
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)


## rebuilds the touch trigger volume when the trigger or size changes.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if trigger != Trigger.TOUCH or Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "TouchTrigger"
	_area.set_meta("ws_sequence_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = touch_size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated touch volume.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## marks a touch when a physics body enters the volume.
func _on_body_entered(_body: Node3D) -> void:
	_touched = true
