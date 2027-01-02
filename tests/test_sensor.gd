# WindShear — zones notice what enters and leaves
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
## a sensor is a zone that fires a signal when something enters and when
## something leaves. these checks prove the zone really watches the right thing:
## the watched group sets it off, other groups are ignored, an empty group
## watches everything, a one-shot trips only once, and nothing speaks while no
## map is live. a pressure plate, a door trigger and a music zone are all this.
extends "res://tests/ws_test.gd"

## the sensor entity.
const Sensor := preload("res://world/kit/ws_kit_sensor.gd")


func suite_name() -> String:
	return "zones notice what enters and leaves"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_watched_group_sets_it_off(scene)
	_test_leaving_fires_the_exit_signal(scene)
	_test_other_groups_are_ignored(scene)
	_test_an_empty_group_watches_anything(scene)
	_test_a_one_shot_trips_only_once(scene)
	_test_it_is_silent_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	_free_made_bodies()


## a new sensor watches the player and fires nothing until wired.
func _test_defaults() -> void:
	heading("defaults")
	var sensor := Sensor.new()
	text(sensor.signal_enter, "", "a new sensor fires no enter signal")
	text(sensor.signal_exit, "", "a new sensor fires no exit signal")
	text(sensor.only_group, "player", "a new sensor watches the player")
	ok(not sensor.once, "a new sensor can trip many times")
	sensor.free()


## a body in the watched group entering fires the enter signal.
func _test_the_watched_group_sets_it_off(scene: Node) -> void:
	heading("the watched group sets it off")
	var sensor := _spawn(scene, "EnterSensor")
	sensor.signal_enter = "stepped_on"
	sensor.only_group = "player"
	var listener := _listener(scene, "stepped_on")
	sensor._on_body_entered(_body(scene, "player"))
	same(listener.count, 1, "entering fires the enter signal once")
	sensor.free()


## a body leaving fires the exit signal.
func _test_leaving_fires_the_exit_signal(scene: Node) -> void:
	heading("leaving fires the exit signal")
	var sensor := _spawn(scene, "ExitSensor")
	sensor.signal_exit = "step_off"
	sensor.only_group = "player"
	var listener := _listener(scene, "step_off")
	var body := _body(scene, "player")
	sensor._on_body_exited(body)
	same(listener.count, 1, "leaving fires the exit signal")
	sensor.free()


## a body that is not in the watched group is ignored.
func _test_other_groups_are_ignored(scene: Node) -> void:
	heading("other groups are ignored")
	var sensor := _spawn(scene, "Pick Sensor")
	sensor.signal_enter = "seen"
	sensor.only_group = "player"
	var listener := _listener(scene, "seen")
	sensor._on_body_entered(_body(scene, "crate"))
	same(listener.count, 0, "a body in another group does not trip it")
	sensor.free()


## an empty watched group reacts to any body at all.
func _test_an_empty_group_watches_anything(scene: Node) -> void:
	heading("an empty group watches anything")
	var sensor := _spawn(scene, "AnySensor")
	sensor.signal_enter = "touched"
	sensor.only_group = ""
	var listener := _listener(scene, "touched")
	sensor._on_body_entered(_body(scene, "nobody"))
	same(listener.count, 1, "any body trips an unfiltered sensor")
	sensor.free()


## a one-shot sensor fires its enter signal only the first time.
func _test_a_one_shot_trips_only_once(scene: Node) -> void:
	heading("a one-shot trips only once")
	var sensor := _spawn(scene, "OnceSensor")
	sensor.signal_enter = "trip"
	sensor.only_group = "player"
	sensor.once = true
	var listener := _listener(scene, "trip")
	var body := _body(scene, "player")
	sensor._on_body_entered(body)
	sensor._on_body_entered(body)
	sensor._on_body_entered(body)
	same(listener.count, 1, "a one-shot fires only on the first entry")
	sensor.free()


## a sensor says nothing while no map is live.
func _test_it_is_silent_when_no_map_is_live(scene: Node) -> void:
	heading("silent when no map is live")
	var sensor := _spawn(scene, "QuietSensor")
	sensor.signal_enter = "heard"
	sensor.only_group = "player"
	var listener := _listener(scene, "heard")
	Engine.remove_meta("ws_behaviors_live")
	sensor._on_body_entered(_body(scene, "player"))
	same(listener.count, 0, "an inactive sensor stays silent")
	Engine.set_meta("ws_behaviors_live", true)
	sensor.free()


## adds a sensor to the scene.
func _spawn(scene: Node, node_name: String) -> Sensor:
	var sensor := Sensor.new()
	sensor.name = node_name
	scene.add_child(sensor)
	return sensor


## bodies made during this suite, freed at the end so the player group stays
## clean for the suites that run after this one.
var _made_bodies: Array = []


## adds a body to the scene, in the given group.
func _body(scene: Node, group: String) -> Node3D:
	var body := Node3D.new()
	body.name = "Body"
	if not group.is_empty():
		body.add_to_group(group)
	scene.add_child(body)
	_made_bodies.append(body)
	return body


## frees every body this suite made.
func _free_made_bodies() -> void:
	for body in _made_bodies:
		if body != null and is_instance_valid(body):
			body.free()
	_made_bodies.clear()


## a listener that counts how many times it hears a named signal.
func _listener(scene: Node, signal_name: String) -> Node:
	var listener := _CountingListener.new()
	listener.name = "SensorListener"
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
