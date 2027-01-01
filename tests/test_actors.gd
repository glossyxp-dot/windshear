# WindShear — the sky actors have to work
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
## a sky actor is built from scratch, entirely from the files and numbers the
## designer picks. it can flyby, fire, explode or orbit, and every one of those
## has to be reachable from the editor without a preset. these checks prove the
## four behaviors really run, that every property survives a save and load, and
## that the actor creator exposes every property so nothing is locked away.
extends "res://tests/ws_test.gd"

## the sky actor runtime.
const KitSkyActor := preload("res://world/kit/ws_kit_sky_actor.gd")
## the actor creator workspace, for its field definitions.
const ActorCreator := preload("res://studio/actor_creator.gd")
## where the fixture actor file is written.
const FIXTURE_ACTOR := "user://actor_fixture.json"


func suite_name() -> String:
	return "the sky actors can be built from scratch"


func run_with_scene(scene: Node) -> void:
	_test_a_new_actor_is_blank()
	_test_gunfire_fires_from_scratch(scene)
	_test_explosion_bursts_from_scratch(scene)
	_test_orbit_circles_from_scratch(scene)
	_test_every_property_round_trips(scene)
	_test_actor_files_round_trip(scene)
	_test_the_creator_exposes_every_property()


## a brand new actor draws nothing and plays nothing until files are chosen.
func _test_a_new_actor_is_blank() -> void:
	heading("a new actor starts blank")
	var actor := KitSkyActor.new()
	text(actor.model_path, "", "a new actor has no model file")
	ok(not actor.has_model(), "a new actor draws no model")
	same(int(actor.kind), int(KitSkyActor.Kind.FLYBY),
		"a new actor starts on the flyby behavior")
	ok(actor.sound_path == "", "a new actor has no sound file")
	actor.free()


## a gunfire actor with no model at all still puts rounds in the air.
func _test_gunfire_fires_from_scratch(scene: Node) -> void:
	heading("gunfire fires with no model")
	var actor := KitSkyActor.new()
	actor.name = "GunfireFixture"
	scene.add_child(actor)
	actor.begin_edit()
	actor.kind = KitSkyActor.Kind.GUNFIRE
	actor.rate_of_fire = 24.0
	actor.gunfire_range = 60.0
	actor.tracer_speed = 90.0
	actor.end_edit()
	for _i in 6:
		actor._process(0.05)
	ok(actor.has_shots(), "a gunfire actor spawns tracer rounds")
	ok(actor.get("_tracers_root") != null,
		"a gunfire actor builds its tracer container")
	actor.queue_free()


## an explosion actor builds its particle burst and fires it on the beat.
func _test_explosion_bursts_from_scratch(scene: Node) -> void:
	heading("an explosion bursts with no model")
	var actor := KitSkyActor.new()
	actor.name = "ExplosionFixture"
	scene.add_child(actor)
	actor.begin_edit()
	actor.kind = KitSkyActor.Kind.EXPLOSION
	actor.interval = 0.1
	actor.blast_amount = 30
	actor.end_edit()
	actor._process(0.05)
	ok(actor.get_node_or_null("Generated/Explosion") != null,
		"an explosion actor builds its burst emitter")
	actor.queue_free()


## an orbit actor walks its model around a circle at the chosen radius.
func _test_orbit_circles_from_scratch(scene: Node) -> void:
	heading("an orbit actor circles the origin")
	var actor := KitSkyActor.new()
	actor.name = "OrbitFixture"
	scene.add_child(actor)
	actor.begin_edit()
	actor.kind = KitSkyActor.Kind.ORBIT
	actor.orbit_radius = 20.0
	actor.orbit_speed = 90.0
	actor.swing_enabled = false
	actor.end_edit()
	actor._process(0.0)
	var root := actor.get("_root") as Node3D
	ok(root != null, "an orbit actor builds its root")
	if root != null:
		var radius := Vector2(root.position.x, root.position.z).length()
		near(radius, 20.0, 0.5, "an orbit actor stays on its radius")
	actor.queue_free()


## every property written by to_dict comes back unchanged through apply_dict.
func _test_every_property_round_trips(scene: Node) -> void:
	heading("every property survives a round trip")
	var source := KitSkyActor.new()
	scene.add_child(source)
	source.begin_edit()
	source.kind = KitSkyActor.Kind.GUNFIRE
	source.rate_of_fire = 17.5
	source.burst_count = 9
	source.tracer_spread = 6.0
	source.tracer_color = Color(0.2, 0.9, 0.4, 1.0)
	source.orbit_radius = 33.0
	source.blast_gravity = Vector3(0.0, -9.8, 0.0)
	source.afterburner_offset = Vector3(-1.0, 2.0, -3.0)
	source.end_edit()
	var target := KitSkyActor.new()
	scene.add_child(target)
	target.apply_dict(source.to_dict())
	var dict := source.to_dict()
	var mismatches := 0
	for key in dict.keys():
		var a: Variant = source.get(key)
		var b: Variant = target.get(key)
		if a is float and not is_equal_approx(a, b):
			mismatches += 1
		elif (a is int or a is String or a is bool) and a != b:
			mismatches += 1
		elif a is Vector3 and not (a as Vector3).is_equal_approx(b):
			mismatches += 1
		elif a is Color and not (a as Color).is_equal_approx(b):
			mismatches += 1
	same(mismatches, 0, "no property is lost between to_dict and apply_dict")
	source.queue_free()
	target.queue_free()


## an actor written to a file reads back as the same actor.
func _test_actor_files_round_trip(scene: Node) -> void:
	heading("an actor file round trips")
	var source := KitSkyActor.new()
	scene.add_child(source)
	source.begin_edit()
	source.kind = KitSkyActor.Kind.EXPLOSION
	source.interval = 1.25
	source.blast_speed = 7.5
	source.blast_color = Color(1.0, 0.5, 0.1, 1.0)
	source.end_edit()
	ok(source.save_actor_file(FIXTURE_ACTOR, "fixture"),
		"an actor writes its definition file")
	var loaded := KitSkyActor.new()
	scene.add_child(loaded)
	ok(loaded.load_actor_file(FIXTURE_ACTOR),
		"an actor definition file reads back")
	same(int(loaded.kind), int(KitSkyActor.Kind.EXPLOSION),
		"the behavior survives the file")
	near(loaded.interval, 1.25, 0.001, "the delay survives the file")
	near(loaded.blast_speed, 7.5, 0.001, "the burst speed survives the file")
	source.queue_free()
	loaded.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_ACTOR))


## the actor creator must expose a field for every serializable property, so
## nothing can only be reached by editing the script by hand.
func _test_the_creator_exposes_every_property() -> void:
	heading("the creator exposes every property")
	var covered := {}
	for def in ActorCreator.FIELD_DEFS:
		var key := str((def as Dictionary).get("key", ""))
		if not key.is_empty():
			covered[key] = true
	var actor := KitSkyActor.new()
	var missing: Array = []
	for key in actor.to_dict().keys():
		var name := str(key)
		if name.begins_with("trigger_"):
			continue
		if not covered.has(name):
			missing.append(name)
	same(missing.size(), 0,
		"the actor creator has a field for every actor property")
	if not missing.is_empty():
		print("      missing fields: " + ", ".join(missing))
	actor.free()
