# WindShear — the first-person view holds together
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
## the view is the first thing the player sees. two of its rules are easy to break
## by accident:
##
## [br]- the camera sits on the node that turns. the view is first person and not an
## orbit;
## [br]- the pitch stops at 80 degrees, so the world never turns over.
##
## the lens is 110 degrees and it stays there. the view does not open with the
## speed. this suite holds it there. it holds the mouse capture, the crosshair and
## the eye height.
extends "res://tests/ws_test.gd"

## the tuning numbers.
const Tuning := preload("res://addons/windshear/core/ws_tuning.gd")
## the view itself.
const ViewScene := preload("res://world/fps/fps_view.tscn")
## the block of level geometry.
const KitBlock := preload("res://world/kit/ws_kit_block.gd")


func suite_name() -> String:
	return "the first-person view holds together"


func run_with_scene(scene: Node) -> void:
	heading("the tree")
	var view := ViewScene.instantiate()
	scene.add_child(view)

	ok(view is Node3D, "the view is a node in the world")
	ok(view.get_node_or_null("Player") is CharacterBody3D, "the view has a player body")
	ok(view.get_node_or_null("HUD") is CanvasLayer, "the view has a HUD layer")

	_test_body(view)
	_test_head(view)
	_test_the_lens_holds(view)
	_test_crosshair(view)
	_test_capture()
	_test_look(view)
	_test_the_light(view)
	_test_the_section_is_the_room(view)
	# free the view so its player body does not linger in the player group and
	# leak into the suites that run after this one.
	view.free()


## the room has to be lit, and every wall has to be there.
##
## a wall turned away from the sun gets nothing but the fill light. without the
## fill light it is black. a black wall against a dark sky is a wall that is not
## there.
func _test_the_light(view: Node) -> void:
	heading("the light")
	var sun := view.get_node_or_null("Sun") as DirectionalLight3D
	ok(sun != null, "the room has a sun")
	if sun != null:
		ok(sun.light_energy > 0.0, "the sun burns")
		ok(sun.shadow_enabled, "the sun casts shadows")

	var world := view.get_node_or_null("Environment") as WorldEnvironment
	ok(world != null, "the room has an environment")
	if world == null:
		return
	var environment := world.environment
	ok(environment != null, "the environment is there")
	if environment == null:
		return
	ok(environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR,
		"the fill light is a colour of its own")
	ok(environment.ambient_light_energy > 0.0, "the fill light burns")
	ok(environment.ambient_light_color.get_luminance() > 0.0,
		"the fill light is not black")


## the body, the capsule and the feet.
func _test_body(view: Node) -> void:
	heading("the body")
	var player := view.get_node_or_null("Player") as CharacterBody3D
	var collision := player.get_node_or_null("Collision") as CollisionShape3D
	var capsule := collision.shape as CapsuleShape3D

	ok(capsule != null, "the body has a capsule")
	if capsule == null:
		return
	near(capsule.radius, 0.4, 0.0001, "the capsule is 0.4 m across")
	near(capsule.height, 1.8, 0.0001, "the capsule is 1.8 m tall")
	near(player.position.y - capsule.height * 0.5, 0.0, 0.0001,
		"the feet are on the floor")


## the head, the camera on it and the lens.
func _test_head(view: Node) -> void:
	heading("the head")
	var player := view.get_node_or_null("Player") as CharacterBody3D
	var head := player.get_node_or_null("Head") as Node3D
	var camera := head.get_node_or_null("Camera3D") as Camera3D

	ok(head != null, "the body has a head")
	ok(camera != null, "the head has a camera")
	if head == null or camera == null:
		return

	near(head.position.y, 0.8, 0.0001, "the head hangs 0.8 m under the body")
	near(player.position.y + head.position.y, Tuning.CAMERA_EYE_HEIGHT, 0.0001,
		"the eye is 1.7 m above the feet")
	near(camera.position.length(), 0.0, 0.0001,
		"the camera sits on the pivot and not beside it")
	near(camera.fov, Tuning.CAMERA_BASE_FOV, 0.0001, "the lens is 110 degrees")
	ok(camera.keep_aspect == Camera3D.KEEP_WIDTH,
		"the lens counts the width of the picture")
	ok(camera.current, "the camera is the current one")


## the lens does not open with the speed.
##
## the lens is a number in the Inspector and it stays that number. a view that
## widens as the player goes faster makes the world swim. the player never gets to
## know what the room looks like.
func _test_the_lens_holds(view: Node) -> void:
	heading("the lens")
	var camera := view.get_node_or_null("Player/Head/Camera3D") as Camera3D
	ok(camera != null, "the view has a camera")
	if camera == null:
		return
	near(camera.fov, Tuning.CAMERA_BASE_FOV, 0.0001, "the lens is 110 degrees")

	var names: Array[String] = []
	for entry in view.get_property_list():
		names.append(str(entry.get("name", "")))
	ok(not names.has("fast_field_of_view"), "the lens has no second setting")

	var source := FileAccess.get_file_as_string("res://world/fps/fps_view.gd")
	ok(not source.contains("fast_field_of_view"), "the lens is not opened by speed")
	ok(not source.contains("_open_the_lens"), "the lens is not opened by speed")

	# the wide lens must not bend the walls. a tall lens makes the side
	# walls rake in towards the edges of the picture.
	var aspect := 16.0 / 9.0
	var vfov := 2.0 * rad_to_deg(atan(tan(deg_to_rad(camera.fov) * 0.5) / aspect))
	ok(vfov < 80.0, "the lens is wide across, not tall")


## the dot in the middle of the frame.
func _test_crosshair(view: Node) -> void:
	heading("the crosshair")
	var crosshair := view.get_node_or_null("HUD/Crosshair") as Control
	ok(crosshair != null, "the HUD has a crosshair")
	if crosshair == null:
		return
	near(crosshair.anchor_left, 0.5, 0.0001, "the crosshair is centred")
	near(crosshair.anchor_top, 0.5, 0.0001, "the crosshair is centred")
	near(crosshair.offset_right - crosshair.offset_left, 3.0, 0.01,
		"the crosshair is three pixels across")
	near(crosshair.offset_bottom - crosshair.offset_top, 3.0, 0.01,
		"the crosshair is three pixels across")
	same(crosshair.mouse_filter, Control.MOUSE_FILTER_IGNORE,
		"the crosshair never eats a click")


## the mouse is held in the middle of the screen.
func _test_capture() -> void:
	heading("the mouse")
	var source := FileAccess.get_file_as_string("res://world/fps/fps_view.gd")
	ok(source.contains("MOUSE_MODE_CAPTURED"), "the view captures the mouse")
	ok(source.contains("MOUSE_MODE_VISIBLE"), "the view gives the mouse back")
	if DisplayServer.get_name() == "headless":
		# there is no mouse to capture in a headless run.
		return
	same(int(Input.mouse_mode), int(Input.MOUSE_MODE_CAPTURED),
		"the mouse is captured while the view is up")


## looking around: the pitch stops, and right is right.
func _test_look(view: Node) -> void:
	heading("the look")
	var head := view.get_node_or_null("Player/Head") as Node3D
	if head == null:
		return

	head.look_by_mouse(Vector2(0.0, -100000.0))
	near(head.rotation.x, deg_to_rad(Tuning.CAMERA_PITCH_LIMIT_DEG), 0.001,
		"the pitch stops at 80 degrees up")
	head.look_by_mouse(Vector2(0.0, 100000.0))
	near(head.rotation.x, deg_to_rad(-Tuning.CAMERA_PITCH_LIMIT_DEG), 0.001,
		"the pitch stops at 80 degrees down")

	head.look_by_mouse(Vector2(1000.0, 0.0))
	var forward := -head.global_transform.basis.z
	ok(forward.x > 0.0, "the mouse to the right turns the view to the right")


## the room the player stands in is the section made from the map.
func _test_the_section_is_the_room(view: Node) -> void:
	heading("the section is the room")
	var manager := view.get_tree().root.get_node_or_null("WsSections")
	ok(manager != null, "the section manager is there")
	if manager == null:
		return
	text(str(manager.get("current_section_id")), "P1.02",
		"the view starts in the section made from the map")

	var section: Node = manager.get("current_section")
	ok(section != null, "the section is loaded")
	if section == null:
		return

	var blocks := _blocks(section)
	same(blocks.size(), 5, "the room is a floor and four walls")
	if blocks.size() == 5:
		var floor: Node = blocks[0]
		same(int(floor.get("shape")), KitBlock.Shape.FLOOR, "the floor is a floor")
		var size: Vector3 = floor.get("size")
		near(size.x, 40.0, 0.001, "the floor is as wide as the brush in the map")
		near(size.z, 24.0, 0.001, "the floor is as deep as the brush in the map")
		var place: Vector3 = floor.get("position")
		near(place.y, -0.25, 0.001, "the top of the floor is at zero")

	# the player starts at the section's start checkpoint.
	var player := view.get_node_or_null("Player") as CharacterBody3D
	var start: Vector3 = manager.call("checkpoint_position", "P1.02.start")
	near(player.global_position.x, start.x, 0.001,
		"the player is at the start checkpoint")
	near(player.global_position.y, start.y + 0.9, 0.001,
		"the feet of the player are on the floor")

	var sun := view.get_node_or_null("Sun") as DirectionalLight3D
	ok(sun != null, "the room has a light")
	if sun != null:
		ok(sun.global_transform.basis.z.y > 0.5, "the sun shines down")


## the blocks of a section.
func _blocks(root: Node) -> Array:
	var result: Array = []
	for child in root.get_children():
		if child is KitBlock:
			result.append(child)
	return result
