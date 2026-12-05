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
