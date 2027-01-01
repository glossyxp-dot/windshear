# WindShear — a skybox and environment a designer put in the room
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
## a skybox and its lighting. the procedural sky is a simple gradient with
## editable top, horizon and ground colours; a panorama picture can be dropped
## on it instead. the WorldEnvironment is internal, so the saved scene stays a
## handful of numbers.
@tool
extends Node3D
class_name WSKitSky

## the surface helper, for loading a sky panorama.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")

## the kind of sky.
enum Mode {
	PROCEDURAL,
	PANORAMA,
	CUBEMAP,
}

## the kind of sky this node makes.
@export var mode: Mode = Mode.PROCEDURAL:
	set(value):
		mode = value
		_refresh()

## the overhead sky colour.
@export var sky_top_color := Color(0.38, 0.56, 0.75, 1.0):
	set(value):
		sky_top_color = value
		_refresh()

## the horizon colour.
@export var sky_horizon_color := Color(0.78, 0.82, 0.86, 1.0):
	set(value):
		sky_horizon_color = value
		_refresh()

## the ground colour below the horizon.
@export var ground_bottom_color := Color(0.16, 0.18, 0.2, 1.0):
	set(value):
		ground_bottom_color = value
		_refresh()

## the colour right at the ground horizon.
@export var ground_horizon_color := Color(0.5, 0.54, 0.58, 1.0):
	set(value):
		ground_horizon_color = value
		_refresh()

## how bright the sky and the light it gives are.
@export var sky_energy := 1.0:
	set(value):
		sky_energy = maxf(value, 0.0)
		_refresh()

## how strong the ambient light is.
@export var ambient_energy := 0.35:
	set(value):
		ambient_energy = maxf(value, 0.0)
		_refresh()

## how thick the distance fog is. zero turns fog off.
@export var fog_density := 0.0:
	set(value):
		fog_density = maxf(value, 0.0)
		_refresh()

## a panoramic sky picture for panorama mode.
@export_file("*.jpg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value
		_refresh()

## the panorama's target resolution in pixels.
@export var texture_resolution := 0:
	set(value):
		texture_resolution = clampi(value, 0, 8192)
		_refresh()

## a saved skybox resource made by the map editor's sky importer.
@export_file("*.tres") var skybox_path := "":
	set(value):
		skybox_path = value
		_refresh()

## whether this node adds its own WorldEnvironment to the world. a host such
## as the Play studio or the map editor turns this off and uses
## [method take_environment] as the one shared environment instead.
var supplies_environment := true:
	set(value):
		if supplies_environment == value:
			return
		supplies_environment = value
		_refresh()

## the Environment built by the last refresh.
var _environment: Environment = null


func _ready() -> void:
	_refresh()


## stops adding an internal WorldEnvironment and returns the environment this
## sky describes, so a host can make it the one active environment.
func take_environment() -> Environment:
	if supplies_environment:
		supplies_environment = false
	elif _environment == null and is_inside_tree():
		_refresh()
	return _environment


## the environment built by the last refresh, without building a second one.
func current_environment() -> Environment:
	return _environment


## rebuilds the sky and environment.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = sky_horizon_color
	environment.ambient_light_energy = ambient_energy
	environment.fog_enabled = fog_density > 0.0
	environment.fog_density = maxf(fog_density, 0.0001)

	var sky: Sky = null
	if not skybox_path.is_empty():
		# reject a saved skybox whose picture went missing; fall through to
		# the procedural gradient instead of rendering a black backdrop.
		sky = Surface.load_usable_sky(skybox_path)
	if sky == null:
		sky = Sky.new()
	if sky.sky_material == null:
		if mode == Mode.CUBEMAP and not texture_path.is_empty():
			var cube_material := Surface.make_cubemap_sky_material(texture_path)
			if cube_material != null:
				sky.sky_material = cube_material
		if sky.sky_material == null and mode == Mode.PANORAMA \
				and not texture_path.is_empty():
			var texture := Surface.load_texture_file(texture_path, texture_resolution)
			if texture != null:
				var material := PanoramaSkyMaterial.new()
				material.panorama = texture
				sky.sky_material = material
		if sky.sky_material == null:
			var gradient := ProceduralSkyMaterial.new()
			gradient.sky_top_color = sky_top_color
			gradient.sky_horizon_color = sky_horizon_color
			gradient.ground_bottom_color = ground_bottom_color
			gradient.ground_horizon_color = ground_horizon_color
			gradient.sky_energy_multiplier = sky_energy
			gradient.ground_energy_multiplier = sky_energy
			sky.sky_material = gradient
	environment.sky = sky
	_environment = environment
	if not supplies_environment:
		return

	var world_environment := WorldEnvironment.new()
	world_environment.name = "SkyEnvironment"
	world_environment.environment = environment
	add_child(world_environment, false, Node.INTERNAL_MODE_BACK)
	world_environment.set_meta("ws_kit_generated", true)


## removes the generated environment.
func _clear() -> void:
	for child in get_children(true):
		if child.get_meta("ws_kit_generated", false):
			remove_child(child)
			child.queue_free()
