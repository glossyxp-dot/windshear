# WindShear — a point in a section (a designer-authored entity)
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General
# Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program.  If not, see <https://www.gnu.org/licenses/>.
##
## a point in a section: the thing the designer places and names.
##
## this is the same idea as a Valve entity. you drop it in the room and set its
## properties in the Inspector. the exporter reads them off. it writes the section
## data the game loads. the designer never writes a JSON file by hand. the game
## never guesses what a node was for.
##
## the kind decides which properties matter. the Inspector hides the ones that do
## not apply. a gate does not show you a filament anchor type.
@tool
extends Node3D
class_name WSKitPoint

## the kinds of point a section can hold.
##
## the order is a file format. Godot writes the kind as a number in the scene. a
## new kind goes at the end. an old one never moves.
enum Kind {
	SECTION_TRIGGER,
	REGULATION_GATE,
	CHECKPOINT,
	WIND_VOLUME,
	HAZARD_VOLUME,
	FILAMENT_ANCHOR,
	PARCEL,
	SPAWN,
	SPLIT_MARKER,
	CUSTOM,
}

## what the editor's copy of a gate wears.
const PREVIEW_MATERIAL := preload("res://assets/materials/glow.tres")

## what this point is. changing it changes which properties the Inspector
## shows.
@export var kind: Kind = Kind.CHECKPOINT:
	set(value):
		kind = value
		_update_property_list()
		_refresh_gate_preview()

## the id this point carries. the exporter reads it.
@export var point_id := ""

## the section this point belongs to, e.g. "P1.01". the exporter reads it.
@export var section_id := ""

## a note for the owner. the game never sees it.
@export var note := ""

@export_category("Section trigger")
## the checkpoint the player enters this section at.
@export var start_checkpoint_id := ""
## the checkpoint the player respawns at when the section ends.
@export var end_checkpoint_id := ""
## the marker the speedrun split system reads.
@export var split_marker_id := ""

@export_category("Regulation gate")
## the state the gate starts in: open or closed.
##
## the schedule decides once the section runs. this is what the editor
## shows before then.
@export var gate_state := "open"
## how long one cycle of the gate is, in frames. zero means it never cycles.
@export var cycle_period_frames := 0
## where this gate sits inside its cycle, in frames.
@export var phase_offset_frames := 0
## how wide the gate is, in metres. this is the barrier the gate puts up.
@export var gate_width := 4.0:
	set(value):
		gate_width = maxf(value, 0.1)
		_refresh_gate_preview()
## how tall the gate is, in metres. the barrier stands on the point.
@export var gate_height := 3.0:
	set(value):
		gate_height = maxf(value, 0.1)
		_refresh_gate_preview()

@export_category("Wind volume")
## the kind of wind: thermal, crosswind or dead_zone.
@export var wind_kind := "thermal"
## how hard the wind pushes, in metres per second.
@export var wind_strength_mps := 0.0
## which way the wind pushes, in degrees around Y.
@export var wind_direction_degrees := 0.0

@export_category("Hazard volume")
## the kind of hazard: fall, blade or regulator.
@export var hazard_kind := "fall"
## how much damage the hazard does a second.
@export var hazard_damage_per_second := 0.0

@export_category("Filament anchor")
## the kind of anchor: zip, ring or hold.
@export var anchor_type := "zip"

@export_category("Custom entity")
## the name the designer gives this entity, built from scratch, e.g. "door",
## "lift", "teleport pair". the game never reads it; it is the designer's own
## label for a type they invented. leave it empty for an unnamed marker.
@export var custom_type := ""
## arbitrary key/value properties the designer defines for this entity. every
## value is stored as typed: a whole number, a decimal, true or false, or text.
## the game ignores the whole bag; a fork reads back whatever it wrote. this is
## the from-scratch half of a custom entity: the type name says what it is, this
## says everything about it.
@export var custom_data: Dictionary = {}

## visual logic wiring: target node name and the action it runs.
@export_category("Trigger wiring")
@export var trigger_target := ""
@export var trigger_action := ""
@export var trigger_value := ""


func _ready() -> void:
	if Engine.is_editor_hint():
		_update_property_list()
		_refresh_gate_preview()
		return
	_register_with_the_section_manager()


## draws the gate in the editor, so the designer can see what they are
## placing.
##
## the barrier the game puts up is made by the gate service when the section
## loads. this is the editor's copy of it, and it never runs in the game.
##
## the mesh is an internal child. it never appears in the scene dock. it never
## ends up in the saved scene.
func _refresh_gate_preview() -> void:
	if not Engine.is_editor_hint():
		return
	_clear_gate_preview()
	if kind != Kind.REGULATION_GATE:
		return
	if not is_inside_tree():
		return

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Preview"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(gate_width, gate_height, 0.3)
	mesh_instance.mesh = mesh
	mesh_instance.position = Vector3(0.0, gate_height * 0.5, 0.0)
	mesh_instance.material_override = PREVIEW_MATERIAL
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_gate_preview", true)


## takes the editor's copy of the gate away.
##
## the flag matters. the preview is an internal child, and the plain list
## does not show it.
func _clear_gate_preview() -> void:
	for child in get_children(true):
		if child.get_meta("ws_gate_preview", false):
			remove_child(child)
			child.queue_free()


## hands the section over to the section manager.
##
## only the trigger does this. the manager checks the id and the three markers. it
## says so when one of them does not resolve.
func _register_with_the_section_manager() -> void:
	if kind != Kind.SECTION_TRIGGER:
		return
	var manager := get_node_or_null("/root/WsSections")
	if manager == null:
		return
	manager.call("register_section", self)


## hides the properties that do not belong to this kind.
##
## Godot calls this in the editor whenever the Inspector draws. a point only ever
## shows the properties that mean something for it.
func _validate_property(property: Dictionary) -> void:
	var name := str(property.get("name", ""))
	if name.begins_with("_"):
		return
	var hidden := _properties_for_other_kinds()
	if hidden.has(name):
		property["usage"] = PROPERTY_USAGE_NO_EDITOR


## the property names that do not belong to the current kind.
func _properties_for_other_kinds() -> PackedStringArray:
	var hidden := PackedStringArray()
	var groups := {
		Kind.SECTION_TRIGGER: ["start_checkpoint_id", "end_checkpoint_id", "split_marker_id"],
		Kind.REGULATION_GATE: ["gate_state", "cycle_period_frames", "phase_offset_frames",
			"gate_width", "gate_height"],
		Kind.WIND_VOLUME: ["wind_kind", "wind_strength_mps", "wind_direction_degrees"],
		Kind.HAZARD_VOLUME: ["hazard_kind", "hazard_damage_per_second"],
		Kind.FILAMENT_ANCHOR: ["anchor_type"],
		Kind.CUSTOM: ["custom_type", "custom_data"],
	}
	for other_kind in groups.keys():
		if int(other_kind) == int(kind):
			continue
		for property_name in groups[other_kind]:
			hidden.append(str(property_name))
	return hidden


## asks the editor for a fresh property list after the kind changed.
func _update_property_list() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	notify_property_list_changed()


## the data the exporter writes for this point.
##
## only the properties that belong to the kind are written. the section data stays
## small. there is nothing in it that means nothing.
##
## the place is relative to the section root. the section is placed in the world
## when it loads. the data has to survive that. the root is worked out from the
## point when it is not given.
func to_data(root: Node = null) -> Dictionary:
	var place := _scene_transform(root)
	var basis := place.basis
	var data := {
		"kind": _kind_name(),
		"id": point_id,
		"section_id": section_id,
		"node": _node_path(root),
		"transform": {
			"position": [snappedf(place.origin.x, 0.001),
				snappedf(place.origin.y, 0.001),
				snappedf(place.origin.z, 0.001)],
			"rotation_y_degrees": snappedf(rad_to_deg(basis.get_euler().y), 0.01),
			"scale": [snappedf(basis.get_scale().x, 0.001),
				snappedf(basis.get_scale().y, 0.001),
				snappedf(basis.get_scale().z, 0.001)],
		},
	}
	match kind:
		Kind.SECTION_TRIGGER:
			data["start_checkpoint_id"] = start_checkpoint_id
			data["end_checkpoint_id"] = end_checkpoint_id
			data["split_marker_id"] = split_marker_id
		Kind.REGULATION_GATE:
			data["gate_state"] = gate_state
			data["cycle_period_frames"] = cycle_period_frames
			data["phase_offset_frames"] = phase_offset_frames
			data["gate_width"] = gate_width
			data["gate_height"] = gate_height
		Kind.WIND_VOLUME:
			data["wind_kind"] = wind_kind
			data["wind_strength_mps"] = wind_strength_mps
			data["wind_direction_degrees"] = wind_direction_degrees
		Kind.HAZARD_VOLUME:
			data["hazard_kind"] = hazard_kind
			data["hazard_damage_per_second"] = hazard_damage_per_second
		Kind.FILAMENT_ANCHOR:
			data["anchor_type"] = anchor_type
		Kind.CUSTOM:
			data["custom_type"] = custom_type
			data["custom_data"] = custom_data.duplicate(true)
	return data


## where this point sits in the section.
##
## the transform is worked out by hand rather than read from `global_transform`.
## the exporter reads the points out of scenes. they are not in the tree yet. a
## scene that is in the tree gives the same answer. the exporter and the editor
## always agree.
##
## the walk stops at the section root. moving the root does not move the point in
## the data. the section is placed in the world when it loads. the data has to
## survive that.
func _scene_transform(root: Node = null) -> Transform3D:
	var stop: Node = root if root != null else _scene_root()
	var place := Transform3D.IDENTITY
	var node: Node = self
	while node is Node3D:
		if node == stop:
			break
		place = (node as Node3D).transform * place
		node = node.get_parent()
	return place


## the top of the section this point is in.
func _scene_root() -> Node3D:
	var node: Node3D = self
	while node.get_parent() is Node3D:
		node = node.get_parent() as Node3D
	return node


## the path of this point under the section root.
##
## `get_path()` cannot be used here. it complains when the node is not in a scene
## tree. the exporter reads the points out of scenes that are not in one.
func _node_path(root: Node = null) -> String:
	var stop: Node = root if root != null else _scene_root()
	var parts := PackedStringArray()
	var node: Node = self
	while node != null and node != stop:
		parts.append(str(node.name))
		node = node.get_parent()
	parts.reverse()
	return "/".join(parts)


## the name of this kind, as the data writes it.
func _kind_name() -> String:
	match kind:
		Kind.SECTION_TRIGGER:
			return "section_trigger"
		Kind.REGULATION_GATE:
			return "regulation_gate"
		Kind.CHECKPOINT:
			return "checkpoint"
		Kind.WIND_VOLUME:
			return "wind_volume"
		Kind.HAZARD_VOLUME:
			return "hazard_volume"
		Kind.FILAMENT_ANCHOR:
			return "filament_anchor"
		Kind.PARCEL:
			return "parcel"
		Kind.SPAWN:
			return "spawn"
		Kind.SPLIT_MARKER:
			return "split_marker"
		Kind.CUSTOM:
			return "custom"
	return "point"
