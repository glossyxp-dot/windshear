# WindShear — the studio tools work in any project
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
## the studio tools are internal building tools. they must draw a lit, skied
## viewport in any project, not only in the one that ships the WindShear art.
## these checks hold the shared daylight helper to that promise: it returns a
## usable environment whether the preferred file is present, absent, or empty.
extends "res://tests/ws_test.gd"

## the shared studio widget helpers.
const StudioWidgets := preload("res://studio/studio_widgets.gd")
## a WindShear light file that ships with the project.
const PROJECT_LIGHT := "res://assets/environments/act0_day_light.tres"


func suite_name() -> String:
	return "the studio tools work in any project"


func run() -> void:
	_test_the_procedural_sky_is_a_real_environment()
	_test_a_missing_file_falls_back_to_the_procedural_sky()
	_test_an_empty_path_never_crashes()
	_test_the_project_file_is_used_when_it_exists()


## the built-in fallback is a complete, lit, skied environment on its own.
func _test_the_procedural_sky_is_a_real_environment() -> void:
	heading("the procedural sky is a real environment")
	var environment := StudioWidgets.procedural_day_environment()
	ok(environment != null, "the procedural day environment is not null")
	if environment == null:
		return
	same(int(environment.background_mode), int(Environment.BG_SKY),
		"the procedural sky uses a sky background")
	ok(environment.sky != null, "the procedural sky carries a sky resource")
	ok(environment.sky.sky_material != null,
		"the procedural sky carries a sky material")


## a project without the WindShear light file still gets a usable sky.
func _test_a_missing_file_falls_back_to_the_procedural_sky() -> void:
	heading("a missing light file falls back")
	var environment := StudioWidgets.day_environment("res://no/such/light.tres")
	ok(environment != null, "a missing light file still returns an environment")
	if environment == null:
		return
	same(int(environment.background_mode), int(Environment.BG_SKY),
		"the fallback is a sky background")
	ok(environment.sky != null, "the fallback carries a sky resource")


## an empty path is treated the same as a missing file, and never crashes.
func _test_an_empty_path_never_crashes() -> void:
	heading("an empty path never crashes")
	var environment := StudioWidgets.day_environment("")
	ok(environment != null, "an empty path returns an environment")
	ok(environment != null and environment.sky != null,
		"an empty path returns a skied environment")


## when the project light file is really present it is used, with fog off.
func _test_the_project_file_is_used_when_it_exists() -> void:
	heading("the project file is used when present")
	if not ResourceLoader.exists(PROJECT_LIGHT):
		heading("the project light file is absent, fallback already covered")
		return
	var environment := StudioWidgets.day_environment(PROJECT_LIGHT)
	ok(environment != null, "the project light file returns an environment")
	if environment == null:
		return
	ok(not environment.fog_enabled,
		"the copied project environment has its fog turned off")
