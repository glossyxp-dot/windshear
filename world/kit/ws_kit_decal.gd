# WindShear — a decal the designer put on a surface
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
## a flat picture on a surface: a sign, a stain, a warning stripe or a particle
## sprite. the picture file lives in assets/textures. the quad is internal, so
## the saved scene stays a handful of numbers.
@tool
extends Node3D
class_name WSKitDecal

## the surface helper, for loading the decal picture.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")

## the width and height of the decal, in metres.
@export var size := Vector2(2.0, 2.0):
	set(value):
		size = Vector2(maxf(value.x, 0.05), maxf(value.y, 0.05))
		_refresh()

## the picture file the decal draws.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## the picture's target resolution in pixels. zero keeps its own size.
@export var texture_resolution := 0:
	set(value):
		texture_resolution = clampi(value, 0, 4096)
		_refresh()

## how many times the picture repeats across the decal.
@export var texture_tiling := 1.0:
	set(value):
		texture_tiling = clampf(value, 0.01, 64.0)
		_refresh()

## a colour multiplied into the picture.
@export var texture_tint := Color.WHITE:
	set(value):
		texture_tint = value
		_refresh()

## how opaque the decal is, from zero to one.
@export var opacity := 1.0:
	set(value):
		opacity = clampf(value, 0.0, 1.0)
		_refresh()


func _ready() -> void:
	_refresh()


## rebuilds the flat decal quad.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Decal"
	var quad := QuadMesh.new()
	quad.size = size
	mesh_instance.mesh = quad
	mesh_instance.material_override = _material()
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_kit_generated", true)


## builds the transparent unlit material.
func _material() -> Material:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(texture_tint.r, texture_tint.g, texture_tint.b,
		clampf(opacity * texture_tint.a, 0.0, 1.0))
	if not texture_path.is_empty():
		var texture := Surface.load_texture_file(texture_path, texture_resolution)
		if texture != null:
			material.albedo_texture = texture
	material.uv1_scale = Vector3(texture_tiling, texture_tiling, 1.0)
	return material


## removes the generated quad.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
