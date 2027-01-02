# WindShear — spawners make more of something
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
## a spawner drops copies of a prefab into the world. these checks prove the
## copies really land: a burst makes them all at once, a timed spawner releases
## them one per interval, and a signal spawner waits for its name. the prefab is
## built and saved here as a real scene, so spawning is exercised for real.
extends "res://tests/ws_test.gd"

## the spawner entity.
const Spawner := preload("res://world/kit/ws_kit_spawner.gd")
## where the fixture prefab scene is written.
const FIXTURE_PREFAB := "user://spawner_fixture.tscn"
## the name every spawned copy carries, so they can be counted and freed.
const PIECE := "SpawnPiece"


func suite_name() -> String:
	return "spawners make more of something"


func run_with_scene(scene: Node) -> void:
	_write_prefab()
	Engine.set_meta("ws_behaviors_live", true)
	_test_a_new_spawner_is_blank()
	_test_the_trigger_names_line_up()
	_test_a_burst_makes_every_copy_at_once(scene)
	_test_a_timed_spawner_releases_one_per_interval(scene)
	_test_a_signal_spawner_waits_for_its_name(scene)
	Engine.remove_meta("ws_behaviors_live")
	_clear_pieces(scene)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_PREFAB))


## a brand new spawner makes nothing until it is set up and triggered.
func _test_a_new_spawner_is_blank() -> void:
	heading("a new spawner is blank")
	var spawner := Spawner.new()
	text(spawner.prefab_path, "", "a new spawner has no prefab")
	same(int(spawner.trigger), int(Spawner.Trigger.START),
		"a new spawner starts on its own by default")
	same(spawner.spawned_count(), 0, "a new spawner has made nothing")
	spawner.free()


## the dropdown names match the enum order.
func _test_the_trigger_names_line_up() -> void:
	heading("the trigger names line up")
	same(Spawner.TRIGGER_NAMES.size(), Spawner.Trigger.size(),
		"one name per trigger")
	text(str(Spawner.TRIGGER_NAMES[int(Spawner.Trigger.TOUCH)]), "touch",
		"the touch trigger is named touch")


## a burst spawner with no interval makes all its copies at once.
func _test_a_burst_makes_every_copy_at_once(scene: Node) -> void:
	heading("a burst makes every copy at once")
	var spawner := _spawn(scene, "BurstSpawner")
	spawner.prefab_path = FIXTURE_PREFAB
	spawner.trigger = Spawner.Trigger.START
	spawner.count = 3
	spawner.interval = 0.0
	var before := scene.get_child_count()
	spawner._process(0.01)
	same(spawner.spawned_count(), 3, "the spawner reports three copies")
	same(scene.get_child_count() - before, 3,
		"three copies landed in the world")
	_clear_pieces(scene)
	spawner.free()


## a timed spawner releases one copy per interval, not all at once.
func _test_a_timed_spawner_releases_one_per_interval(scene: Node) -> void:
	heading("a timed spawner releases one per interval")
	var spawner := _spawn(scene, "TimedSpawner")
	spawner.prefab_path = FIXTURE_PREFAB
	spawner.trigger = Spawner.Trigger.START
	spawner.count = 3
	spawner.interval = 0.5
	spawner._process(0.01)
	same(spawner.spawned_count(), 0,
		"a timed spawner does not make copies before its first interval")
	spawner._process(0.6)
	same(spawner.spawned_count(), 1, "one copy appears after one interval")
	for _i in 4:
		spawner._process(0.6)
	same(spawner.spawned_count(), 3, "the copies keep coming until the count")
	_clear_pieces(scene)
	spawner.free()


## a signal spawner stays quiet until it hears its name.
func _test_a_signal_spawner_waits_for_its_name(scene: Node) -> void:
	heading("a signal spawner waits for its name")
	var spawner := _spawn(scene, "SignalSpawner")
	spawner.prefab_path = FIXTURE_PREFAB
	spawner.trigger = Spawner.Trigger.SIGNAL
	spawner.signal_in = "go"
	spawner.count = 2
	spawner.interval = 0.0
	spawner._process(0.01)
	same(spawner.spawned_count(), 0,
		"a signal spawner makes nothing before its signal")
	spawner.receive_signal("go")
	same(spawner.spawned_count(), 2,
		"the signal makes the spawner release its copies")
	_clear_pieces(scene)
	spawner.free()


## adds a spawner to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Spawner:
	var spawner := Spawner.new()
	spawner.name = node_name
	scene.add_child(spawner)
	spawner.set_process(false)
	return spawner


## frees every copy a spawner has made, so the shared scene stays clean.
func _clear_pieces(scene: Node) -> void:
	for child in scene.get_children():
		if child.name.begins_with(PIECE):
			child.free()


## builds a one-node scene and saves it, so the spawner loads a real prefab.
func _write_prefab() -> void:
	var root := Node3D.new()
	root.name = PIECE
	var packed := PackedScene.new()
	if packed.pack(root) == OK:
		ResourceSaver.save(packed, FIXTURE_PREFAB)
	root.free()
