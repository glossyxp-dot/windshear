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

## how tracer fire is timed.
enum BurstMode {
	AUTO,
	BURSTS,
}

## the built-in synthesized sounds these actors can make.
enum SoundKind {
	NONE,
	LIGHT_GUN,
	HEAVY_CANNON,
	JET_ROAR,
}

## optional imported fighter-jet model. leave empty to use the built-in jet.
@export_file("*.glb", "*.gltf", "*.obj") var jet_model_path := "":
	set(value):
		jet_model_path = value
		_refresh()
@export var jet_model_scale := 1.0:
	set(value):
		jet_model_scale = maxf(value, 0.01)
		_refresh()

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

## how long to wait between passes or bursts, in seconds.
@export var interval := 3.0:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()

## whether the actor or its tracers sway up and down and side to side.
## on by default so sky actors always animate themselves.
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

## visual logic wiring: target node name and the action it runs.
@export_category("Trigger wiring")
@export var trigger_target := ""
@export var trigger_action := ""
@export var trigger_value := ""

## continuous fire or single bursts.
@export var burst_mode: BurstMode = BurstMode.AUTO:
	set(value):
		burst_mode = value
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
@export var burst_pause := 2.5:
	set(value):
		burst_pause = maxf(value, 0.0)
		_refresh()

## the synthesized sound played with the fire or the jet.
@export var sound_kind: SoundKind = SoundKind.LIGHT_GUN:
	set(value):
		sound_kind = value
		_refresh()

## the volume of the built-in sound in decibels.
@export_range(-40.0, 12.0, 0.5) var sound_volume_db := -8.0:
	set(value):
		sound_volume_db = value
		_refresh()

var _time := 0.0
var _fire_acc := 0.0
var _root: Node3D
var _tracers: Array = []
var _audio: AudioStreamPlayer3D
var _was_firing := false


func _ready() -> void:
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if not playing:
		if _audio != null:
			_audio.stop()
		return
	_time += delta
	_animate(delta)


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
	_build_audio()
	_animate(0.0)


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


func _flat_material(tint: Color, metal: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if metal:
		material.metallic = 0.55
		material.roughness = 0.32
	return material


func _flat_mesh(points: Array, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in points:
		st.add_vertex(point)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(instance)
	return instance


func _rounded_mesh(mesh: PrimitiveMesh, at: Vector3, rot: Vector3,
		material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation = rot
	instance.scale = scale
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(instance)
	return instance


func _build_jet() -> void:
	if not jet_model_path.is_empty() and ResourceLoader.exists(jet_model_path):
		var model_loader := load("res://world/kit/ws_model_loader.gd")
		if model_loader != null:
			var model: Node3D = model_loader.build(jet_model_path)
			if model != null:
				model.scale = Vector3.ONE * jet_model_scale
				_root.add_child(model)
				return
	var body_mat := _flat_material(color, true)
	var dark_mat := _flat_material(color.darkened(0.26), true)
	var glass_mat := _flat_material(Color(0.10, 0.17, 0.24), true)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.12, 0.20, 0.32)
	glass_mat.emission_energy_multiplier = 0.55
	var glow_mat := _material(Color(1.0, 0.55, 0.20), true)

	# sleek fuselage, nose cone, canopy and engine nozzle
	var body := CapsuleMesh.new()
	body.radius = 0.48
	body.height = 6.6
	body.radial_segments = 16
	body.rings = 6
	_rounded_mesh(body, Vector3(-0.1, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), body_mat,
		Vector3(1.0, 1.0, 0.82))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.02
	nose.bottom_radius = 0.46
	nose.height = 1.9
	nose.radial_segments = 16
	nose.rings = 3
	_rounded_mesh(nose, Vector3(3.75, 0.0, 0.0), Vector3(0.0, 0.0, -PI * 0.5), body_mat,
		Vector3(1.0, 1.0, 0.84))
	var canopy := SphereMesh.new()
	canopy.radius = 0.42
	canopy.height = 0.72
	canopy.radial_segments = 12
	canopy.rings = 6
	_rounded_mesh(canopy, Vector3(1.15, 0.30, 0.0), Vector3.ZERO, glass_mat,
		Vector3(1.55, 0.62, 0.62))
	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.40
	nozzle.bottom_radius = 0.50
	nozzle.height = 0.85
	nozzle.radial_segments = 14
	_rounded_mesh(nozzle, Vector3(-3.55, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), dark_mat)
	var flame := SphereMesh.new()
	flame.radius = 0.36
	flame.height = 0.7
	_rounded_mesh(flame, Vector3(-4.05, 0.0, 0.0), Vector3.ZERO, glow_mat,
		Vector3(0.9, 0.75, 0.75))

	# swept delta wings, horizontal stabilisers and twin vertical fins
	for side in [-1.0, 1.0]:
		_flat_mesh([
			Vector3(1.25, 0.06, 0.42 * side), Vector3(-1.95, 0.06, 0.42 * side),
			Vector3(-0.55, 0.06, 4.65 * side),
			Vector3(-1.95, 0.06, 0.42 * side), Vector3(-2.55, 0.06, 4.65 * side),
			Vector3(-0.55, 0.06, 4.65 * side),
		], body_mat)
		_flat_mesh([
			Vector3(-2.45, 0.10, 0.36 * side), Vector3(-3.55, 0.10, 0.36 * side),
			Vector3(-2.95, 0.10, 1.65 * side),
			Vector3(-3.55, 0.10, 0.36 * side), Vector3(-3.75, 0.10, 1.65 * side),
			Vector3(-2.95, 0.10, 1.65 * side),
		], dark_mat)
		_flat_mesh([
			Vector3(-2.30, 0.28, 0.34 * side), Vector3(-3.65, 0.28, 0.34 * side),
			Vector3(-3.05, 1.95, 0.34 * side),
			Vector3(-3.65, 0.28, 0.34 * side), Vector3(-3.82, 1.95, 0.34 * side),
			Vector3(-3.05, 1.95, 0.34 * side),
		], dark_mat)


func _build_tracers() -> void:
	var tracer_mat := _material(Color(1.0, 0.86, 0.5), true)
	var count := maxi(int(burst_count), 9)
	for i in count:
		var tracer := _mesh_box(Vector3(2.8, 0.055, 0.055), Vector3.ZERO, tracer_mat)
		_tracers.append(tracer)


func _build_audio() -> void:
	if sound_kind == SoundKind.NONE:
		return
	var stream := _make_sound(sound_kind)
	if stream == null:
		return
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "SkySound"
	_audio.stream = stream
	_audio.volume_db = sound_volume_db
	_audio.max_distance = 600.0
	_audio.unit_size = 60.0
	_audio.set_meta("ws_sky_generated", true)
	_root.add_child(_audio)


func _make_sound(kind_value: SoundKind) -> AudioStreamWAV:
	var rate := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210 + int(kind_value) * 131
	var duration := 0.14
	var base_freq := 150.0
	var decay := 55.0
	match kind_value:
		SoundKind.LIGHT_GUN:
			duration = 0.09
			decay = 70.0
			base_freq = 220.0
		SoundKind.HEAVY_CANNON:
			duration = 0.32
			decay = 22.0
			base_freq = 85.0
		SoundKind.JET_ROAR:
			duration = 1.8
			decay = 1.1
			base_freq = 55.0
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * decay)
		var noise := rng.randf_range(-1.0, 1.0)
		var tone := sin(TAU * base_freq * t * (1.0 + 0.18 * noise))
		var value := (noise * 0.72 + tone * 0.28) * env
		var sample := int(clampf(value, -1.0, 1.0) * 26000.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	if kind_value == SoundKind.JET_ROAR:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = count
	return stream


func _animate(delta: float = 0.0) -> void:
	if _root == null:
		return
	var firing := false
	if kind == Kind.JET:
		var span := travel * 2.0
		var cycle_time := span / maxf(speed, 1.0) + interval
		var t := fposmod(_time, cycle_time)
		var active := t * speed <= span
		_root.visible = active
		if active:
			var sway_y := 0.0
			var sway_z := 0.0
			if swing_enabled:
				sway_y = sin(_time * swing_speed) * swing_height
				sway_z = sin(_time * swing_speed * 0.73) * swing_width
			_root.position = Vector3(-travel + t * speed, sway_y, sway_z)
		firing = active
	else:
		var span := travel * 2.0
		var tracer_speed := maxf(speed, 1.0) * 3.2
		if burst_mode == BurstMode.AUTO:
			firing = true
			for i in _tracers.size():
				var tracer: Node3D = _tracers[i]
				var phase := float(i) / maxf(float(_tracers.size()), 1.0)
				var along := fposmod(_time * tracer_speed + phase * span, span)
				var sway_y := sin(float(i) * 2.1) * 0.10
				var sway_z := cos(float(i) * 1.7) * 0.55
				if swing_enabled:
					sway_y += sin(_time * swing_speed + float(i) * 0.35) * swing_height
					sway_z += cos(_time * swing_speed * 0.82 + float(i) * 0.41) * swing_width
				tracer.position = Vector3(-travel + along, sway_y, sway_z)
				tracer.visible = true
		else:
			var burst_len := float(burst_count) / maxf(rate_of_fire, 0.5)
			var cycle := burst_len + burst_pause
			var ct := fposmod(_time, cycle)
			firing = ct < burst_len
			var travel_time := span / tracer_speed
			for i in _tracers.size():
				var tracer: Node3D = _tracers[i]
				var round_index := i % maxi(burst_count, 1)
				var launch := float(round_index) / maxf(rate_of_fire, 0.5)
				var age := ct - launch
				var live := firing and age >= 0.0 and age <= travel_time
				tracer.visible = live
				if live:
					var sway_y := sin(float(i) * 2.1) * 0.10
					var sway_z := cos(float(i) * 1.7) * 0.55
					if swing_enabled:
						sway_y += sin(_time * swing_speed + float(i) * 0.35) * swing_height
						sway_z += cos(_time * swing_speed * 0.82 + float(i) * 0.41) * swing_width
					tracer.position = Vector3(-travel + age * tracer_speed, sway_y, sway_z)
	if _audio != null:
		if kind == Kind.JET:
			if firing and not _audio.playing:
				_audio.play()
			elif not firing and _audio.playing:
				_audio.stop()
		else:
			if firing and delta > 0.0:
				_fire_acc += delta * rate_of_fire
				if _fire_acc >= 1.0:
					_fire_acc = fmod(_fire_acc, 1.0)
					_audio.play()
			else:
				_fire_acc = 0.0
	_was_firing = firing


func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_sky_generated", false):
			remove_child(child)
			child.queue_free()
	_root = null
	_audio = null
	_tracers.clear()
