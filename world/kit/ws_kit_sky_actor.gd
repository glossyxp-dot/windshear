# WindShear — a file-driven animated actor that lives in the sky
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
## a blank, file-driven actor that lives in the sky. the map editor drops it
## as a normal piece; every visual and sound comes from the files chosen for
## it or from the behavior picked for it. nothing is drawn or played until
## those files or behavior are set. every generated node is internal, so the
## saved scene keeps only the actor's numbers and paths.
##
## the actor can perform four behaviors, and every number is editable:
## [br]- [b]flyby[/b]: a model crosses the sky on a timed path, with an
##   optional afterburner particle plume;
## [br]- [b]gunfire[/b]: tracer rounds fire on a rate, either continuously or
##   in bursts, with an optional muzzle flash, tracer picture and sound file;
## [br]- [b]explosion[/b]: a timed burst of particles, with an optional
##   picture and sound file;
## [br]- [b]orbit[/b]: a model circles the actor origin facing along the
##   circle, with an optional afterburner.
@tool
extends Node3D
class_name WSKitSkyActor

## the surface helper, for loading textures and the soft fallback sprite.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the runtime model loader, for glb, gltf and obj model files.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")

## what the actor does.
enum Kind {
	FLYBY,
	GUNFIRE,
	EXPLOSION,
	ORBIT,
}

## how gunfire is timed.
enum FireMode {
	CONTINUOUS,
	BURSTS,
}

## the behavior names in enum order, for dropdowns and actor files.
const KIND_NAMES := ["flyby", "gunfire", "explosion", "orbit"]
## the gunfire timing names in enum order.
const FIRE_MODE_NAMES := ["continuous", "bursts"]

## an imported model file. leave empty for an actor that draws nothing.
@export_file("*.glb", "*.gltf", "*.obj") var model_path := "":
	set(value):
		model_path = value
		_refresh()
## how big the model is drawn.
@export var model_scale := 1.0:
	set(value):
		model_scale = maxf(value, 0.01)
		_refresh()
## degrees added to the model's orientation, for lining its nose up with the
## flight path. only the model is turned; the path stays along the local X.
@export var model_rotation_degrees := Vector3.ZERO:
	set(value):
		model_rotation_degrees = value
		_refresh()

## the behavior the actor plays.
@export var kind: Kind = Kind.FLYBY:
	set(value):
		kind = value
		_refresh()

## an optional audio file played while the actor is on screen.
@export_file("*.ogg", "*.wav", "*.mp3") var sound_path := "":
	set(value):
		sound_path = value
		_refresh()
## the volume of the sound file in decibels.
@export_range(-40.0, 12.0, 0.5) var sound_volume_db := -8.0:
	set(value):
		sound_volume_db = value
		_refresh()
## the playback pitch of the sound file.
@export_range(0.1, 4.0, 0.05) var sound_pitch := 1.0:
	set(value):
		sound_pitch = clampf(value, 0.1, 4.0)
		_refresh()
## whether the sound file starts again whenever it ends during a pass or orbit.
@export var sound_loop := true:
	set(value):
		sound_loop = value
		_refresh()

## a tint multiplied onto the model's materials. white leaves the file alone.
@export var color := Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		color = value
		_refresh()

## how far either side of the origin the flyby travels, in metres.
@export var travel := 90.0:
	set(value):
		travel = maxf(value, 2.0)
		_refresh()
## how long one flyby pass takes from one end to the other, in seconds.
@export var travel_duration := 4.5:
	set(value):
		travel_duration = maxf(value, 0.05)
		_refresh()
## how long to wait between passes or explosion bursts, in seconds.
@export var interval := 3.0:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()
## how high the straight flyby path arcs at the middle of a pass, in metres.
@export var arc_height := 0.0:
	set(value):
		arc_height = value
		_refresh()
## whether the actor is playing.
@export var playing := true:
	set(value):
		playing = value
		_refresh()

## whether the actor or its afterburner sways up and down and side to side.
@export var swing_enabled := true:
	set(value):
		swing_enabled = value
		_refresh()
## how far the swing reaches vertically, in metres.
@export var swing_height := 2.0:
	set(value):
		swing_height = maxf(value, 0.0)
		_refresh()
## how far the swing reaches sideways, in metres.
@export var swing_width := 1.0:
	set(value):
		swing_width = maxf(value, 0.0)
		_refresh()
## how fast the swing moves, in radians per second.
@export var swing_speed := 1.5:
	set(value):
		swing_speed = maxf(value, 0.05)
		_refresh()

## how far the orbit path reaches from the actor origin, in metres.
@export var orbit_radius := 18.0:
	set(value):
		orbit_radius = maxf(value, 0.1)
		_refresh()
## how high above the actor origin the orbit path sits, in metres.
@export var orbit_height := 0.0:
	set(value):
		orbit_height = value
		_refresh()
## how fast the model circles the origin, in degrees per second.
@export var orbit_speed := 45.0:
	set(value):
		orbit_speed = maxf(value, 0.0)
		_refresh()

## whether gunfire fires continuously or in bursts.
@export var fire_mode: FireMode = FireMode.CONTINUOUS:
	set(value):
		fire_mode = value
		_refresh()
## rounds fired per second while firing.
@export var rate_of_fire := 8.0:
	set(value):
		rate_of_fire = clampf(value, 0.5, 60.0)
		_refresh()
## how many rounds are in one burst.
@export var burst_count := 6:
	set(value):
		burst_count = clampi(value, 1, 32)
		_refresh()
## seconds of quiet between bursts.
@export var burst_pause := 2.0:
	set(value):
		burst_pause = maxf(value, 0.0)
		_refresh()
## how far each tracer round travels before it disappears, in metres.
@export var gunfire_range := 90.0:
	set(value):
		gunfire_range = maxf(value, 1.0)
		_refresh()
## how fast each tracer round flies, in metres per second.
@export var tracer_speed := 60.0:
	set(value):
		tracer_speed = maxf(value, 0.5)
		_refresh()
## how long each tracer streak is, in metres.
@export var tracer_length := 3.0:
	set(value):
		tracer_length = maxf(value, 0.05)
		_refresh()
## how thick each tracer streak is, in metres.
@export var tracer_width := 0.08:
	set(value):
		tracer_width = maxf(value, 0.005)
		_refresh()
## the cone the rounds fan out in, in degrees.
@export var tracer_spread := 2.0:
	set(value):
		tracer_spread = clampf(value, 0.0, 90.0)
		_refresh()
## the colour of the tracer rounds and muzzle flash.
@export var tracer_color := Color(1.0, 0.78, 0.35, 1.0):
	set(value):
		tracer_color = value
		_refresh()
## an optional picture for the tracer streaks.
@export_file("*.jpg", "*.jpeg", "*.png", "*.webp") var tracer_texture_path := "":
	set(value):
		tracer_texture_path = value
		_refresh()
## whether a flash glows at the muzzle while the gunfire fires.
@export var muzzle_flash_enabled := true:
	set(value):
		muzzle_flash_enabled = value
		_refresh()

## an optional picture for the explosion particles.
@export_file("*.jpg", "*.jpeg", "*.png", "*.webp") var blast_texture_path := "":
	set(value):
		blast_texture_path = value
		_refresh()
## the tint of the explosion particles.
@export var blast_color := Color(1.0, 0.62, 0.25, 1.0):
	set(value):
		blast_color = value
		_refresh()
## how many explosion particles are born in one burst.
@export var blast_amount := 42:
	set(value):
		blast_amount = clampi(value, 1, 512)
		_refresh()
## how long each explosion particle lives, in seconds.
@export var blast_lifetime := 0.9:
	set(value):
		blast_lifetime = maxf(value, 0.05)
		_refresh()
## how fast an explosion particle leaves the centre, in metres per second.
@export var blast_speed := 6.0:
	set(value):
		blast_speed = maxf(value, 0.0)
		_refresh()
## how big an explosion particle is, in metres.
@export var blast_size := 1.4:
	set(value):
		blast_size = maxf(value, 0.01)
		_refresh()
## the cone of the explosion burst, in degrees. 180 is a full sphere.
@export var blast_spread := 180.0:
	set(value):
		blast_spread = clampf(value, 0.0, 360.0)
		_refresh()
## how far around the centre an explosion particle starts, in metres.
@export var blast_radius := 0.25:
	set(value):
		blast_radius = maxf(value, 0.0)
		_refresh()
## extra acceleration on every explosion particle, in metres per second squared.
@export var blast_gravity := Vector3.ZERO:
	set(value):
		blast_gravity = value
		_refresh()

## whether the jet's exhaust emits particles.
@export var afterburner_enabled := false:
	set(value):
		afterburner_enabled = value
		_refresh()
## an optional picture for the afterburner particles. a soft glow is used when
## this is empty or cannot be read.
@export_file("*.jpg", "*.jpeg", "*.png", "*.webp") var afterburner_texture_path := "":
	set(value):
		afterburner_texture_path = value
		_refresh()
## where the exhaust sits on the model, in model space, before model scale and
## model rotation are applied.
@export var afterburner_offset := Vector3(-3.4, 0.0, 0.0):
	set(value):
		afterburner_offset = value
		_refresh()
## the tint of the exhaust particles.
@export var afterburner_color := Color(1.0, 0.55, 0.18, 1.0):
	set(value):
		afterburner_color = Color(
			clampf(value.r, 0.0, 1.0), clampf(value.g, 0.0, 1.0),
			clampf(value.b, 0.0, 1.0), clampf(value.a, 0.0, 1.0))
		_refresh()
## how many exhaust particles are alive at once.
@export var afterburner_amount := 48:
	set(value):
		afterburner_amount = clampi(value, 1, 512)
		_refresh()
## how long each exhaust particle lives, in seconds.
@export var afterburner_lifetime := 0.55:
	set(value):
		afterburner_lifetime = maxf(value, 0.05)
		_refresh()
## how fast an exhaust particle leaves the nozzle, in metres per second.
@export var afterburner_speed := 8.0:
	set(value):
		afterburner_speed = maxf(value, 0.0)
		_refresh()
## how big an exhaust particle is, in metres.
@export var afterburner_size := 0.55:
	set(value):
		afterburner_size = maxf(value, 0.01)
		_refresh()
## the cone of the exhaust plume, in degrees.
@export var afterburner_spread := 12.0:
	set(value):
		afterburner_spread = clampf(value, 0.0, 180.0)
		_refresh()
## how far around the nozzle an exhaust particle starts, in metres.
@export var afterburner_radius := 0.12:
	set(value):
		afterburner_radius = maxf(value, 0.0)
		_refresh()
## extra acceleration on every exhaust particle, in metres per second squared.
@export var afterburner_gravity := Vector3.ZERO:
	set(value):
		afterburner_gravity = value
		_refresh()

## the current crossing speed in metres per second, derived from [member travel]
## and [member travel_duration]. setting it retimes the pass to that speed.
var speed: float:
	get:
		return (travel * 2.0) / maxf(travel_duration, 0.05)
	set(value):
		travel_duration = maxf((travel * 2.0) / maxf(value, 0.1), 0.05)

## visual logic wiring: target node name and the action it runs.
@export_category("Trigger wiring")
@export var trigger_target := ""
@export var trigger_action := ""
@export var trigger_value := ""

var _time := 0.0
var _fire_acc := 0.0
var _burst_cycle := -1
var _burst_cycle_shots := 0
var _blast_cycle := -1
var _shot_counter := 0
var _suspend_refresh := false
var _root: Node3D
var _model_pivot: Node3D
var _emitter: GPUParticles3D
var _blast: GPUParticles3D
var _muzzle_flash: MeshInstance3D
var _tracers_root: Node3D
var _shots: Array = []
var _audio: AudioStreamPlayer3D
var _has_model := false
var _was_running := false


func _ready() -> void:
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if not playing:
		if _audio != null and _audio.playing:
			_audio.stop()
		if _emitter != null and _emitter.emitting:
			_emitter.emitting = false
		_stop_effects()
		_was_running = false
		return
	_time += delta
	_animate(delta)


## true when the chosen model file was read and is being drawn.
func has_model() -> bool:
	return _has_model


## true when the actor currently has tracer rounds in flight.
func has_shots() -> bool:
	return not _shots.is_empty()


## suspends rebuilding while several properties are edited together.
func begin_edit() -> void:
	_suspend_refresh = true


## rebuilds once after a group of property edits.
func end_edit() -> void:
	_suspend_refresh = false
	_refresh()


## rebuilds the generated model, effects and sound from the current files and
## numbers.
func _refresh() -> void:
	if _suspend_refresh or not is_inside_tree():
		return
	_clear()
	_root = Node3D.new()
	_root.name = "Generated"
	_root.set_meta("ws_sky_generated", true)
	add_child(_root, false, Node.INTERNAL_MODE_BACK)
	_model_pivot = Node3D.new()
	_model_pivot.name = "Model"
	_model_pivot.rotation_degrees = model_rotation_degrees
	_model_pivot.set_meta("ws_sky_generated", true)
	_root.add_child(_model_pivot)
	_build_model()
	_build_afterburner()
	_build_blast()
	_build_gunfire()
	_build_audio()
	_was_running = false
	_fire_acc = 0.0
	_burst_cycle = -1
	_burst_cycle_shots = 0
	_blast_cycle = -1
	_shot_counter = 0
	_animate(0.0)


## builds the model pivot and loads the chosen model file into it.
func _build_model() -> void:
	_has_model = false
	if model_path.is_empty():
		return
	var model := ModelLoader.build(model_path)
	if model == null:
		return
	model.scale = Vector3.ONE * model_scale
	_model_pivot.add_child(model)
	_has_model = true
	if not color.is_equal_approx(Color.WHITE):
		_tint_node(model, color)


## multiplies a tint onto every material under a loaded model.
func _tint_node(node: Node, tint: Color) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		var mesh := instance.mesh
		if mesh != null:
			for surface in mesh.get_surface_count():
				var material: Material = instance.get_active_material(surface)
				if material == null:
					material = mesh.surface_get_material(surface)
				var copy: Material = null
				if material == null:
					var plain := StandardMaterial3D.new()
					plain.albedo_color = tint
					plain.roughness = 0.55
					copy = plain
				else:
					copy = material.duplicate() as Material
					if copy != null:
						_tint_material(copy, tint)
				if copy == null:
					continue
				instance.set_surface_override_material(surface, copy)
	for child in node.get_children():
		_tint_node(child, tint)


## tints one material copy in place.
func _tint_material(material: Material, tint: Color) -> void:
	if material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		base.albedo_color = _multiply_color(base.albedo_color, tint)
	elif material is ShaderMaterial:
		var shader_material := material as ShaderMaterial
		var current: Variant = shader_material.get_shader_parameter("albedo_color")
		if current is Color:
			shader_material.set_shader_parameter("albedo_color",
				_multiply_color(current as Color, tint))


## multiplies two colours channel by channel.
func _multiply_color(base: Color, tint: Color) -> Color:
	return Color(base.r * tint.r, base.g * tint.g, base.b * tint.b,
		base.a * tint.a)


## builds the afterburner emitter at the model's exhaust when the model exists
## and the afterburner is switched on.
func _build_afterburner() -> void:
	if not afterburner_enabled or not _has_model or _model_pivot == null:
		return
	_emitter = GPUParticles3D.new()
	_emitter.name = "Afterburner"
	_emitter.set_meta("ws_sky_generated", true)
	_emitter.amount = maxi(afterburner_amount, 1)
	_emitter.lifetime = maxf(afterburner_lifetime, 0.05)
	_emitter.local_coords = false
	_emitter.emitting = false
	_emitter.one_shot = false
	_emitter.explosiveness = 0.0
	_emitter.randomness = 0.35
	var pivot_basis := Basis.from_euler(model_rotation_degrees * (PI / 180.0))
	_emitter.transform = Transform3D(pivot_basis,
		pivot_basis * (afterburner_offset * model_scale))
	_emitter.process_material = _build_burn_material()
	_emitter.draw_pass_1 = _build_sprite_mesh(afterburner_texture_path)
	var reach := maxf(afterburner_speed, 1.0) * maxf(afterburner_lifetime, 0.05) \
		+ afterburner_size + afterburner_offset.length() * model_scale + 2.0
	_emitter.visibility_aabb = AABB(Vector3(-reach, -reach, -reach),
		Vector3(reach * 2.0, reach * 2.0, reach * 2.0))
	_root.add_child(_emitter)


## the process material for the exhaust plume: a backward cone that shrinks
## and fades out over each particle's life.
func _build_burn_material() -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = maxf(afterburner_radius * model_scale, 0.0)
	material.direction = Vector3(-1.0, 0.0, 0.0)
	material.spread = afterburner_spread
	material.initial_velocity_min = afterburner_speed * 0.65
	material.initial_velocity_max = afterburner_speed * 1.25
	material.gravity = afterburner_gravity
	material.scale_min = afterburner_size * 0.75
	material.scale_max = afterburner_size * 1.25
	material.color = afterburner_color
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.45, 0.72))
	curve.add_point(Vector2(1.0, 0.12))
	var curve_texture := CurveTexture.new()
	curve_texture.curve = curve
	material.scale_curve = curve_texture
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.65),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp
	material.color_ramp = ramp_texture
	return material


## builds the one-shot explosion particle emitter when the actor explodes.
func _build_blast() -> void:
	if kind != Kind.EXPLOSION:
		return
	_blast = GPUParticles3D.new()
	_blast.name = "Explosion"
	_blast.set_meta("ws_sky_generated", true)
	_blast.amount = maxi(blast_amount, 1)
	_blast.lifetime = maxf(blast_lifetime, 0.05)
	_blast.local_coords = false
	_blast.emitting = false
	_blast.one_shot = true
	_blast.explosiveness = 1.0
	_blast.randomness = 0.5
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = maxf(blast_radius, 0.0)
	material.direction = Vector3(0.0, 1.0, 0.0)
	material.spread = blast_spread
	material.initial_velocity_min = blast_speed * 0.55
	material.initial_velocity_max = blast_speed * 1.25
	material.gravity = blast_gravity
	material.scale_min = blast_size * 0.7
	material.scale_max = blast_size * 1.3
	material.color = blast_color
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.35))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 0.12))
	var curve_texture := CurveTexture.new()
	curve_texture.curve = curve
	material.scale_curve = curve_texture
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.7),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp
	material.color_ramp = ramp_texture
	_blast.process_material = material
	_blast.draw_pass_1 = _build_sprite_mesh(blast_texture_path)
	var reach := maxf(blast_speed, 1.0) * maxf(blast_lifetime, 0.05) \
		+ blast_size + blast_radius + 2.0
	_blast.visibility_aabb = AABB(Vector3(-reach, -reach, -reach),
		Vector3(reach * 2.0, reach * 2.0, reach * 2.0))
	_root.add_child(_blast)


## builds the tracer container and muzzle flash when the actor fires.
func _build_gunfire() -> void:
	if kind != Kind.GUNFIRE:
		return
	_tracers_root = Node3D.new()
	_tracers_root.name = "Tracers"
	_tracers_root.set_meta("ws_sky_generated", true)
	_root.add_child(_tracers_root)
	if not muzzle_flash_enabled:
		return
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "MuzzleFlash"
	_muzzle_flash.set_meta("ws_sky_generated", true)
	var sphere := SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64
	sphere.radial_segments = 10
	sphere.rings = 5
	_muzzle_flash.mesh = sphere
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_material.albedo_color = tracer_color
	flash_material.emission_enabled = true
	flash_material.emission = tracer_color
	flash_material.emission_energy_multiplier = 2.0
	_muzzle_flash.material_override = flash_material
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle_flash.position = Vector3(0.0, 0.0, -0.45)
	_muzzle_flash.visible = false
	_root.add_child(_muzzle_flash)


## the billboarded quad a particle is drawn with, optionally textured.
func _build_sprite_mesh(texture_path: String) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	var texture: Texture2D = null
	if not texture_path.is_empty():
		texture = Surface.load_texture_file(texture_path)
	if texture == null:
		texture = _soft_sprite()
	material.albedo_texture = texture
	quad.material = material
	return quad


## a soft round puff used when no particle texture file is chosen.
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


## builds the 3D sound player from the chosen sound file.
func _build_audio() -> void:
	if sound_path.is_empty():
		return
	var stream := _load_audio(sound_path)
	if stream == null:
		return
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "SkySound"
	_audio.stream = stream
	_audio.volume_db = sound_volume_db
	_audio.pitch_scale = sound_pitch
	_audio.max_distance = 600.0
	_audio.unit_size = 60.0
	_audio.set_meta("ws_sky_generated", true)
	_root.add_child(_audio)


## loads an audio file, imported or raw, as an audio stream.
func _load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is AudioStream:
			return resource as AudioStream
	if not FileAccess.file_exists(path):
		return null
	var absolute := ProjectSettings.globalize_path(path)
	var ext := path.get_extension().to_lower()
	var raw: Resource = null
	match ext:
		"wav":
			raw = AudioStreamWAV.load_from_file(absolute)
		"ogg":
			raw = AudioStreamOggVorbis.load_from_file(absolute)
		"mp3":
			raw = AudioStreamMP3.load_from_file(absolute)
		_:
			return null
	if raw is AudioStream:
		return raw as AudioStream
	return null


## a deterministic number in [-1, 1] from a round index and a salt, so gunfire
## spreads the same way every run without a global random generator.
func _unit_noise(index: int, salt: int) -> float:
	var raw := sin(float(index) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return fposmod(raw, 1.0) * 2.0 - 1.0


## fires one tracer round along the local -Z direction with spread.
func _spawn_shot() -> void:
	if _tracers_root == null:
		return
	_shot_counter += 1
	var cone := deg_to_rad(clampf(tracer_spread, 0.0, 90.0))
	var yaw := _unit_noise(_shot_counter, 1) * cone
	var pitch := _unit_noise(_shot_counter, 2) * cone
	var wind := _unit_noise(_shot_counter, 3) * cone * 0.5
	var dir := Vector3(sin(yaw) * cos(pitch) + sin(wind) * 0.35,
		sin(pitch), -cos(yaw) * cos(pitch)).normalized()
	var box := BoxMesh.new()
	var thickness := maxf(tracer_width, 0.005)
	box.size = Vector3(thickness, thickness, maxf(tracer_length, 0.05))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = tracer_color
	if not tracer_texture_path.is_empty():
		var texture := Surface.load_texture_file(tracer_texture_path)
		if texture != null:
			material.albedo_texture = texture
	box.material = material
	var node := MeshInstance3D.new()
	node.name = "Tracer"
	node.mesh = box
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	var origin := dir * 0.45
	node.transform = Transform3D(Basis.looking_at(dir, up), origin)
	_tracers_root.add_child(node)
	_shots.append({"node": node, "dir": dir, "age": 0.0})


## advances every tracer round, removing the ones that reached their range.
func _update_shots(delta: float) -> void:
	var life := maxf(gunfire_range, 1.0) / maxf(tracer_speed, 0.5)
	var index := _shots.size() - 1
	while index >= 0:
		var shot: Dictionary = _shots[index]
		var age := float(shot.get("age", 0.0)) + delta
		shot["age"] = age
		var node := shot.get("node") as MeshInstance3D
		if age >= life or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			_shots.remove_at(index)
		else:
			var dir: Vector3 = shot.get("dir", Vector3.FORWARD)
			node.position = dir * (0.45 + age * maxf(tracer_speed, 0.5))
		index -= 1


## drops every tracer round and stops one-shot effects.
func _stop_effects() -> void:
	for shot in _shots:
		var node := (shot as Dictionary).get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_shots.clear()
	if _muzzle_flash != null:
		_muzzle_flash.visible = false
	if _blast != null and _blast.emitting:
		_blast.emitting = false
	_fire_acc = 0.0
	_burst_cycle = -1
	_burst_cycle_shots = 0
	_blast_cycle = -1


## runs gunfire timing and spawns rounds, returning true while firing.
func _animate_gunfire(delta: float) -> bool:
	var firing := true
	var rounds := maxf(rate_of_fire, 0.5)
	if fire_mode == FireMode.BURSTS:
		var burst_length := float(maxi(burst_count, 1)) / rounds
		var cycle_length := maxf(burst_length + maxf(burst_pause, 0.0), 0.05)
		var cycle := int(floor(_time / cycle_length))
		var local := fposmod(_time, cycle_length)
		firing = local < burst_length
		if cycle != _burst_cycle:
			_burst_cycle = cycle
			_burst_cycle_shots = 0
			_fire_acc = 0.0
	if firing and delta > 0.0:
		_fire_acc += delta * rounds
		var spawned := 0
		while _fire_acc >= 1.0 and spawned < 16:
			_fire_acc -= 1.0
			if fire_mode == FireMode.BURSTS \
					and _burst_cycle_shots >= maxi(burst_count, 1):
				break
			_burst_cycle_shots += 1
			_spawn_shot()
			spawned += 1
		if _fire_acc >= 1.0:
			_fire_acc = 0.0
		if spawned > 0 and _audio != null:
			_audio.play()
	elif not firing:
		_fire_acc = 0.0
	return firing


## runs the explosion timing and restarts the particle burst at each beat.
func _animate_explosion(delta: float) -> bool:
	if _blast == null:
		return false
	var period := maxf(interval, 0.05)
	var cycle := int(floor(_time / period))
	if delta <= 0.0:
		if _blast_cycle < 0:
			_blast_cycle = cycle
			_blast.restart()
			_blast.emitting = true
		return false
	if cycle != _blast_cycle:
		_blast_cycle = cycle
		_blast.restart()
		_blast.emitting = true
		if _audio != null:
			_audio.play()
		return true
	return false


## positions the actor for the current behavior and updates effects and sound.
func _animate(delta: float = 0.0) -> void:
	if _root == null:
		return
	_root.visible = true
	_root.rotation = Vector3.ZERO
	var firing := false
	var active := true
	if kind == Kind.FLYBY:
		var span := travel * 2.0
		var flight_time := maxf(travel_duration, 0.05)
		var cycle_time := flight_time + interval
		var t := fposmod(_time, maxf(cycle_time, 0.05))
		active = t <= flight_time
		_root.visible = active
		if active:
			var progress := clampf(t / flight_time, 0.0, 1.0)
			var y := sin(progress * PI) * arc_height
			var z := 0.0
			if swing_enabled:
				y += sin(_time * swing_speed) * swing_height
				z += sin(_time * swing_speed * 0.73) * swing_width
			_root.position = Vector3(-travel + span * progress, y, z)
		firing = active
	elif kind == Kind.GUNFIRE:
		_root.position = Vector3.ZERO
		firing = _animate_gunfire(delta)
		_update_shots(delta)
	elif kind == Kind.EXPLOSION:
		var y := 0.0
		var x := 0.0
		if swing_enabled:
			x = sin(_time * swing_speed * 0.73) * swing_width
			y = sin(_time * swing_speed) * swing_height
		_root.position = Vector3(x, y, 0.0)
		firing = _animate_explosion(delta)
	elif kind == Kind.ORBIT:
		var angle := deg_to_rad(_time * maxf(orbit_speed, 0.0))
		var y := orbit_height
		if swing_enabled:
			y += sin(_time * swing_speed) * swing_height
		_root.position = Vector3(cos(angle) * orbit_radius, y,
			sin(angle) * orbit_radius)
		_root.rotation = Vector3(0.0, -angle - PI * 0.5, 0.0)
		firing = true

	if _muzzle_flash != null:
		var flash_on := firing and playing and kind == Kind.GUNFIRE \
			and muzzle_flash_enabled
		_muzzle_flash.visible = flash_on
		if flash_on:
			var pulse := 0.75 + 0.3 * sin(_time * 57.0) \
				+ 0.15 * sin(float(_shot_counter) * 1.7)
			_muzzle_flash.scale = Vector3.ONE * clampf(pulse, 0.35, 1.5)

	var running := playing and active
	if _emitter != null:
		var want_emitting := running and afterburner_enabled and _has_model
		if _emitter.emitting != want_emitting:
			_emitter.emitting = want_emitting
	if _audio != null and kind != Kind.GUNFIRE and kind != Kind.EXPLOSION:
		if running:
			if not _was_running:
				_audio.play()
			elif sound_loop and not _audio.playing:
				_audio.play()
		elif _audio.playing:
			_audio.stop()
	_was_running = running


## serializes every editable property into a JSON-friendly dictionary.
func to_dict() -> Dictionary:
	return {
		"kind": int(kind),
		"model_path": model_path,
		"model_scale": model_scale,
		"model_rotation_degrees": _vec_to_array(model_rotation_degrees),
		"color": _color_to_array(color),
		"playing": playing,
		"sound_path": sound_path,
		"sound_volume_db": sound_volume_db,
		"sound_pitch": sound_pitch,
		"sound_loop": sound_loop,
		"travel": travel,
		"travel_duration": travel_duration,
		"interval": interval,
		"arc_height": arc_height,
		"swing_enabled": swing_enabled,
		"swing_height": swing_height,
		"swing_width": swing_width,
		"swing_speed": swing_speed,
		"orbit_radius": orbit_radius,
		"orbit_height": orbit_height,
		"orbit_speed": orbit_speed,
		"fire_mode": int(fire_mode),
		"rate_of_fire": rate_of_fire,
		"burst_count": burst_count,
		"burst_pause": burst_pause,
		"gunfire_range": gunfire_range,
		"tracer_speed": tracer_speed,
		"tracer_length": tracer_length,
		"tracer_width": tracer_width,
		"tracer_spread": tracer_spread,
		"tracer_color": _color_to_array(tracer_color),
		"tracer_texture_path": tracer_texture_path,
		"muzzle_flash_enabled": muzzle_flash_enabled,
		"blast_texture_path": blast_texture_path,
		"blast_color": _color_to_array(blast_color),
		"blast_amount": blast_amount,
		"blast_lifetime": blast_lifetime,
		"blast_speed": blast_speed,
		"blast_size": blast_size,
		"blast_spread": blast_spread,
		"blast_radius": blast_radius,
		"blast_gravity": _vec_to_array(blast_gravity),
		"afterburner_enabled": afterburner_enabled,
		"afterburner_texture_path": afterburner_texture_path,
		"afterburner_offset": _vec_to_array(afterburner_offset),
		"afterburner_color": _color_to_array(afterburner_color),
		"afterburner_amount": afterburner_amount,
		"afterburner_lifetime": afterburner_lifetime,
		"afterburner_speed": afterburner_speed,
		"afterburner_size": afterburner_size,
		"afterburner_spread": afterburner_spread,
		"afterburner_radius": afterburner_radius,
		"afterburner_gravity": _vec_to_array(afterburner_gravity),
		"trigger_target": trigger_target,
		"trigger_action": trigger_action,
		"trigger_value": trigger_value,
	}


## applies a dictionary made by [method to_dict], or loaded from an actor file.
## missing keys keep their current values.
func apply_dict(data: Dictionary) -> void:
	_suspend_refresh = true
	for raw_key in data.keys():
		var key := str(raw_key)
		var value: Variant = data[raw_key]
		match key:
			"kind":
				set("kind", clampi(int(value), 0, Kind.size() - 1))
			"fire_mode":
				set("fire_mode", clampi(int(value), 0, FireMode.size() - 1))
			"model_path", "sound_path", "tracer_texture_path", \
					"blast_texture_path", "afterburner_texture_path", \
					"trigger_target", "trigger_action", "trigger_value":
				set(key, str(value))
			"color", "tracer_color", "blast_color", "afterburner_color":
				set(key, _array_to_color(value, get(key) as Color))
			"model_rotation_degrees", "blast_gravity", \
					"afterburner_offset", "afterburner_gravity":
				set(key, _array_to_vec(value, get(key) as Vector3))
			"playing", "sound_loop", "swing_enabled", \
					"muzzle_flash_enabled", "afterburner_enabled":
				set(key, bool(value))
			"model_scale", "sound_volume_db", "sound_pitch", "travel", \
					"travel_duration", "interval", "arc_height", \
					"swing_height", "swing_width", "swing_speed", \
					"orbit_radius", "orbit_height", "orbit_speed", \
					"rate_of_fire", "burst_pause", "gunfire_range", \
					"tracer_speed", "tracer_length", "tracer_width", \
					"tracer_spread", "blast_lifetime", "blast_speed", \
					"blast_size", "blast_spread", "blast_radius", \
					"afterburner_lifetime", "afterburner_speed", \
					"afterburner_size", "afterburner_spread", \
					"afterburner_radius":
				set(key, float(value))
			"burst_count", "blast_amount", "afterburner_amount":
				set(key, int(round(float(value))))
			_:
				pass
	_suspend_refresh = false
	_refresh()


## serializes the actor as a complete actor file dictionary.
func to_actor_file(actor_name: String = "") -> Dictionary:
	return {
		"format": "windshear_actor",
		"version": 1,
		"name": actor_name,
		"properties": to_dict(),
	}


## writes the actor definition to a JSON file and returns true on success.
func save_actor_file(path: String, actor_name: String = "") -> bool:
	var clean := path.strip_edges()
	if clean.is_empty():
		return false
	if not clean.begins_with("res://") and not clean.begins_with("user://"):
		clean = ProjectSettings.localize_path(clean)
	if clean.get_extension().to_lower() != "json":
		clean += ".json"
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(clean.get_base_dir()))
	var file := FileAccess.open(clean, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_actor_file(actor_name), "\t"))
	file.close()
	return true


## reads an actor definition from a JSON file into this actor.
func load_actor_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	var properties: Variant = data.get("properties", data)
	if not (properties is Dictionary):
		return false
	apply_dict(properties as Dictionary)
	return true


## reads a three-float array from an actor file.
func _array_to_vec(value: Variant, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value as Vector3
	if value is Array:
		var values: Array = value
		if values.size() >= 3:
			return Vector3(float(values[0]), float(values[1]), float(values[2]))
	return fallback


## reads an RGBA array or hex string from an actor file.
func _array_to_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value as Color
	if value is Array:
		var values: Array = value
		if values.size() >= 3:
			var alpha := float(values[3]) if values.size() >= 4 else 1.0
			return Color(float(values[0]), float(values[1]), float(values[2]), alpha)
	if value is String:
		return Color.from_string(str(value), fallback)
	return fallback


## turns a vector into a JSON-friendly array.
func _vec_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


## turns a colour into a JSON-friendly RGBA array.
func _color_to_array(value: Color) -> Array:
	return [value.r, value.g, value.b, value.a]


## removes the generated children.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_sky_generated", false):
			remove_child(child)
			child.queue_free()
	_root = null
	_model_pivot = null
	_emitter = null
	_blast = null
	_muzzle_flash = null
	_tracers_root = null
	_shots.clear()
	_audio = null
	_has_model = false
