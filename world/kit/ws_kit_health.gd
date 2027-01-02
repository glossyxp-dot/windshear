# WindShear — health, damage and death for anything that can be hurt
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
## health gives anything that can be hurt a pool of hit points. it takes damage,
## it heals, and when the pool runs dry it dies: it fires a death signal, can
## vanish, and can drop something. damage arrives either straight from code or
## from a named signal, so a trap, a spell or a falling rock can all hurt the
## same target through the one backbone. a hit can also flash the target, so a
## player can see they landed a blow. nothing is preset; the pool, the signals
## and the drop are all set by hand.
@tool
extends Node3D
class_name WSKitHealth

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so signals reach them.
const GROUP := "ws_behavior"
## the group a health node joins, so a hazard can find what it can hurt.
const TARGET_GROUP := "ws_health"

## the most hit points this can hold.
@export var max_health := 100.0:
	set(value):
		max_health = maxf(value, 1.0)
		health = minf(health, max_health)
## the hit points left right now.
@export var health := 100.0:
	set(value):
		health = clampf(value, 0.0, max_health)
## the signal that deals damage when heard.
@export var damage_signal := "":
	set(value):
		damage_signal = value
## how much hit points that signal takes away.
@export var damage_amount := 10.0:
	set(value):
		damage_amount = maxf(value, 0.0)
## the signal broadcast when this takes a hit.
@export var on_hit_signal := "":
	set(value):
		on_hit_signal = value
## the signal broadcast when this dies.
@export var on_death_signal := "":
	set(value):
		on_death_signal = value
## whether this node removes itself when it dies.
@export var destroy_on_death := true:
	set(value):
		destroy_on_death = value
## a scene dropped in place of this node when it dies.
@export_file("*.tscn") var drop_on_death := "":
	set(value):
		drop_on_death = value
## whether a hit briefly tints this node, so a blow is visible.
@export var flash_on_hit := true:
	set(value):
		flash_on_hit = value
## how long the hit flash lasts, in seconds.
@export var flash_time := 0.12:
	set(value):
		flash_time = maxf(value, 0.0)
## the colour flashed on a hit.
@export var flash_color := Color(1.0, 0.25, 0.2, 1.0):
	set(value):
		flash_color = value

var _flash_left := 0.0
var _died := false
var _meshes: Array = []
var _saved_colors: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(TARGET_GROUP)
	_collect_meshes()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_restore_colors()


## takes damage. returns true when this actually hurt, and false when already
## dead or when there is nothing to hurt.
func take_damage(amount: float) -> bool:
	if _died or amount <= 0.0:
		return false
	health = maxf(health - amount, 0.0)
	if flash_on_hit:
		_flash()
	if not on_hit_signal.is_empty():
		_broadcast(on_hit_signal)
	if health <= 0.0:
		_die()
	return true


## restores hit points, up to the maximum.
func heal(amount: float) -> void:
	if _died:
		return
	health = minf(health + maxf(amount, 0.0), max_health)


## true when this has no hit points left.
func is_dead() -> bool:
	return _died


## the fraction of the pool still left, from 0 to 1, for a health bar.
func health_fraction() -> float:
	if max_health <= 0.0:
		return 0.0
	return clampf(health / max_health, 0.0, 1.0)


## called by the signal bus; a matching signal deals its damage.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if damage_signal.is_empty() or signal_name != damage_signal:
		return
	take_damage(damage_amount)


## ends this: fires the death signal, drops a scene, and vanishes if told to.
func _die() -> void:
	if _died:
		return
	_died = true
	if not on_death_signal.is_empty():
		_broadcast(on_death_signal)
	_drop()
	if destroy_on_death:
		set_process(false)
		if not Engine.is_editor_hint():
			queue_free()


## places the drop scene, if one was chosen.
func _drop() -> void:
	if drop_on_death.is_empty() or not ResourceLoader.exists(drop_on_death):
		return
	var resource := ResourceLoader.load(drop_on_death)
	if not (resource is PackedScene):
		return
	var instance := (resource as PackedScene).instantiate()
	if not (instance is Node3D):
		instance.free()
		return
	var parent := get_parent()
	if parent == null:
		instance.free()
		return
	parent.add_child(instance)
	(instance as Node3D).global_position = global_position


## gathers the mesh instances this node can flash.
func _collect_meshes() -> void:
	_meshes.clear()
	_saved_colors.clear()
	_collect_meshes_from(self)


## walks the subtree collecting mesh instances and remembering their colours.
func _collect_meshes_from(node: Node) -> void:
	if node is MeshInstance3D:
		_meshes.append(node)
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			for surface in mesh.get_surface_count():
				var material := (node as MeshInstance3D).get_active_material(surface)
				if material is BaseMaterial3D:
					_saved_colors[(node as MeshInstance3D).get_instance_id()] = \
						(material as BaseMaterial3D).albedo_color
	for child in node.get_children(true):
		_collect_meshes_from(child)


## tints every mesh for a moment so a hit is visible.
func _flash() -> void:
	_flash_left = flash_time
	for raw in _meshes:
		var mesh_instance := raw as MeshInstance3D
		if mesh_instance == null or not is_instance_valid(mesh_instance):
			continue
		var mesh := mesh_instance.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var material: Material = mesh_instance.get_active_material(surface)
			if material == null:
				material = mesh.surface_get_material(surface)
			if material is BaseMaterial3D:
				var copy := (material as BaseMaterial3D).duplicate() \
						as BaseMaterial3D
				if copy != null:
					copy.albedo_color = flash_color
					mesh_instance.set_surface_override_material(surface, copy)


## puts every mesh back to the colour it started with.
func _restore_colors() -> void:
	for raw in _meshes:
		var mesh_instance := raw as MeshInstance3D
		if mesh_instance == null or not is_instance_valid(mesh_instance):
			continue
		var mesh := mesh_instance.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			mesh_instance.set_surface_override_material(surface, null)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)
