# WindShear — a block of level geometry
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
## a piece of the room: a floor, a wall, a platform or a ramp.
##
## the shape is a property, not a mesh somebody modelled. you drop the piece in
## the room and type a number into the Inspector. the geometry follows, in the
## editor and in the game. there is no mesh file to open and no modelling tool in
## the loop.
##
## the mesh and the collision are generated when the piece loads. they are
## internal children. they never appear in the scene tree. they never end up in
## the saved scene. the scene file stays a handful of numbers that you can read at
## a glance.
@tool
extends Node3D
class_name WSKitBlock

## the surface shader and the materials built on it.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")

## what shape this piece is.
enum Shape {
	FLOOR,
	WALL,
	PLATFORM,
	RAMP,
	WEDGE,
	CYLINDER,
	ARCH,
	STAIRS,
	HOLLOW_ROOM,
}

## which of the four materials this piece wears
enum Palette {
	SURFACE,
	DEEP,
	CHARCOAL,
	GLOW,
}

## the materials a piece can wear.
const MATERIALS := {
	Palette.SURFACE: preload("res://assets/materials/surface.tres"),
	Palette.DEEP: preload("res://assets/materials/deep.tres"),
	Palette.CHARCOAL: preload("res://assets/materials/charcoal.tres"),
	Palette.GLOW: preload("res://assets/materials/glow.tres"),
}

## the smallest size a piece can have. anything thinner than this and the
## player falls through it.
const MIN_SIZE := 0.05

## the rock the platforms wear by default.
const PLATFORM_TEXTURE := "res://assets/textures/platform_rock.jpg"

## what shape this piece is. changing it changes what the size means.
@export var shape: Shape = Shape.FLOOR:
	set(value):
		shape = value
		_refresh()

## the size of the piece in metres.
##
## for the ramp this is the width, the thickness and the horizontal run. the
## height of the ramp is its own number.
@export var size: Vector3 = Vector3(8.0, 1.0, 8.0):
	set(value):
		size = Vector3(
			maxf(value.x, MIN_SIZE),
			maxf(value.y, MIN_SIZE),
			maxf(value.z, MIN_SIZE))
		_refresh()

## how high the ramp goes, in metres. only the ramp and wedge read this.
@export var ramp_rise := 3.0:
	set(value):
		ramp_rise = maxf(value, 0.0)
		_refresh()

## how many steps a staircase has.
@export_range(2, 48, 1) var steps := 6:
	set(value):
		steps = clampi(value, 2, 48)
		_refresh()

## which material this piece wears.
@export var palette: Palette = Palette.SURFACE:
	set(value):
		palette = value
		_refresh()

## a texture file the piece wears instead of the flat material colour.
##
## when set, the piece draws the picture on top of its palette colour, pinned
## to the world so a stretched box keeps its scale. platforms wear the rock.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## how many times the texture repeats, compared with its default scale.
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

## whether the player can stand on this piece.
@export var solid := true:
	set(value):
		solid = value
		_refresh()

## whether the piece uses the in-editor procedural material below.
@export var custom_material := false:
	set(value):
		custom_material = value
		_refresh()

## procedural material surface controls.
@export var material_color := Color(0.48, 0.53, 0.59, 1.0):
	set(value):
		material_color = value
		_refresh()
@export_range(0.0, 1.0, 0.01) var material_roughness := 0.75:
	set(value):
		material_roughness = clampf(value, 0.0, 1.0)
		_refresh()
@export_range(0.0, 1.0, 0.01) var material_metallic := 0.0:
	set(value):
		material_metallic = clampf(value, 0.0, 1.0)
		_refresh()
@export var material_emission := Color(0.0, 0.0, 0.0, 1.0):
	set(value):
		material_emission = value
		_refresh()
@export_range(0.0, 16.0, 0.1) var material_emission_energy := 1.0:
	set(value):
		material_emission_energy = maxf(value, 0.0)
		_refresh()
@export var material_uv_scale := Vector2(1.0, 1.0):
	set(value):
		material_uv_scale = value
		_refresh()
@export var material_uv_offset := Vector2.ZERO:
	set(value):
		material_uv_offset = value
		_refresh()
@export var material_uv_rotation := 0.0:
	set(value):
		material_uv_rotation = value
		_refresh()
@export var material_triplanar := false:
	set(value):
		material_triplanar = value
		_refresh()


func _ready() -> void:
	_refresh()


## hides the properties that do not belong to the current shape.
func _validate_property(property: Dictionary) -> void:
	var name := str(property.get("name", ""))
	if name == "ramp_rise" and shape != Shape.RAMP:
		property["usage"] = PROPERTY_USAGE_NO_EDITOR


## rebuilds the mesh and the collision from the current numbers.
##
## the children are internal, so the scene tree stays readable and the saved
## scene stays small.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	match shape:
		Shape.RAMP:
			_build_ramp()
		Shape.WEDGE:
			_build_wedge()
		Shape.CYLINDER:
			_build_cylinder()
		Shape.ARCH:
			_build_arch()
		Shape.STAIRS:
			_build_stairs()
		Shape.HOLLOW_ROOM:
			_build_hollow_room()
		_:
			_build_box(size, Vector3.ZERO, 0.0)


## removes the generated children.
##
## the flag matters. the mesh and the body are internal children, and the
## plain list does not show them.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()


## builds a box at the given size, offset and rotation.
func _build_box(box_size: Vector3, offset: Vector3, tilt: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	mesh_instance.mesh = BoxMesh.new()
	(mesh_instance.mesh as BoxMesh).size = box_size
	mesh_instance.material_override = _material_for(palette)
	mesh_instance.position = offset
	if not is_zero_approx(tilt):
		mesh_instance.rotation.x = tilt
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_kit_generated", true)

	if not solid:
		return

	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	body.set_meta("ws_kit_generated", true)

	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	var box := BoxShape3D.new()
	box.size = box_size
	collision.shape = box
	collision.position = offset
	if not is_zero_approx(tilt):
		collision.rotation.x = tilt
	body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
	collision.set_meta("ws_kit_generated", true)


## builds the ramp: a slab tilted so its top face is the slope.
##
## the low end sits on the floor at the origin. the ramp climbs towards positive
## z. a designer can place one and see which way it goes.
func _build_ramp() -> void:
	var run := size.z
	var rise := maxf(ramp_rise, 0.0)
	var thickness := size.y
	var width := size.x

	# a slope of zero is a flat slab, and a slope of nothing at all is a
	# degenerate triangle. both are floors.
	if rise <= 0.0:
		_build_box(Vector3(width, thickness, run), Vector3.ZERO, 0.0)
		return

	var slope_length := sqrt(run * run + rise * rise)
	var angle := atan2(rise, run)
	var cosine := run / slope_length
	var sine := rise / slope_length

	# where the middle of the slab goes so the low end of its underside
	# lands on the floor at the origin.
	var offset := Vector3(
		0.0,
		thickness * cosine * 0.5 + rise * 0.5,
		-thickness * sine * 0.5 + run * 0.5)

	_build_box(Vector3(width, thickness, slope_length), offset, -angle)


## a triangular wedge with a flat top and sloped front.
func _build_wedge() -> void:
	var rise := maxf(ramp_rise, 0.0)
	if rise <= 0.0:
		_build_box(size, Vector3.ZERO, 0.0)
		return
	var prism := PrismMesh.new()
	prism.size = Vector3(size.x, rise, size.z)
	prism.left_to_right = 1.0
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = prism
	mesh_instance.material_override = _material_for(palette)
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_kit_generated", true)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 1
		add_child(body, false, Node.INTERNAL_MODE_BACK)
		body.set_meta("ws_kit_generated", true)
		var collision := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		var hx := size.x * 0.5
		var hz := size.z * 0.5
		shape.points = PackedVector3Array([
			Vector3(-hx, -rise * 0.5, -hz), Vector3(hx, -rise * 0.5, -hz),
			Vector3(-hx, -rise * 0.5, hz), Vector3(-hx, rise * 0.5, hz),
		])
		collision.shape = shape
		body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
		collision.set_meta("ws_kit_generated", true)


## a stand-alone cylinder with a matching cylinder collider.
func _build_cylinder() -> void:
	var radius := maxf(size.x, size.z) * 0.5
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = size.y
	mesh.radial_segments = 20
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material_for(palette)
	add_child(mesh_instance, false, Node.INTERNAL_MODE_BACK)
	mesh_instance.set_meta("ws_kit_generated", true)
	if not solid:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	body.set_meta("ws_kit_generated", true)
	var collision := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = size.y
	collision.shape = cylinder
	body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
	collision.set_meta("ws_kit_generated", true)


## two pillars and a lintel forming a walk-through arch.
func _build_arch() -> void:
	var pillar_width := maxf(size.x * 0.22, 0.1)
	var pillar_height := size.y * 0.78
	var pillar_x := (size.x - pillar_width) * 0.5
	var side := Vector3(pillar_width, pillar_height, size.z)
	_build_box(side, Vector3(-pillar_x, -size.y * 0.5 + pillar_height * 0.5, 0.0), 0.0)
	_build_box(side, Vector3(pillar_x, -size.y * 0.5 + pillar_height * 0.5, 0.0), 0.0)
	_build_box(Vector3(size.x, size.y - pillar_height, size.z),
		Vector3(0.0, size.y * 0.5 - (size.y - pillar_height) * 0.5, 0.0), 0.0)


## a staircase climbing the local positive z direction.
func _build_stairs() -> void:
	var count := maxi(steps, 2)
	var step_h := size.y / float(count)
	var step_d := size.z / float(count)
	var was_solid := solid
	solid = false
	for i in count:
		var step_height := step_h * float(i + 1)
		_build_box(Vector3(size.x, step_height, step_d),
			Vector3(0.0, -size.y * 0.5 + step_height * 0.5,
				-size.z * 0.5 + step_d * (float(i) + 0.5)), 0.0)
	solid = was_solid
	if was_solid:
		# one smooth invisible ramp collider across the steps: the camera rides
		# a slope instead of bumping up every stair edge.
		var body := StaticBody3D.new()
		body.name = "SlopeBody"
		body.collision_layer = 1
		body.collision_mask = 1
		add_child(body, false, Node.INTERNAL_MODE_BACK)
		body.set_meta("ws_kit_generated", true)
		var collision := CollisionShape3D.new()
		collision.name = "SlopeShape"
		var slope := BoxShape3D.new()
		var run := maxf(size.z, MIN_SIZE)
		var rise := maxf(size.y, 0.0)
		var slope_length := sqrt(run * run + rise * rise)
		slope.size = Vector3(size.x, 0.12, slope_length)
		collision.shape = slope
		collision.rotation.x = -atan2(rise, run)
		body.add_child(collision, false, Node.INTERNAL_MODE_BACK)
		collision.set_meta("ws_kit_generated", true)


## a hollow shell: floor, ceiling and four walls around an open interior.
func _build_hollow_room() -> void:
	var wall := minf(minf(size.x, size.y), size.z) * 0.06
	if wall <= 0.0:
		wall = MIN_SIZE
	_build_box(Vector3(size.x, wall, size.z),
		Vector3(0.0, -size.y * 0.5 + wall * 0.5, 0.0), 0.0)
	_build_box(Vector3(size.x, wall, size.z),
		Vector3(0.0, size.y * 0.5 - wall * 0.5, 0.0), 0.0)
	_build_box(Vector3(wall, size.y, size.z),
		Vector3(-size.x * 0.5 + wall * 0.5, 0.0, 0.0), 0.0)
	_build_box(Vector3(wall, size.y, size.z),
		Vector3(size.x * 0.5 - wall * 0.5, 0.0, 0.0), 0.0)
	_build_box(Vector3(size.x, size.y, wall),
		Vector3(0.0, 0.0, -size.z * 0.5 + wall * 0.5), 0.0)
	_build_box(Vector3(size.x, size.y, wall),
		Vector3(0.0, 0.0, size.z * 0.5 - wall * 0.5), 0.0)


## picks the material a piece wears.
##
## a texture path wins over the flat palette colour. the texture is pinned to
## the world so a stretched block keeps its scale.
func _material_for(which: Palette) -> Material:
	if custom_material:
		var custom := StandardMaterial3D.new()
		custom.albedo_color = material_color
		custom.roughness = material_roughness
		custom.metallic = material_metallic
		custom.emission_enabled = material_emission.r > 0.001 \
			or material_emission.g > 0.001 or material_emission.b > 0.001
		custom.emission = material_emission
		custom.emission_energy_multiplier = material_emission_energy
		custom.uv1_scale = Vector3(material_uv_scale.x, material_uv_scale.y, 1.0)
		custom.uv1_offset = Vector3(material_uv_offset.x, material_uv_offset.y, 0.0)
		custom.uv1_triplanar = material_triplanar
		custom.uv1_rotation = material_uv_rotation
		return custom
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		return Surface.make_textured_material(texture_path, texture_tint, true,
			texture_tiling, texture_resolution)
	if shape == Shape.PLATFORM and which == Palette.SURFACE \
			and ResourceLoader.exists(PLATFORM_TEXTURE):
		return Surface.make_textured_material(PLATFORM_TEXTURE, texture_tint, true,
			texture_tiling, texture_resolution)
	return MATERIALS[which]
