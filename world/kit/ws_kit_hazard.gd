# WindShear — a zone that keeps hurting whatever stands in it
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
## a hazard is a patch of space that will not leave things alone: lava, poison
## gas, a grinder. whatever walks into it is hurt at once and then hurt again on
## a rhythm for as long as it stays. it can hurt anyone with health or only one
## group you name, and it can shout a signal every time it strikes. a fire floor,
## a toxic pool and a crushing trap are all built from this one piece. nothing is
## preset; the damage, the rhythm and who it hurts are set by hand.
##
## like the rest of the studio's logic, a hazard only hurts while the play tool
## says a map is live, so editing a map never burns anyone.
@tool
extends Node3D
class_name WSKitHazard

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach them.
const GROUP := "ws_behavior"

## the hit points taken from whatever stands in the hazard.
@export var damage := 10.0:
	set(value):
		damage = maxf(value, 0.0)
		_refresh()
## seconds between hurts while something stays inside. zero hurts only on entry.
@export var interval := 0.5:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()
## only bodies in this group are hurt. empty hurts anything with health.
@export var only_group := "":
	set(value):
		only_group = value
		_refresh()
## a signal broadcast every time the hazard strikes something.
@export var damage_signal := "":
	set(value):
		damage_signal = value
		_refresh()
## how far the hazard reaches, in metres.
@export var size := 2.0:
	set(value):
		size = maxf(value, 0.1)
		_refresh()
		_refresh_visual()
## the colour of the hazard's glowing volume.
@export var color := Color(1.0, 0.45, 0.1, 0.35):
	set(value):
		color = value
		_refresh_visual()

var _area: Area3D
var _visual: MeshInstance3D
var _inside: Array = []
var _tick := 0.0


func _ready() -> void:
	_refresh()
	_refresh_visual()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if interval <= 0.0 or _inside.is_empty():
		return
	_tick += delta
	while _tick >= interval:
		_tick -= interval
		_strike_everyone()


## called when a physics body enters the hazard.
func _on_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or not Engine.has_meta(LIVE_KEY):
		return
	if body == null or not _matches(body):
		return
	if _inside.has(body.get_instance_id()):
		return
	_inside.append(body.get_instance_id())
	_strike(body)


## called when a physics body leaves the hazard.
func _on_body_exited(body: Node3D) -> void:
	if body == null:
		return
	_inside.erase(body.get_instance_id())


## true while the play tool says a map is live.
func _live() -> bool:
	return not Engine.is_editor_hint() and Engine.has_meta(LIVE_KEY)


## hurts every body currently standing inside.
func _strike_everyone() -> void:
	for id in _inside.duplicate():
		var body := _body_from_id(id)
		if body != null:
			_strike(body)


## finds a live body from a stored instance id, or null.
func _body_from_id(id: int) -> Node3D:
	var node := instance_from_id(id)
	return node as Node3D


## true when a body is one this hazard hurts.
func _matches(body: Node3D) -> bool:
	if only_group.is_empty():
		return true
	return body != null and body.is_in_group(only_group)


## deals the hazard's damage to one body and announces the strike.
func _strike(body: Node3D) -> void:
	var health := _find_health(body)
	if health != null and damage > 0.0:
		health.take_damage(damage)
	if not damage_signal.is_empty():
		_broadcast(damage_signal)


## finds the health component on a body, or on one of its children.
func _find_health(body: Node) -> WSKitHealth:
	if body is WSKitHealth:
		return body as WSKitHealth
	for child in body.get_children(true):
		if child is WSKitHealth:
			return child as WSKitHealth
	return null


## rebuilds the zone volume when its settings change.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "HazardZone"
	_area.set_meta("ws_hazard_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated zone.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## draws the glowing volume that marks the hazard.
func _refresh_visual() -> void:
	if not is_inside_tree():
		return
	if _visual != null and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 16
	mesh.rings = 10
	_visual = MeshInstance3D.new()
	_visual.name = "HazardVolume"
	_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_visual.material_override = material
	_visual.set_meta("ws_hazard_generated", true)
	add_child(_visual, false, Node.INTERNAL_MODE_BACK)


## broadcasts a signal to every behavior and sequence in the map.
func _broadcast(signal_name: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group(GROUP, "receive_signal", signal_name)