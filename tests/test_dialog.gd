# WindShear — a conversation shown one line at a time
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
## a dialog is a conversation played out one line at a time. these checks prove
## it really speaks: the lines are read with their speakers, the first line
## shows on opening, advancing walks through the rest, the last line closes it
## and announces the end, and a timer can move it along by itself. a shopkeeper,
## a quest giver and a tutorial are all this one piece.
extends "res://tests/ws_test.gd"

## the dialog entity.
const Dialog := preload("res://world/kit/ws_kit_dialog.gd")


func suite_name() -> String:
	return "a conversation shown one line at a time"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_lines_are_read_with_their_speakers()
	_test_opening_shows_the_first_line(scene)
	_test_advancing_walks_through_the_rest(scene)
	_test_the_last_line_closes_it_and_announces_the_end(scene)
	_test_a_timer_moves_it_along(scene)
	_test_a_start_signal_opens_it(scene)
	_test_a_dialog_with_no_lines_stays_closed(scene)
	_test_it_is_silent_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new dialog holds no lines and shows nothing.
func _test_defaults() -> void:
	heading("defaults")
	var dialog := Dialog.new()
	same(dialog.line_count(), 0, "a new dialog has no lines")
	ok(not dialog.is_showing(), "a new dialog is closed")
	text(dialog.current_text(), "", "a new dialog shows nothing")
	dialog.free()


## the lines are parsed, with their speakers, skipping blanks and comments.
func _test_the_lines_are_read_with_their_speakers() -> void:
	heading("the lines are read with their speakers")
	var dialog := Dialog.new()
	dialog.lines_text = "Elder: The tower is sealed.\nonly a key can open it." \
		+ "\n# a comment\n\nBob: Thanks"
	same(dialog.line_count(), 3, "blank lines and comments are skipped")
	dialog.start()
	text(dialog.current_text(), "Elder: The tower is sealed.",
		"a speaker and their words are shown together")
	dialog.advance()
	text(dialog.current_text(), "only a key can open it.",
		"a line without a speaker shows just its words")
	dialog.free()


## opening a dialog shows its first line.
func _test_opening_shows_the_first_line(scene: Node) -> void:
	heading("opening shows the first line")
	var dialog := _spawn(scene, "OpenDialog")
	dialog.lines_text = "one\ntwo\nthree"
	dialog.start()
	ok(dialog.is_showing(), "the dialog is on screen after opening")
	text(dialog.current_text(), "one", "it begins at the first line")
	dialog.free()


## advancing walks the conversation through to the end.
func _test_advancing_walks_through_the_rest(scene: Node) -> void:
	heading("advancing walks through the rest")
	var dialog := _spawn(scene, "WalkDialog")
	dialog.lines_text = "one\ntwo\nthree"
	dialog.start()
	dialog.advance()
	text(dialog.current_text(), "two", "the first advance shows the second line")
	dialog.advance()
	text(dialog.current_text(), "three", "the second advance shows the last line")
	dialog.free()


## reading the last line and advancing closes the dialog and ends it.
func _test_the_last_line_closes_it_and_announces_the_end(scene: Node) -> void:
	heading("the last line closes it and announces the end")
	var dialog := _spawn(scene, "EndDialog")
	dialog.lines_text = "the only line"
	dialog.end_signal = "done"
	var listener := _listener(scene, "done")
	dialog.start()
	dialog.advance()
	ok(not dialog.is_showing(), "the dialog closes after its last line")
	same(listener.count, 1, "the end signal was announced")
	dialog.free()
	listener.free()


## a dialog with a timer moves itself along line by line.
func _test_a_timer_moves_it_along(scene: Node) -> void:
	heading("a timer moves it along")
	var dialog := _spawn(scene, "AutoDialog")
	dialog.lines_text = "one\ntwo"
	dialog.auto_advance = 0.5
	dialog.start()
	text(dialog.current_text(), "one", "it begins at the first line")
	dialog._process(0.6)
	text(dialog.current_text(), "two", "the timer moved it to the next line")
	dialog.free()


## a start signal opens the conversation.
func _test_a_start_signal_opens_it(scene: Node) -> void:
	heading("a start signal opens it")
	var dialog := _spawn(scene, "SignalDialog")
	dialog.lines_text = "hello there"
	dialog.start_signal = "talk"
	dialog.receive_signal("talk")
	ok(dialog.is_showing(), "the start signal opened the dialog")
	text(dialog.current_text(), "hello there", "it shows the first line")
	dialog.free()


## a dialog with no lines never opens.
func _test_a_dialog_with_no_lines_stays_closed(scene: Node) -> void:
	heading("a dialog with no lines stays closed")
	var dialog := _spawn(scene, "EmptyDialog")
	dialog.lines_text = ""
	dialog.start()
	ok(not dialog.is_showing(), "with nothing to say it stays closed")
	dialog.free()


## a dialog says nothing while no map is live.
func _test_it_is_silent_when_no_map_is_live(scene: Node) -> void:
	heading("silent when no map is live")
	var dialog := _spawn(scene, "DormantDialog")
	dialog.lines_text = "hello"
	dialog.start_signal = "talk"
	Engine.remove_meta("ws_behaviors_live")
	dialog.receive_signal("talk")
	ok(not dialog.is_showing(), "an inactive dialog does not open")
	Engine.set_meta("ws_behaviors_live", true)
	dialog.free()


## adds a dialog to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Dialog:
	var dialog := Dialog.new()
	dialog.name = node_name
	scene.add_child(dialog)
	dialog.set_process(false)
	return dialog


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "DialogListener"
	listener.signal_in = signal_name
	scene.add_child(listener)
	return listener


## a listener that joins the signal group and counts what it hears.
class _CountingListener extends Node:
	var signal_in := ""
	var count := 0

	func _ready() -> void:
		add_to_group("ws_behavior")

	func receive_signal(signal_name: String) -> void:
		if signal_name == signal_in:
			count += 1