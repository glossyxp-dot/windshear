# WindShear — the interface is built from wired-up pieces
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
## a game's interface is not a separate system: it is pieces wired into the same
## logic backbone as everything else. these checks prove a UI element really
## becomes an on-screen control, a label really reads the shared game state, a
## element really shows only when its variable says so, and a button really
## fires a signal a behavior listens for. menus, HUDs and save screens are all
## built from this one mechanism.
extends "res://tests/ws_test.gd"

## the interface piece.
const UIElement := preload("res://world/kit/ws_kit_ui_element.gd")
## the runtime that draws the interface.
const UIRoot := preload("res://world/kit/ws_kit_ui_root.gd")
## the logic entity a button can wake.
const Behavior := preload("res://world/kit/ws_kit_behavior.gd")


func suite_name() -> String:
	return "the interface is built from wired-up pieces"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_element_is_neutral()
	_test_the_kind_and_align_names_line_up()
	_test_display_and_visibility_read_the_state()
	_test_the_root_builds_and_wires_the_interface(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a brand new element is a visible label with neutral numbers.
func _test_a_new_element_is_neutral() -> void:
	heading("a new element is neutral")
	var element := UIElement.new()
	same(int(element.kind), int(UIElement.Kind.LABEL),
		"a new element starts as a label")
	ok(element.visible_on_start, "a new element starts visible")
	text(element.signal_out, "", "a new element fires no signal")
	near(element.rect_w, 0.3, 0.001, "a new element has a sensible width")
	element.free()


## the dropdown names match the enum order.
func _test_the_kind_and_align_names_line_up() -> void:
	heading("the kind and align names line up")
	same(UIElement.KIND_NAMES.size(), UIElement.Kind.size(),
		"one name per kind")
	same(UIElement.ALIGN_NAMES.size(), UIElement.Align.size(),
		"one name per alignment")
	text(str(UIElement.KIND_NAMES[int(UIElement.Kind.BUTTON)]), "button",
		"the button kind is named button")


## a label's text and an element's visibility come from the shared state.
func _test_display_and_visibility_read_the_state() -> void:
	heading("display and visibility read the state")
	var element := UIElement.new()
	element.follow_var = "score"
	var state := {"score": 137}
	text(element.display_text(state), "137",
		"a followed variable fills the label")
	element.follow_var = ""
	element.text = "hello"
	text(element.display_text(state), "hello",
		"plain text shows when no variable is followed")
	element.show_when_var = "has_key"
	ok(not element.wants_visible(state),
		"an element stays hidden while its variable is unset")
	state["has_key"] = true
	ok(element.wants_visible(state),
		"an element shows once its variable is true")
	element.visible_on_start = false
	ok(not element.wants_visible(state),
		"an element hidden to begin with stays hidden")
	element.free()


## the root turns elements into controls, keeps them in step with state, and a
## button press reaches a behavior through the signal bus.
func _test_the_root_builds_and_wires_the_interface(scene: Node) -> void:
	heading("the root builds and wires the interface")
	var root_scene := scene.get_tree().current_scene
	if root_scene == null:
		root_scene = scene
	root_scene.set_meta(UIRoot.STATE_KEY, {"score": 42, "has_key": true})

	var score_label := _element(scene, "ScoreLabel")
	score_label.kind = UIElement.Kind.LABEL
	score_label.follow_var = "score"
	var key_label := _element(scene, "KeyLabel")
	key_label.kind = UIElement.Kind.LABEL
	key_label.text = "KEY"
	key_label.show_when_var = "has_key"
	var unlock := _element(scene, "UnlockButton")
	unlock.kind = UIElement.Kind.BUTTON
	unlock.text = "Unlock"
	unlock.signal_out = "unlock"

	var listener := Behavior.new()
	listener.name = "UIListener"
	listener.event = Behavior.Event.SIGNAL
	listener.signal_in = "unlock"
	listener.action = Behavior.Action.SET_VARIABLE
	listener.set_var_name = "unlocked"
	listener.set_var_value = "true"
	listener.set_process(false)
	scene.add_child(listener)

	var root := UIRoot.new()
	root.name = "UITestRoot"
	scene.add_child(root)
	root.set_process(false)
	root._process(1.0)

	var layer := root.get_node_or_null("UIRoot") as CanvasLayer
	ok(layer != null and layer.get_child_count() == 3,
		"the root builds one control per element")
	var controls: Dictionary = root.get("_controls")
	var score_control := controls.get(score_label.get_instance_id()) as Label
	ok(score_control != null and score_control.text == "42",
		"a label shows its variable's value")
	var key_control := controls.get(key_label.get_instance_id()) as Control
	ok(key_control != null and key_control.visible,
		"an element shows while its variable is true")
	var unlock_control := controls.get(unlock.get_instance_id()) as Button
	ok(unlock_control != null, "a button element becomes a button control")
	if unlock_control != null:
		unlock_control.pressed.emit()
	var state: Dictionary = root_scene.get_meta(UIRoot.STATE_KEY)
	ok(bool(state.get("unlocked", false)),
		"a button press fires a signal a behavior hears")

	root.free()
	listener.free()
	score_label.free()
	key_label.free()
	unlock.free()
	root_scene.remove_meta(UIRoot.STATE_KEY)


## adds a UI element to the scene.
func _element(scene: Node, node_name: String) -> UIElement:
	var element := UIElement.new()
	element.name = node_name
	scene.add_child(element)
	return element
