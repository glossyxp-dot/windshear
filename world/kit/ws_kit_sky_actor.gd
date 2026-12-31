# WindShear — an animated actor that lives in the sky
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
## a fighter-jet flyby or a burst of tracer rounds in the sky. the map editor
## drops it as a normal piece; it plays automatically when the section starts.
@tool
extends Node3D
class_name WSKitSkyActor

## what flies across the sky.
enum Kind {
	JET,
	TRACERS,
}

@export var kind: Kind = Kind.JET:
	set(value):
		kind = value
		_refresh()

## how fast the actor crosses the sky, in metres per second.
@export var speed := 42.0:
	set(value):
		speed = maxf(value, 1.0)
		_refresh()

## how far either side of the origin the run travels.
@export var travel := 90.0:
	set(value):
		travel = maxf(value, 2.0)
		_refresh()

## how long to wait between passes, in seconds.
@export var interval := 3.0:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()

## the tint of the jets or the tracer rounds.
@export var color := Color(0.86, 0.90, 0.97, 1.0):
	set(value):
		color = value
		_refresh()

## whether the actor is playing.
@export var playing := true:
	set(value):
		playing = value
		_refresh()

var _time := 0.0
var _root: Node3D
var _tracers: Array = []


func _ready() -> void:
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if not playing:
		return
	_time += delta
	_animate()


func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	_root = Node3D.new()
	_root.name = "Generated"
	_root.set_meta("ws_sky_generated", true)
	add_child(_root, false, Node.INTERNAL_MODE_BACK)
	if kind == Kind.JET:
		_build_jet()
	else:
		_build_tracers()
	_animate()


func _material(tint: Color, emissive: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED \
		if emissive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if emissive:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 2.5
	return material


func _mesh_box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(instance)
	return instance


func _build_jet() -> void:
	var body_mat := _material(color)
	var dark_mat := _material(color.darkened(0.22))
	var glow_mat := _material(Color(1.0, 0.58, 0.22), true)
	_mesh_box(Vector3(7.2, 0.46, 2.0), Vector3.ZERO, body_mat)
	_mesh_box(Vector3(6.75, 0.30, 1.1), Vector3(0.12, 0.02, 0.0), dark_mat)
	_mesh_box(Vector3(1.9, 0.14, 9.4), Vector3(-0.2, 0.0, 0.0), body_mat)
	_mesh_box(Vector3(1.3, 0.12, 3.6), Vector3(-3.0, 0.18, 0.0), dark_mat)
	_mesh_box(Vector3(0.22, 1.35, 1.1), Vector3(-3.0, 0.75, 0.0), dark_mat)
	_mesh_box(Vector3(0.42, 0.42, 0.42), Vector3(-3.75, 0.0, 0.0), glow_mat)


func _build_tracers() -> void:
	var tracer_mat := _material(Color(1.0, 0.86, 0.5), true)
	for i in 9:
		var tracer := _mesh_box(Vector3(2.8, 0.055, 0.055), Vector3.ZERO, tracer_mat)
		_tracers.append(tracer)


func _animate() -> void:
	if _root == null:
		return
	if kind == Kind.JET:
		var span := travel * 2.0
		var cycle_time := span / maxf(speed, 1.0) + interval
		var t := fposmod(_time, cycle_time)
		var active := t * speed <= span
		_root.visible = active
		if active:
			_root.position = Vector3(-travel + t * speed, 0.0, 0.0)
	else:
		var span := travel * 2.0
		for i in _tracers.size():
			var tracer: Node3D = _tracers[i]
			var phase := float(i) / maxf(float(_tracers.size()), 1.0)
			var along := fposmod(_time * speed * 3.2 + phase * span, span)
			tracer.position = Vector3(
				-travel + along,
				sin(float(i) * 2.1) * 0.10,
				cos(float(i) * 1.7) * 0.55)
			tracer.visible = playing


func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_sky_generated", false):
			remove_child(child)
			child.queue_free()
	_root = null
	_tracers.clear()
