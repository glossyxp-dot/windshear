# WindShear — a particle effect a designer put in the room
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
## a particle emitter in the room: dust, sparks, wind, smoke, fire, artillery,
## tracers or rain.
##
## the map editor places it and edits its numbers. the game and the studio play
## it. the emitter and its material are internal children, so they never end up
## in the saved scene and the scene file stays a handful of numbers.
@tool
extends Node3D
class_name WSKitParticles

## the surface helper, for loading a particle texture if one is set.
const WsSurface := preload("res://addons/windshear/render/ws_surface.gd")
## how wide a streak particle is next to its length.
const STREAK_WIDTH_RATIO := 0.09

## the kind of effect this node makes.
enum Effect {
	DUST,
	SPARKS,
	WIND,
	SMOKE,
	FIRE,
	ARTILLERY,
	TRACERS,
	RAIN,
}

## good starting numbers for a freshly dropped effect, keyed by field name.
static func defaults_for(effect_kind: int) -> Dictionary:
	if effect_kind == Effect.RAIN:
		return {
			"amount": 420,
			"lifetime": 1.05,
			"speed": 12.0,
			"size": 0.55,
			"emission_radius": 2.5,
			"color": Color(0.75, 0.85, 1.0, 0.55),
			"gravity": Vector3(0.0, -2.0, 0.0),
		}
	if effect_kind == Effect.TRACERS:
		return {
			"amount": 28,
			"lifetime": 0.65,
			"speed": 18.0,
			"size": 0.3,
			"emission_radius": 0.15,
			"color": Color(1.0, 0.78, 0.35, 0.9),
			"gravity": Vector3.ZERO,
		}
	return {}

## the look of the effect. changing it rebuilds the emitter.
@export var effect: Effect = Effect.DUST:
	set(value):
		effect = value
		_refresh()

## how many particles are alive at once.
@export_range(1, 512, 1) var amount := 24:
	set(value):
		amount = maxi(value, 1)
		_refresh()

## how long a particle lives, in seconds.
@export var lifetime := 1.4:
	set(value):
		lifetime = maxf(value, 0.05)
		_refresh()

## how fast a particle leaves the emitter, in metres per second.
@export var speed := 0.6:
	set(value):
		speed = maxf(value, 0.0)
		_refresh()

## how big a particle is, in metres.
@export var size := 0.12:
	set(value):
		size = maxf(value, 0.005)
		_refresh()

## how far around the emitter a particle starts, in metres.
@export var emission_radius := 0.3:
	set(value):
		emission_radius = maxf(value, 0.0)
		_refresh()

## the tint of the particles.
@export var color := Color(0.75, 0.75, 0.72, 0.7):
	set(value):
		color = value
		_refresh()

## an optional picture for each particle.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## the particle decal's target resolution in pixels. zero keeps its own size.
@export var texture_resolution := 0:
	set(value):
		texture_resolution = clampi(value, 0, 4096)
		_refresh()

## whether the emitter is running.
@export var emitting := true:
	set(value):
		emitting = value
		_refresh()

## extra acceleration on every particle, in metres per second squared.
@export var gravity := Vector3(0.0, -0.4, 0.0):
	set(value):
		gravity = value
		_refresh()

## visual logic wiring: target node name and the action it runs.
@export_category("Trigger wiring")
@export var trigger_target := ""
@export var trigger_action := ""
@export var trigger_value := ""


func _ready() -> void:
	_refresh()


## rebuilds the emitter from the current numbers.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	var emitter := GPUParticles3D.new()
	emitter.name = "Particles"
	emitter.amount = maxi(amount, 1)
	emitter.lifetime = maxf(lifetime, 0.05)
	emitter.emitting = emitting
	emitter.local_coords = false
	emitter.process_material = _build_process_material()
	emitter.draw_pass_1 = _build_draw_pass()
	var extent := maxf(emission_radius, 0.5) + maxf(speed, 0.5) * lifetime + 2.0
	emitter.visibility_aabb = AABB(
		Vector3(-extent, -extent, -extent),
		Vector3(extent * 2.0, extent * 2.0, extent * 2.0))
	add_child(emitter, false, Node.INTERNAL_MODE_BACK)
	emitter.set_meta("ws_kit_generated", true)


## true for effects drawn as streaks along their direction of travel.
func _is_streak_effect() -> bool:
	return effect == Effect.RAIN or effect == Effect.TRACERS


## the process material: direction, spread, speed and gravity for each effect.
func _build_process_material() -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = maxf(emission_radius, 0.0)
	material.initial_velocity_min = speed * 0.7
	material.initial_velocity_max = speed * 1.3
	material.gravity = gravity
	material.scale_min = size * 0.8
	material.scale_max = size * 1.2
	material.color = color
	match effect:
		Effect.SPARKS:
			material.direction = Vector3(0.0, 1.0, 0.0)
			material.spread = 55.0
			material.gravity = gravity + Vector3(0.0, -6.0, 0.0)
		Effect.WIND:
			material.direction = Vector3(0.0, 0.0, -1.0)
			material.spread = 18.0
			material.gravity = gravity
		Effect.SMOKE:
			material.direction = Vector3(0.0, 1.0, 0.0)
			material.spread = 25.0
			material.gravity = gravity + Vector3(0.0, 0.25, 0.0)
		Effect.FIRE:
			material.direction = Vector3(0.0, 1.0, 0.0)
			material.spread = 20.0
			material.gravity = gravity + Vector3(0.0, 1.2, 0.0)
		Effect.ARTILLERY:
			material.direction = Vector3(0.0, 1.0, 0.0)
			material.spread = 38.0
			material.gravity = gravity + Vector3(0.0, 0.12, 0.0)
		Effect.TRACERS:
			material.direction = Vector3(0.0, 0.0, -1.0)
			material.spread = 5.0
			material.gravity = gravity
			material.scale_min = maxf(size * 0.6, 0.01)
			material.scale_max = maxf(size * 0.9, 0.01)
		Effect.RAIN:
			material.direction = Vector3(0.0, -1.0, 0.0)
			material.spread = 4.0
			material.gravity = gravity + Vector3(0.0, -2.0, 0.0)
			material.particle_flag_align_y = true
		_:
			material.direction = Vector3(0.0, 1.0, 0.0)
			material.spread = 45.0
			material.gravity = gravity
	if effect == Effect.TRACERS:
		material.particle_flag_align_y = true
	return material


## the mesh every particle is drawn with. soft effects face the camera, while
## rain and tracers are thin boxes lined up with their flight direction so a
## streak never turns to stare at the player.
func _build_draw_pass() -> Mesh:
	var mesh: PrimitiveMesh
	if _is_streak_effect():
		var box := BoxMesh.new()
		box.size = Vector3(STREAK_WIDTH_RATIO, 1.0, STREAK_WIDTH_RATIO)
		mesh = box
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 1.0)
		mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _is_streak_effect():
		material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	if not texture_path.is_empty():
		var texture := WsSurface.load_texture_file(texture_path, texture_resolution)
		if texture != null:
			material.albedo_texture = texture
	if material.albedo_texture == null:
		material.albedo_texture = _soft_sprite()
	mesh.material = material
	return mesh


## a soft round puff for smoke, dust and fire. generated so every particle
## effect in every tool gets the same smooth billboard instead of a square.
func _soft_sprite() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.55),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var sprite := GradientTexture2D.new()
	sprite.gradient = gradient
	sprite.width = 64
	sprite.height = 64
	sprite.fill = GradientTexture2D.FILL_RADIAL
	sprite.fill_from = Vector2(0.5, 0.5)
	sprite.fill_to = Vector2(1.0, 0.5)
	return sprite


## removes the generated emitter.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
