# WindShear — behaviors make the map react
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
## a behavior is a from-scratch logic entity: an event, an action and a signal
## name. these checks prove the four events fire, that signals wire one behavior
## to another, and that nothing runs unless the play tool says a map is live.
## the gate is what keeps the map editor and the shipped game untouched.
extends "res://tests/ws_test.gd"

## the behavior entity.
const Behavior := preload("res://world/kit/ws_kit_behavior.gd")
## the save and load helper.
const GameSave := preload("res://world/kit/ws_game_save.gd")
## where the fixture save file is written.
const FIXTURE_SAVE := "user://behavior_fixture_save.json"


func suite_name() -> String:
	return "behaviors make the map react"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_behavior_is_blank()
	_test_the_event_and_action_names()
	_test_the_gate_holds_when_no_map_is_live(scene)
	_test_a_timer_fires_after_its_interval(scene)
	_test_a_signal_wires_two_behaviors(scene)
	_test_touch_fires_when_a_body_enters(scene)
	_test_move_to_moves_a_target(scene)
	_test_a_condition_gates_a_behavior(scene)
	_test_set_variable_writes_the_shared_state(scene)
	_test_the_game_state_is_shared_across_behaviors(scene)
	_test_save_and_load_round_trip()
	_test_save_and_load_game_actions(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new behavior is enabled, on a timer, and does nothing yet.
func _test_a_new_behavior_is_blank() -> void:
	heading("a new behavior starts from scratch")
	var behavior := Behavior.new()
	ok(behavior.enabled, "a new behavior is enabled")
	same(int(behavior.event), int(Behavior.Event.TIMER),
		"a new behavior starts on the timer event")
	same(int(behavior.action), int(Behavior.Action.NONE),
		"a new behavior starts with no action")
	text(behavior.signal_in, "", "a new behavior listens for no signal")
	text(behavior.signal_out, "", "a new behavior fires no signal")
	behavior.free()


## the dropdown names line up with the enum order.
func _test_the_event_and_action_names() -> void:
	heading("the event and action names line up")
	same(Behavior.EVENT_NAMES.size(), Behavior.Event.size(),
		"there is one name per event")
	same(Behavior.ACTION_NAMES.size(), Behavior.Action.size(),
		"there is one name per action")
	text(str(Behavior.EVENT_NAMES[int(Behavior.Event.SIGNAL)]), "signal",
		"the signal event is named signal")
	text(str(Behavior.ACTION_NAMES[int(Behavior.Action.MOVE_TO)]), "move to",
		"the move action is named move to")


## with no live map the behavior never acts, even past its interval.
func _test_the_gate_holds_when_no_map_is_live(scene: Node) -> void:
	heading("the gate holds when no map is live")
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	var target := Node3D.new()
	target.name = "GateTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "GateBehavior")
	behavior.event = Behavior.Event.TIMER
	behavior.interval = 0.1
	behavior.action = Behavior.Action.HIDE
	behavior.target = "GateTarget"
	behavior._process(5.0)
	ok(target.visible, "a behavior does nothing while no map is live")
	target.free()
	behavior.free()
	Engine.set_meta("ws_behaviors_live", true)


## a timer waits one interval, then fires and keeps repeating.
func _test_a_timer_fires_after_its_interval(scene: Node) -> void:
	heading("a timer fires after its interval")
	var target := Node3D.new()
	target.name = "TimerTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "TimerBehavior")
	behavior.event = Behavior.Event.TIMER
	behavior.interval = 0.5
	behavior.action = Behavior.Action.HIDE
	behavior.target = "TimerTarget"
	behavior._process(0.4)
	ok(target.visible, "a timer does not fire before its interval")
	behavior._process(0.2)
	ok(not target.visible, "a timer fires once its interval passes")
	target.free()
	behavior.free()


## one behavior's signal reaches another, which acts on it.
func _test_a_signal_wires_two_behaviors(scene: Node) -> void:
	heading("a signal wires two behaviors")
	var target := Node3D.new()
	target.name = "SignalTarget"
	scene.add_child(target)
	var emitter := _spawn(scene, "SignalEmitter")
	emitter.event = Behavior.Event.START
	emitter.signal_out = "ping"
	var listener := _spawn(scene, "SignalListener")
	listener.event = Behavior.Event.SIGNAL
	listener.signal_in = "ping"
	listener.action = Behavior.Action.HIDE
	listener.target = "SignalTarget"
	emitter._process(0.0)
	ok(not target.visible, "the emitter's signal hides the listener's target")
	target.free()
	emitter.free()
	listener.free()


## a touch volume fires when a physics body enters it.
func _test_touch_fires_when_a_body_enters(scene: Node) -> void:
	heading("touch fires when a body enters")
	var target := Node3D.new()
	target.name = "TouchTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "TouchBehavior")
	behavior.event = Behavior.Event.TOUCH
	behavior.action = Behavior.Action.HIDE
	behavior.target = "TouchTarget"
	behavior._process(0.0)
	ok(target.visible, "touch does nothing before a body enters")
	var body := Node3D.new()
	scene.add_child(body)
	behavior._on_body_entered(body)
	behavior._process(0.0)
	ok(not target.visible, "touch fires when a body enters the volume")
	body.free()
	target.free()
	behavior.free()


## a move-to action sends its target to the chosen place.
func _test_move_to_moves_a_target(scene: Node) -> void:
	heading("move to moves a target")
	var target := Node3D.new()
	target.name = "MoveTarget"
	scene.add_child(target)
	var behavior := _spawn(scene, "MoveBehavior")
	behavior.event = Behavior.Event.START
	behavior.action = Behavior.Action.MOVE_TO
	behavior.target = "MoveTarget"
	behavior.move_to = Vector3(5.0, 0.0, 0.0)
	behavior._process(0.0)
	ok(target.global_position.is_equal_approx(Vector3(5.0, 0.0, 0.0)),
		"move to sends the target to the chosen place")
	target.free()
	behavior.free()


## a behavior whose condition does not match stays completely silent.
func _test_a_condition_gates_a_behavior(scene: Node) -> void:
	heading("a condition gates a behavior")
	_reset_state(scene)
	var target := Node3D.new()
	target.name = "CondTarget"
	scene.add_child(target)
	_game_state(scene)["has_key"] = "shut"
	var blocked := _spawn(scene, "BlockedBehavior")
	blocked.event = Behavior.Event.START
	blocked.condition_var = "has_key"
	blocked.condition_op = Behavior.Op.EQUALS
	blocked.condition_value = "open"
	blocked.action = Behavior.Action.HIDE
	blocked.target = "CondTarget"
	blocked._process(0.0)
	ok(target.visible, "a behavior whose condition fails stays silent")
	_game_state(scene)["has_key"] = "open"
	var allowed := _spawn(scene, "AllowedBehavior")
	allowed.event = Behavior.Event.START
	allowed.condition_var = "has_key"
	allowed.condition_op = Behavior.Op.EQUALS
	allowed.condition_value = "open"
	allowed.action = Behavior.Action.HIDE
	allowed.target = "CondTarget"
	allowed._process(0.0)
	ok(not target.visible, "a behavior whose condition matches fires")
	target.free()
	blocked.free()
	allowed.free()


## a set-variable action writes a typed value into the shared state.
func _test_set_variable_writes_the_shared_state(scene: Node) -> void:
	heading("set variable writes the shared state")
	_reset_state(scene)
	var behavior := _spawn(scene, "SetterBehavior")
	behavior.event = Behavior.Event.START
	behavior.action = Behavior.Action.SET_VARIABLE
	behavior.set_var_name = "score"
	behavior.set_var_value = "250"
	behavior._process(0.0)
	var state := _game_state(scene)
	ok(state.has("score"), "the variable is written")
	same(int(state.get("score")), 250, "the value is stored as a number")


## one behavior's variable becomes another behavior's condition, via a signal.
func _test_the_game_state_is_shared_across_behaviors(scene: Node) -> void:
	heading("the game state is shared across behaviors")
	_reset_state(scene)
	var target := Node3D.new()
	target.name = "SharedTarget"
	scene.add_child(target)
	var writer := _spawn(scene, "SharedWriter")
	writer.event = Behavior.Event.START
	writer.action = Behavior.Action.SET_VARIABLE
	writer.set_var_name = "door"
	writer.set_var_value = "true"
	writer.signal_out = "unlock"
	var reader := _spawn(scene, "SharedReader")
	reader.event = Behavior.Event.SIGNAL
	reader.signal_in = "unlock"
	reader.condition_var = "door"
	reader.condition_op = Behavior.Op.EQUALS
	reader.condition_value = "true"
	reader.action = Behavior.Action.HIDE
	reader.target = "SharedTarget"
	writer._process(0.0)
	ok(not target.visible, "one behavior's variable is another behavior's condition")
	target.free()
	writer.free()
	reader.free()


## a save-game action writes the state and a load-game action reads it back.
func _test_save_and_load_game_actions(scene: Node) -> void:
	heading("save and load game actions")
	var path := "user://behavior_save_fixture.json"
	_reset_state(scene)
	_game_state(scene)["coins"] = 99
	var saver := _spawn(scene, "SaverBehavior")
	saver.event = Behavior.Event.START
	saver.action = Behavior.Action.SAVE_GAME
	saver.save_file = path
	saver._process(0.0)
	ok(FileAccess.file_exists(ProjectSettings.globalize_path(path)),
		"a save-game action writes its file")
	_reset_state(scene)
	var loader := _spawn(scene, "LoaderBehavior")
	loader.event = Behavior.Event.START
	loader.action = Behavior.Action.LOAD_GAME
	loader.save_file = path
	loader._process(0.0)
	same(int(_game_state(scene).get("coins", 0)), 99,
		"a load-game action restores the saved state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## a saved state loads back with its values and types intact.
func _test_save_and_load_round_trip() -> void:
	heading("save and load round trip")
	var state := {"score": 10, "has_key": true, "level": "cavern"}
	ok(GameSave.save_to_file(FIXTURE_SAVE, state), "a save writes its file")
	var loaded := GameSave.load_state_from_file(FIXTURE_SAVE)
	same(int(loaded.get("score")), 10, "the score survives the file")
	ok(bool(loaded.get("has_key")), "the flag survives the file")
	text(str(loaded.get("level")), "cavern", "the text survives the file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_SAVE))


## empties the shared game state so each logic test starts clean.
func _reset_state(scene: Node) -> void:
	var root := scene.get_tree().current_scene
	if root == null:
		root = scene
	root.set_meta(Behavior.STATE_KEY, {})


## the shared game-state dictionary the behaviors read and write.
func _game_state(scene: Node) -> Dictionary:
	var root := scene.get_tree().current_scene
	if root == null:
		root = scene
	var existing: Variant = root.get_meta(Behavior.STATE_KEY)
	if existing is Dictionary:
		return existing as Dictionary
	var fresh := {}
	root.set_meta(Behavior.STATE_KEY, fresh)
	return fresh


## adds a behavior to the scene and takes its automatic processing over by hand.
func _spawn(scene: Node, node_name: String) -> Behavior:
	var behavior := Behavior.new()
	behavior.name = node_name
	scene.add_child(behavior)
	behavior.set_process(false)
	return behavior
