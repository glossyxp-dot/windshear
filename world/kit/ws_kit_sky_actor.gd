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
## a blank, file-driven actor that crosses the sky. the map editor drops it as
## a normal piece; every visual and sound comes from the files chosen for it:
## the model file draws it, the sound file plays while it is on screen and the
## afterburner texture (with a soft fallback) feeds its exhaust particles.
## nothing is drawn or played until those files are set. every generated node
## is internal, so the saved scene keeps only the actor's numbers and paths.
@tool
extends Node3D
class_name WSKitSkyActor

## the surface helper, for loading the afterburner texture and its fallback.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the runtime model loader, for glb, gltf and obj model files.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")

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
## whether the sound file starts again whenever it ends during a pass.
@export var sound_loop := true:
	set(value):
		sound_loop = value
		_refresh()

## a tint multiplied onto the model's materials. white leaves the file alone.
@export var color := Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		color = value
		_refresh()

## how far either side of the origin the run travels, in metres.
@export var travel := 90.0:
	set(value):
		travel = maxf(value, 2.0)
		_refresh()
## how long one pass takes from one end to the other, in seconds.
@export var travel_duration := 4.5:
	set(value):
		travel_duration = maxf(value, 0.05)
		_refresh()
## how long to wait between passes, in seconds.
@export var interval := 3.0:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()
## how high the straight flight path arcs at the middle of a pass, in metres.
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
var _root: Node3D
var _model_pivot: Node3D
var _emitter: GPUParticles3D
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
		_was_running = false
		return
	_time += delta
	_animate()


## true when the chosen model file was read and is being drawn.
func has_model() -> bool:
	return _has_model


## rebuilds the generated model, exhaust and sound from the current files and
## numbers.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	_root = Node3D.new()
	_root.name = "Generated"
	_root.set_meta("ws_sky_generated", true)
	add_child(_root, false, Node.INTERNAL_MODE_BACK)
	_build_model()
	_build_afterburner()
	_build_audio()
	_was_running = false
	_animate()


## builds the model pivot and loads the chosen model file into it.
func _build_model() -> void:
	_model_pivot = Node3D.new()
	_model_pivot.name = "Model"
	_model_pivot.rotation_degrees = model_rotation_degrees
	_model_pivot.set_meta("ws_sky_generated", true)
	_root.add_child(_model_pivot)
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
	_emitter.draw_pass_1 = _build_burn_draw_pass()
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


## the billboarded quad each exhaust particle is drawn with.
func _build_burn_draw_pass() -> Mesh:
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
	if not afterburner_texture_path.is_empty():
		texture = Surface.load_texture_file(afterburner_texture_path)
	if texture == null:
		texture = _soft_sprite()
	material.albedo_texture = texture
	quad.material = material
	return quad


## a soft round puff used when no afterburner texture file is chosen.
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


## moves the actor along its path, runs the exhaust and plays or stops sound.
func _animate() -> void:
	if _root == null:
		return
	var span := travel * 2.0
	var flight_time := maxf(travel_duration, 0.05)
	var cycle_time := flight_time + interval
	var t := fposmod(_time, cycle_time)
	var active := t <= flight_time
	_root.visible = active
	if active:
		var progress := clampf(t / flight_time, 0.0, 1.0)
		var y := sin(progress * PI) * arc_height
		var z := 0.0
		if swing_enabled:
			y += sin(_time * swing_speed) * swing_height
			z += sin(_time * swing_speed * 0.73) * swing_width
		_root.position = Vector3(-travel + span * progress, y, z)
	var running := active and playing
	if _emitter != null:
		var want_emitting := running and afterburner_enabled and _has_model
		if _emitter.emitting != want_emitting:
			_emitter.emitting = want_emitting
	if _audio != null:
		if running:
			if not _was_running:
				_audio.play()
			elif sound_loop and not _audio.playing:
				_audio.play()
		elif _audio.playing:
			_audio.stop()
	_was_running = running


## removes the generated children.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_sky_generated", false):
			remove_child(child)
			child.queue_free()
	_root = null
	_model_pivot = null
	_emitter = null
	_audio = null
	_has_model = false
