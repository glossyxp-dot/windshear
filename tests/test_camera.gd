# WindShear — a camera the designer places, tunes and cuts to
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
## a camera is how the game sees the world. these checks prove each mode really
## moves the view: a follow camera lands behind its target, an orbit camera
## circles it at the chosen radius and speed, a look-at camera turns to watch it,
## and a named signal really cuts the view to the camera. a fixed camera, a
## cinematic orbit and a cutscene camera are all this one piece.
extends "res://tests/ws_test.gd"

## the camera entity.
const Camera := preload("res://world/kit/ws_kit_camera.gd")


func suite_name() -> String:
	return "a camera the designer places, tunes and cuts to"


func run_with_scene(scene: Node) -> void:
	Engine.set_meta("ws_behaviors_live", true)
	_test_defaults()
	_test_the_mode_names_line_up()
	_test_follow_lands_behind_its_target(scene)
	_test_orbit_circles_at_its_radius(scene)
	_test_orbit_speed_turns_it(scene)
	_test_look_at_turns_to_watch(scene)
	_test_a_signal_cuts_the_view(scene)
	_test_starting_can_take_the_view(scene)
	_test_it_is_still_when_no_map_is_live(scene)
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")


## a new camera stands still, watching nothing, cutting for no signal.
func _test_defaults() -> void:
	heading("defaults")
	var camera := Camera.new()
	same(int(camera.mode), int(Camera.Mode.FIXED),
		"a new camera stands still")
	text(camera.target_name, "", "a new camera watches nothing")
	text(camera.cut_signal, "", "a new camera cuts for no signal")
	ok(not camera.active_on_start, "a new camera does not take the view")
	near(camera.fov, 75.0, 0.001, "a new camera has a sensible field of view")
	camera.free()


## the dropdown names match the enum order.
func _test_the_mode_names_line_up() -> void:
	heading("the mode names line up")
	same(Camera.MODE_NAMES.size(), Camera.Mode.size(), "one name per mode")
	text(str(Camera.MODE_NAMES[int(Camera.Mode.ORBIT)]), "orbit",
		"the orbit mode is named orbit")


## a follow camera settles behind its target at the chosen distance and height.
func _test_follow_lands_behind_its_target(scene: Node) -> void:
	heading("follow lands behind its target")
	var target := _target(scene, "CamFollowTarget")
	var camera := _spawn(scene, "FollowCam")
	camera.mode = Camera.Mode.FOLLOW
	camera.target_name = "CamFollowTarget"
	camera.follow_distance = 6.0
	camera.follow_height = 3.0
	camera.follow_smooth = 1000.0
	camera._process(0.01)
	var expected := target.global_position + \
		target.global_transform.basis * Vector3(0.0, 3.0, 6.0)
	ok(camera.global_position.distance_to(expected) < 0.01,
		"the follow camera lands behind the target")
	camera.free()
	target.free()


## an orbit camera at rest sits one radius out and one height up.
func _test_orbit_circles_at_its_radius(scene: Node) -> void:
	heading("orbit circles at its radius")
	var target := _target(scene, "CamOrbitTarget")
	var camera := _spawn(scene, "OrbitCam")
	camera.mode = Camera.Mode.ORBIT
	camera.target_name = "CamOrbitTarget"
	camera.orbit_radius = 5.0
	camera.orbit_height = 4.0
	camera.orbit_speed = 0.0
	camera.follow_smooth = 1000.0
	camera._process(0.01)
	var expected := target.global_position + Vector3(5.0, 4.0, 0.0)
	ok(camera.global_position.distance_to(expected) < 0.01,
		"the orbit camera sits one radius out")
	camera.free()
	target.free()


## an orbit camera keeps circling, a quarter turn after one second at 90/s.
func _test_orbit_speed_turns_it(scene: Node) -> void:
	heading("orbit speed turns it")
	var target := _target(scene, "CamSpinTarget")
	var camera := _spawn(scene, "SpinCam")
	camera.mode = Camera.Mode.ORBIT
	camera.target_name = "CamSpinTarget"
	camera.orbit_radius = 5.0
	camera.orbit_height = 4.0
	camera.orbit_speed = 90.0
	camera.follow_smooth = 1000.0
	camera._process(1.0)
	var expected := target.global_position + Vector3(0.0, 4.0, 5.0)
	ok(camera.global_position.distance_to(expected) < 0.02,
		"the orbit camera turns a quarter circle in one second")
	camera.free()
	target.free()


## a look-at camera keeps its place but turns to face its target.
func _test_look_at_turns_to_watch(scene: Node) -> void:
	heading("look at turns to watch")
	var target := _target(scene, "CamWatchTarget")
	target.position = Vector3(0.0, 0.0, 10.0)
	var camera := _spawn(scene, "WatchCam")
	camera.mode = Camera.Mode.LOOK_AT
	camera.target_name = "CamWatchTarget"
	camera._process(0.01)
	var to_target := (target.global_position - camera.global_position).normalized()
	var forward := -camera.global_transform.basis.z
	ok(forward.dot(to_target) > 0.99, "the look-at camera faces its target")
	camera.free()
	target.free()


## a named signal cuts the view to the camera; another signal leaves it alone.
func _test_a_signal_cuts_the_view(scene: Node) -> void:
	heading("a signal cuts the view")
	var camera := _spawn(scene, "CutCam")
	camera.mode = Camera.Mode.FIXED
	camera.cut_signal = "cut_here"
	ok(not camera.is_cut_in(), "the camera starts out of the view")
	camera.receive_signal("not_it")
	ok(not camera.is_cut_in(), "an unrelated signal does not cut the view")
	camera.receive_signal("cut_here")
	ok(camera.is_cut_in(), "the matching signal cuts the view to the camera")
	camera.free()


## a camera set to take the view does so the moment a map goes live.
func _test_starting_can_take_the_view(scene: Node) -> void:
	heading("starting can take the view")
	var camera := _spawn(scene, "StartCam")
	camera.mode = Camera.Mode.FIXED
	camera.active_on_start = true
	camera._process(0.01)
	ok(camera.is_cut_in(), "an active-on-start camera takes the view")
	camera.free()


## a camera is still and takes no view while no map is live.
func _test_it_is_still_when_no_map_is_live(scene: Node) -> void:
	heading("still when no map is live")
	var camera := _spawn(scene, "QuietCam")
	camera.mode = Camera.Mode.FIXED
	camera.cut_signal = "cut_here"
	Engine.remove_meta("ws_behaviors_live")
	camera.receive_signal("cut_here")
	ok(not camera.is_cut_in(), "an inactive camera takes no view")
	Engine.set_meta("ws_behaviors_live", true)
	camera.free()


## adds a camera to the scene and takes its processing over by hand.
func _spawn(scene: Node, node_name: String) -> Camera:
	var camera := Camera.new()
	camera.name = node_name
	scene.add_child(camera)
	camera.set_process(false)
	return camera


## adds a plain target node the camera can follow, orbit or watch.
func _target(scene: Node, node_name: String) -> Node3D:
	var target := Node3D.new()
	target.name = node_name
	scene.add_child(target)
	return target