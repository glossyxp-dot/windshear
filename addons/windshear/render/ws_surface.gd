# WindShear — the surface shader and the materials built on it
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
## the surface shader is what a surface is made of. a colour, an optional texture
## and an optional glow. the low pixel density is not in here. it is the buffer
## and wspixeldensity owns it.
##
## the art in this project is made by hand. this helper keeps a material easy to
## write. you give it a colour and tweak the result in the inspector. it behaves
## like any other material.
extends RefCounted
class_name WsSurface

## the surface shader itself
const SURFACE_SHADER := preload("res://addons/windshear/render/ws_surface.gdshader")
## the cubic skybox shader.
const CUBEMAP_SKY_SHADER := preload("res://addons/windshear/render/ws_cubemap_sky.gdshader")


## builds a material that uses the surface shader
##
## give it a colour. tweak the result in the inspector. it behaves like any other
## material.
static func make_material(albedo: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("albedo_color", albedo)
	material.set_shader_parameter("use_albedo_texture", false)
	return material


## loads a texture file, imported or not.
##
## the studio map editor can drop a raw picture into assets/textures while the
## game is running, before the Godot editor ever imports it. an imported
## resource is loaded the normal way. a raw file falls back to an image read
## straight from disk.
## when true, a texture is read straight from the file instead of the imported
## cache. the map editor's refresh cache button turns this on for one pass.
static var bypass_cache := false


static func load_texture_file(path: String, resolution: int = 0) -> Texture2D:
	if path.is_empty():
		return null
	var image: Image = null
	if not bypass_cache and ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is Texture2D:
			if resolution <= 0:
				return resource as Texture2D
			image = (resource as Texture2D).get_image()
	if image == null:
		if not FileAccess.file_exists(path):
			return null
		image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		return null
	if resolution > 0:
		if image.is_compressed():
			image.decompress()
		var target := clampi(resolution, 8, 4096)
		if image.get_width() != target or image.get_height() != target:
			image.resize(target, target, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


## builds a material that wears a texture file instead of a flat colour.
##
## the path is a texture in the project, for example a rock photographed for
## the platforms. the texture is pinned to the world so a stretched box keeps
## its scale. pass the albedo colour as a tint on top of the picture.
static func make_textured_material(texture_path: String, tint: Color = Color.WHITE,
		world_space: bool = true, tiling: float = 0.5,
		resolution: int = 0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("albedo_color", tint)
	var texture := load_texture_file(texture_path, resolution)
	if texture != null:
		material.set_shader_parameter("albedo_texture", texture)
	material.set_shader_parameter("use_albedo_texture", texture != null)
	material.set_shader_parameter("texture_world_space", world_space)
	var repeat := clampf(tiling, 0.01, 64.0)
	material.set_shader_parameter("texture_scale", Vector3.ONE * repeat)
	material.set_shader_parameter("texture_uv_scale", Vector2(repeat, repeat))
	return material


## turns a face picture drawn the way a camera sees it into the orientation
## godot's cubemap layers expect. the layer order is +X, -X, +Y, -Y, +Z, -Z.
## the side faces are mirrored and the top and bottom are flipped so the edges
## of neighbouring faces line up without seams.
static func _orient_cube_face(image: Image, layer: int) -> void:
	if layer == 2 or layer == 3:
		image.flip_y()
	else:
		image.flip_x()


## true when a sky resource can actually draw a picture.
##
## a saved skybox can lose the picture it points at while the .tres file stays
## on disk. that leaves a Sky with a material that renders black; every tool
## checks this before applying a saved sky so the fallback gradient shows.
static func sky_is_usable(sky: Sky) -> bool:
	if sky == null or sky.sky_material == null:
		return false
	var material := sky.sky_material
	if material is PanoramaSkyMaterial:
		return (material as PanoramaSkyMaterial).panorama != null
	if material is ProceduralSkyMaterial or material is PhysicalSkyMaterial:
		return true
	if material is ShaderMaterial:
		var shader_material := material as ShaderMaterial
		if shader_material.shader == null:
			return false
		if shader_material.shader == CUBEMAP_SKY_SHADER:
			var cube: Variant = shader_material.get_shader_parameter("cube_map")
			return cube is Cubemap
		return true
	return false


## loads a saved skybox and returns it only when it can draw.
##
## returns null when the file is missing, is not a Sky, or points at a picture
## that no longer loads.
static func load_usable_sky(path: String) -> Sky:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var loaded: Resource = ResourceLoader.load(path, "",
		ResourceLoader.CACHE_MODE_IGNORE)
	if not (loaded is Sky):
		return null
	var sky := loaded as Sky
	return sky if sky_is_usable(sky) else null


## builds a sky material from the six-face cubic template.
##
## the template is a 4x3 picture: the top row's last cell is the sky (+Y), the
## middle row holds front (-Z), right (+X), back (+Z), left (-X), and the bottom
## row's last cell is the ground (-Y). the other cells stay black. returns null
## when the picture cannot be read.
static func make_cubemap_sky_material(texture_path: String) -> ShaderMaterial:
	var image: Image = null
	if ResourceLoader.exists(texture_path):
		var texture := load_texture_file(texture_path)
		if texture != null:
			image = texture.get_image()
	if image == null and FileAccess.file_exists(texture_path):
		image = Image.load_from_file(ProjectSettings.globalize_path(texture_path))
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image.decompress()
	var width := image.get_width()
	var height := image.get_height()
	var face := mini(width / 4, height / 3)
	if face <= 0:
		return null
	# the cubic template layout: middle row front, right, back, left; the top
	# and bottom sit above and below the left face in the fourth column.
	var front := image.get_region(Rect2i(0, face, face, face))
	var right := image.get_region(Rect2i(face, face, face, face))
	var back := image.get_region(Rect2i(face * 2, face, face, face))
	var left := image.get_region(Rect2i(face * 3, face, face, face))
	var top := image.get_region(Rect2i(face * 3, 0, face, face))
	var bottom := image.get_region(Rect2i(face * 3, face * 2, face, face))
	var images: Array[Image] = [right, left, top, bottom, back, front]
	for i in images.size():
		_orient_cube_face(images[i], i)
	var cubemap := Cubemap.new()
	cubemap.create_from_images(images)
	var material := ShaderMaterial.new()
	material.shader = CUBEMAP_SKY_SHADER
	material.set_shader_parameter("cube_map", cubemap)
	return material


## builds a cubic sky material from six separate face images (Quake style).
##
## paths are in the order front (-Z), right (+X), back (+Z), left (-X),
## top (+Y), bottom (-Y). the cubemap layer order is right, left, top, bottom,
## back, front.
static func make_cubemap_sky_material_from_faces(front_path: String,
		right_path: String, back_path: String, left_path: String,
		top_path: String, bottom_path: String) -> ShaderMaterial:
	var source_paths: Array[String] = [front_path, right_path, back_path,
		left_path, top_path, bottom_path]
	var loaded: Array[Image] = []
	for source_path in source_paths:
		var image: Image = null
		if FileAccess.file_exists(source_path):
			image = Image.load_from_file(ProjectSettings.globalize_path(source_path))
		if (image == null or image.is_empty()) and ResourceLoader.exists(source_path):
			var texture := load_texture_file(source_path)
			if texture != null:
				image = texture.get_image()
		if image == null or image.is_empty():
			return null
		if image.is_compressed():
			image.decompress()
		loaded.append(image)
	var width := loaded[0].get_width()
	var height := loaded[0].get_height()
	if width <= 0 or height <= 0:
		return null
	var images: Array[Image] = []
	# right, left, top, bottom, back, front
	var order: Array[int] = [1, 3, 4, 5, 2, 0]
	for index in order:
		var image: Image = loaded[index]
		if image.get_width() != width or image.get_height() != height:
			image.resize(width, height, Image.INTERPOLATE_LANCZOS)
		_orient_cube_face(image, images.size())
		images.append(image)
	var cubemap := Cubemap.new()
	cubemap.create_from_images(images)
	var material := ShaderMaterial.new()
	material.shader = CUBEMAP_SKY_SHADER
	material.set_shader_parameter("cube_map", cubemap)
	return material


## every surface material below the given node
##
## the materials of a piece of the world are files in assets/materials. they are
## loaded through material_override. this walks the tree to find them.
static func materials(root: Node) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	_collect(root, found)
	return found


## walks the tree and collects the surface materials
static func _collect(node: Node, found: Array[ShaderMaterial]) -> void:
	for child in node.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null:
			var material := mesh.material_override as ShaderMaterial
			if material != null and material.shader == SURFACE_SHADER:
				found.append(material)
		_collect(child, found)
