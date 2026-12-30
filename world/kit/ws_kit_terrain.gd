# WindShear — a sculptable heightmap piece of terrain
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
## a patch of ground the designer sculpts. the height field is a square grid of
## numbers stored in the scene; the mesh and the collision are generated from
## it as internal children, so the scene file stays a handful of numbers.
##
## the map editor's terrain tab raises, lowers, smooths and flattens the brush
## area. the generated mesh is rebuilt after each stroke.
@tool
extends Node3D
class_name WSKitTerrain

## the surface shader helper.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")

## the brush modes the map editor offers.
enum Brush {
	RAISE,
	LOWER,
	SMOOTH,
	FLATTEN,
}

## the rock the terrain wears by default.
const GROUND_TEXTURE := "res://assets/textures/platform_rock.jpg"

## the width, maximum height and depth of the patch, in metres.
@export var size := Vector3(16.0, 4.0, 16.0):
	set(value):
		size = Vector3(maxf(value.x, 0.5), maxf(value.y, 0.1), maxf(value.z, 0.5))
		_refresh()

## how many cells along each side. the height field holds (resolution + 1) squared
## numbers.
@export_range(2, 128, 1) var resolution := 16:
	set(value):
		resolution = clampi(value, 2, 128)
		_ensure_heights()
		_refresh()

## normalized heights, row by row, in the range zero to one.
@export var heights := PackedFloat32Array():
	set(value):
		heights = value
		_ensure_heights()
		_refresh()

## which material the patch wears.
@export var palette := 0:
	set(value):
		palette = value
		_refresh()

## a texture file the terrain wears.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## how many times the texture repeats.
@export var texture_tiling := 0.5:
	set(value):
		texture_tiling = clampf(value, 0.01, 64.0)
		_refresh()

## a colour multiplied into the texture.
@export var texture_tint := Color.WHITE:
	set(value):
		texture_tint = value
		_refresh()

## the texture's target resolution in pixels. zero keeps the file's own size.
@export var texture_resolution := 0:
	set(value):
		texture_resolution = clampi(value, 0, 4096)
		_refresh()

## whether the player can stand on this ground.
@export var solid := true:
	set(value):
		solid = value
		_refresh()


func _ready() -> void:
	_ensure_heights()
	_refresh()


## makes sure the height field has the size the grid needs.
func _ensure_heights() -> void:
	var needed := (resolution + 1) * (resolution + 1)
	if heights.size() != needed:
		var next := PackedFloat32Array()
		next.resize(needed)
		for i in needed:
			next[i] = heights[i] if i < heights.size() else 0.0
		heights = next


## the height of one grid corner, in the range zero to one.
func height_at(ix: int, iz: int) -> float:
	var edge := resolution + 1
	var x := clampi(ix, 0, resolution)
	var z := clampi(iz, 0, resolution)
	if heights.size() != edge * edge:
		return 0.0
	return heights[z * edge + x]


## sculpts around a point in the terrain's local space.
##
## [param radius] is in metres, [param strength] is the amount of the brush and
## [param mode] is one of [enum Brush]. returns true when any corner changed.
func sculpt(local_point: Vector3, radius: float, strength: float,
		mode: int = Brush.RAISE) -> bool:
	if radius <= 0.0 or strength <= 0.0:
		return false
	_ensure_heights()
	var edge := resolution + 1
	var half_x := size.x * 0.5
	var half_z := size.z * 0.5
	var cx := (local_point.x + half_x) / maxf(size.x, 0.001) * float(resolution)
	var cz := (local_point.z + half_z) / maxf(size.z, 0.001) * float(resolution)
	var cell_x := size.x / float(resolution)
	var cell_z := size.z / float(resolution)
	var radius_x := radius / maxf(cell_x, 0.001)
	var radius_z := radius / maxf(cell_z, 0.001)
	var center_height := 0.0
	var center_x := clampi(int(round(cx)), 0, resolution)
	var center_z := clampi(int(round(cz)), 0, resolution)
	center_height = heights[center_z * edge + center_x]
	var before := heights.duplicate()
	for iz in range(maxi(0, int(floor(cz - radius_z))),
			mini(resolution, int(ceil(cz + radius_z))) + 1):
		for ix in range(maxi(0, int(floor(cx - radius_x))),
				mini(resolution, int(ceil(cx + radius_x))) + 1):
			var dx := (float(ix) - cx) / maxf(radius_x, 0.001)
			var dz := (float(iz) - cz) / maxf(radius_z, 0.001)
			var distance := sqrt(dx * dx + dz * dz)
			if distance > 1.0:
				continue
			var falloff := 1.0 - distance
			falloff = falloff * falloff
			var index := iz * edge + ix
			var value := heights[index]
			match mode:
				Brush.LOWER:
					value -= strength * falloff
				Brush.SMOOTH:
					value = lerpf(value, _average_neighbor(ix, iz), falloff)
				Brush.FLATTEN:
					value = lerpf(value, center_height, falloff)
				_:
					value += strength * falloff
			heights[index] = clampf(value, 0.0, 1.0)
	var changed := before != heights
	if changed:
		_refresh()
	return changed


## the average height of the corners around one corner.
func _average_neighbor(ix: int, iz: int) -> float:
	var edge := resolution + 1
	var total := 0.0
	var count := 0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var nx := ix + dx
			var nz := iz + dz
			if nx < 0 or nz < 0 or nx > resolution or nz > resolution:
				continue
			total += heights[nz * edge + nx]
			count += 1
	return total / float(maxi(count, 1))


## resets the height field to a flat sheet.
func reset_heights() -> void:
	heights = PackedFloat32Array()
	_ensure_heights()
	_refresh()


## rebuilds the mesh and the collision from the height field.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	if heights.size() != (resolution + 1) * (resolution + 1):
		_ensure_heights()
	var mesh := _build_mesh()
	if mesh != null:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "Mesh"
		mesh_instance.mesh = mesh
		mesh_instance.material_override = _material()
		add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
		mesh_instance.set_meta("ws_kit_generated", true)
		if solid:
			var body := StaticBody3D.new()
			body.name = "Body"
			body.collision_layer = 1
			body.collision_mask = 1
			add_child(body, false, Node.INTERNAL_MODE_BACK)
			body.set_meta("ws_kit_generated", true)
			var collision := CollisionShape3D.new()
			collision.name = "Shape"
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(mesh.get_faces())
			collision.shape = shape
			body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
			collision.set_meta("ws_kit_generated", true)


## builds the height field mesh.
func _build_mesh() -> ArrayMesh:
	var edge := resolution + 1
	var vertices := PackedVector3Array()
	vertices.resize(edge * edge)
	for iz in edge:
		for ix in edge:
			var x := (float(ix) / float(resolution) - 0.5) * size.x
			var z := (float(iz) / float(resolution) - 0.5) * size.z
			var y := heights[iz * edge + ix] * size.y
			vertices[iz * edge + ix] = Vector3(x, y, z)
	var indices := PackedInt32Array()
	for iz in resolution:
		for ix in resolution:
			var a := iz * edge + ix
			var b := a + 1
			var c := a + edge
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface_tool := SurfaceTool.new()
	surface_tool.create_from(mesh, 0)
	surface_tool.generate_normals()
	return surface_tool.commit()


## the material the terrain wears.
func _material() -> Material:
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		return Surface.make_textured_material(texture_path, texture_tint, true,
			texture_tiling, texture_resolution)
	if ResourceLoader.exists(GROUND_TEXTURE):
		return Surface.make_textured_material(GROUND_TEXTURE, texture_tint, true,
			texture_tiling, texture_resolution)
	return Surface.make_material(Color(0.3, 0.34, 0.28, 1.0))


## removes the generated children.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
