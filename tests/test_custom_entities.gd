# WindShear — custom entities are built from scratch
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
## a custom entity is the studio's from-scratch escape hatch: the designer
## names a type and fills it with any properties they like, and nothing about
## it is preset. these checks hold the data layer to that promise. the custom
## kind is appended after the nine the game knows, it carries whatever the
## designer wrote, its values keep their types, and the nine game kinds never
## grow a custom field.
extends "res://tests/ws_test.gd"

## the point entity.
const KitPoint := preload("res://world/kit/ws_kit_point.gd")


func suite_name() -> String:
	return "custom entities are built from scratch"


func run() -> void:
	_test_the_custom_kind_is_appended()
	_test_a_custom_entity_carries_its_type_and_properties()
	_test_custom_values_keep_their_types_through_json()
	_test_the_game_kinds_do_not_leak_custom_fields()
	_test_a_custom_entity_survives_a_scene()


## the custom kind sits at the end, so the nine saved kinds never move.
func _test_the_custom_kind_is_appended() -> void:
	heading("the custom kind is appended")
	same(int(KitPoint.Kind.SPLIT_MARKER), 8, "the split marker still ends the old list")
	same(int(KitPoint.Kind.CUSTOM), 9, "the custom kind is number nine")
	var point := KitPoint.new()
	point.kind = KitPoint.Kind.CUSTOM
	var data := point.to_data()
	text(str(data.get("kind")), "custom", "a custom point exports as custom")
	point.free()


## a custom entity writes its designer-given type and every property.
func _test_a_custom_entity_carries_its_type_and_properties() -> void:
	heading("a custom entity carries its type and properties")
	var point := KitPoint.new()
	point.kind = KitPoint.Kind.CUSTOM
	point.custom_type = "moving platform"
	point.custom_data = {"speed": 4.5, "loops": 3, "active": true, "label": "lift"}
	var data := point.to_data()
	text(str(data.get("custom_type")), "moving platform", "the type name is written")
	var bag: Variant = data.get("custom_data")
	ok(bag is Dictionary, "the property bag is written as a dictionary")
	if bag is Dictionary:
		var dict: Dictionary = bag
		near(float(dict.get("speed")), 4.5, 0.0001, "a decimal property is kept")
		same(int(dict.get("loops")), 3, "a whole number property is kept")
		ok(bool(dict.get("active")), "a true property is kept")
		text(str(dict.get("label")), "lift", "a text property is kept")
	point.free()


## numbers, booleans and text keep their types across a JSON round trip.
func _test_custom_values_keep_their_types_through_json() -> void:
	heading("custom values keep their types through json")
	var point := KitPoint.new()
	point.kind = KitPoint.Kind.CUSTOM
	point.custom_data = {"n": 7, "f": 1.5, "b": false, "s": "hi"}
	var data := point.to_data()
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	ok(back is Dictionary, "the custom entity survives json")
	if not (back is Dictionary):
		point.free()
		return
	var bag: Variant = (back as Dictionary).get("custom_data")
	ok(bag is Dictionary, "the property bag survives json")
	if bag is Dictionary:
		var dict: Dictionary = bag
		same(int(dict.get("n")), 7, "the whole number value survives json")
		near(float(dict.get("f")), 1.5, 0.0001, "the decimal value survives json")
		ok(dict.get("b") is bool, "the bool value stays a bool")
		ok(not bool(dict.get("b")), "the false value stays false")
		text(str(dict.get("s")), "hi", "the text value survives json")
	point.free()


## the nine kinds the game knows never grow a custom field.
func _test_the_game_kinds_do_not_leak_custom_fields() -> void:
	heading("the game kinds do not leak custom fields")
	var point := KitPoint.new()
	point.kind = KitPoint.Kind.CHECKPOINT
	point.custom_type = "should never appear"
	point.custom_data = {"leak": true}
	var data := point.to_data()
	ok(not data.has("custom_type"), "a checkpoint does not write custom_type")
	ok(not data.has("custom_data"), "a checkpoint does not write custom_data")
	point.kind = KitPoint.Kind.WIND_VOLUME
	data = point.to_data()
	ok(not data.has("custom_type"), "a wind volume does not write custom_type")
	ok(not data.has("custom_data"), "a wind volume does not write custom_data")
	point.free()


## a custom entity packed into a scene reads back with its type and bag.
func _test_a_custom_entity_survives_a_scene() -> void:
	heading("a custom entity survives a scene")
	var point := KitPoint.new()
	point.name = "Custom"
	point.kind = KitPoint.Kind.CUSTOM
	point.custom_type = "door"
	point.custom_data = {"locked": true, "opens_per_minute": 2}
	var packed := PackedScene.new()
	same(packed.pack(point), OK, "the custom point packs into a scene")
	point.free()
	var loaded_node: Node = packed.instantiate()
	var loaded := loaded_node as KitPoint
	ok(loaded != null, "the scene loads back as a point")
	if loaded != null:
		same(int(loaded.kind), int(KitPoint.Kind.CUSTOM), "the kind survives the scene")
		text(loaded.custom_type, "door", "the type survives the scene")
		ok(loaded.custom_data.has("locked"), "the property bag survives the scene")
		ok(bool(loaded.custom_data.get("locked")), "the bool property survives the scene")
		same(int(loaded.custom_data.get("opens_per_minute")), 2,
			"the number property survives the scene")
		loaded.free()
