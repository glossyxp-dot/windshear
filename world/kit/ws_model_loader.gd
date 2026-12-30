# WindShear — loads an imported model at runtime, textures and all
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
# more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the map editor imports a model while the game is running, before the Godot
## editor has had a chance to import it. this helper reads the raw file itself:
## a `.glb` or `.gltf` goes through the runtime GLTFDocument, which keeps the
## textures embedded in the file, and a `.obj` goes through a small parser that
## reads the `.mtl` next to it and its `map_Kd` texture. anything already
## imported is loaded the normal way.
extends RefCounted
class_name WSModelLoader

## the surface shader and the textured material helper.
const WsSurface := preload("res://addons/windshear/render/ws_surface.gd")


## builds the model node for a model path, or null when it cannot be read.
##
## the caller owns the returned node and adds it to the tree.
static func build(path: String) -> Node3D:
	if path.is_empty():
		return null
	var exists := FileAccess.file_exists(path) \
		or FileAccess.file_exists(ProjectSettings.globalize_path(path))
	if not exists:
		return null
	var ext := path.get_extension().to_lower()
	if ext == "glb" or ext == "gltf":
		return _from_gltf(path)
	if ext == "obj":
		return _from_obj(path)
	if ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is PackedScene:
			var instance := (resource as PackedScene).instantiate()
			return instance as Node3D
		if resource is Mesh:
			var mesh_instance := MeshInstance3D.new()
			mesh_instance.mesh = resource as Mesh
			return mesh_instance
	return null


## loads a glb or gltf with the runtime GLTFDocument, embedded textures intact.
static func _from_gltf(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var err := document.append_from_file(path, state, 0, path.get_base_dir())
	if err != OK:
		return null
	var scene := document.generate_scene(state)
	return scene as Node3D


## reads a wavefront obj into a mesh instance.
##
## positions, uvs and faces are read. normals are generated so a model without
## them still lights correctly. the companion .mtl supplies the diffuse texture.
static func _from_obj(path: String) -> Node3D:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	var verts: Array = []
	var uvs: Array = []
	var faces: Array = []
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		if parts.is_empty():
			continue
		match parts[0]:
			"v":
				if parts.size() >= 4:
					verts.append(Vector3(float(parts[1]), float(parts[2]), float(parts[3])))
			"vt":
				if parts.size() >= 3:
					uvs.append(Vector2(float(parts[1]), 1.0 - float(parts[2])))
			"f":
				var count := parts.size() - 1
				if count >= 3:
					var tri: Array = [parts[1], parts[2], parts[3]]
					faces.append(tri)
					for i in range(4, parts.size()):
						var tri2: Array = [parts[1], parts[i - 1], parts[i]]
						faces.append(tri2)
	if faces.is_empty() or verts.is_empty():
		return null

	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in faces:
		for token in tri:
			var bits := str(token).split("/", true)
			var vi := int(bits[0])
			if vi < 0:
				vi = verts.size() + vi + 1
			if vi < 1 or vi > verts.size():
				continue
			var uv := Vector2.ZERO
			if bits.size() >= 2 and not bits[1].is_empty():
				var ti := int(bits[1])
				if ti < 0:
					ti = uvs.size() + ti + 1
				if ti >= 1 and ti <= uvs.size():
					uv = uvs[ti - 1]
			tool.set_uv(uv)
			tool.add_vertex(verts[vi - 1])
	tool.generate_normals()
	var mesh := tool.commit()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	var material := _material_from_obj(text, path)
	if material != null:
		mesh_instance.material_override = material
	return mesh_instance


## finds the mtllib a obj names and builds the material from its map_Kd.
static func _material_from_obj(obj_text: String, obj_path: String) -> ShaderMaterial:
	for raw_line in obj_text.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("mtllib "):
			var mtl_rel := line.substr(7).strip_edges()
			if mtl_rel.is_empty():
				continue
			var mtl_path := obj_path.get_base_dir().path_join(mtl_rel)
			var material := _material_from_mtl(mtl_path)
			if material != null:
				return material
	return null


## reads a diffuse texture out of an mtl file.
static func _material_from_mtl(mtl_path: String) -> ShaderMaterial:
	if not FileAccess.file_exists(mtl_path):
		return null
	var text := FileAccess.get_file_as_string(mtl_path)
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if not line.begins_with("map_Kd"):
			continue
		var rest := line.substr(6).strip_edges()
		if rest.is_empty():
			continue
		if rest.begins_with("\"") and rest.ends_with("\"") and rest.length() >= 2:
			rest = rest.substr(1, rest.length() - 2)
		var texture_path := mtl_path.get_base_dir().path_join(rest)
		var texture := WsSurface.load_texture_file(texture_path)
		if texture == null:
			# the importer may have flattened a ../ or absolute map_Kd path
			# into the same folder as the model.
			texture_path = mtl_path.get_base_dir().path_join(rest.get_file())
			texture = WsSurface.load_texture_file(texture_path)
		if texture == null:
			continue
		var material := ShaderMaterial.new()
		material.shader = WsSurface.SURFACE_SHADER
		material.set_shader_parameter("albedo_color", Color.WHITE)
		material.set_shader_parameter("albedo_texture", texture)
		material.set_shader_parameter("use_albedo_texture", true)
		material.set_shader_parameter("texture_world_space", false)
		return material
	return null
