# WindShear — shared 3D tool base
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
## shared 3D viewport helpers: fly navigation, orbit, focus, framing, snapping
## and the local/world transform space switch. tools inherit this or call the
## static helpers directly when they already have their own camera code.
extends Node3D
class_name StudioToolBase

## the translation grid step in metres.
var grid_snap := 0.5
## the angle snap step in degrees: 15, 45 or 90.
var angle_snap_degrees := 15.0
## the scale snap step.
var scale_snap := 0.1
## transform in local space when true, world space when false.
var local_space := true
## drop the selection onto the surface below on End.
var surface_snap := true


## snaps a position to the current grid.
func snap_position(value: Vector3) -> Vector3:
	if grid_snap <= 0.0:
		return value
	return value.snapped(Vector3.ONE * grid_snap)


## snaps an euler angle to the current angle step.
func snap_rotation(degrees: Vector3) -> Vector3:
	if angle_snap_degrees <= 0.0:
		return degrees
	var step := Vector3.ONE * angle_snap_degrees
	return degrees.snapped(step)


## snaps a scale to its step while never allowing zero.
func snap_scale(value: Vector3) -> Vector3:
	if scale_snap <= 0.0:
		return value
	var snapped := value.snapped(Vector3.ONE * scale_snap)
	return Vector3(
		maxf(absf(snapped.x), 0.01),
		maxf(absf(snapped.y), 0.01),
		maxf(absf(snapped.z), 0.01))


## moves a camera with WASD/QE. dragging right mouse is handled by the tools.
static func fly_camera(camera: Camera3D, delta: float, fast: bool = false) -> void:
	if camera == null:
		return
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		move.z += 1.0
	if Input.is_key_pressed(KEY_D):
		move.x += 1.0
	if Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_E):
		move.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		move.y -= 1.0
	if move.length_squared() <= 0.0:
		return
	var speed := 12.0 if fast else 6.0
	camera.position += camera.global_transform.basis * move.normalized() * speed * delta


## orbits a camera around a focus point with the given yaw and pitch deltas.
static func orbit_camera(camera: Camera3D, focus: Vector3, yaw: float,
		pitch: float, distance: float) -> void:
	if camera == null:
		return
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.global_position = focus + dir * maxf(distance, 0.1)
	camera.look_at(focus, Vector3.UP)


## points a camera at a target from a comfortable distance.
func focus_camera(camera: Camera3D, target: Vector3, distance: float = 8.0) -> void:
	if camera == null:
		return
	var forward := -camera.global_transform.basis.z
	camera.global_position = target - forward * maxf(distance, 0.5)
	camera.look_at(target, Vector3.UP)


## frames every point in the list by placing the camera from the bounds.
func frame_points(camera: Camera3D, points: Array) -> void:
	if camera == null or points.is_empty():
		return
	var bounds := AABB(points[0], Vector3.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var center := bounds.get_center()
	var radius := maxf(bounds.size.length() * 0.5, 1.0)
	var forward := -camera.global_transform.basis.z
	camera.global_position = center - forward * radius * 2.4
	camera.look_at(center, Vector3.UP)


## drops a node onto the first physics body under its position. returns the
## new y position, or the current one if nothing is below.
func drop_to_surface(node: Node3D) -> float:
	if node == null or not is_inside_tree():
		return node.position.y if node != null else 0.0
	var space := get_world_3d().direct_space_state
	if space == null:
		return node.global_position.y
	var query := PhysicsRayQueryParameters3D.create(
		node.global_position + Vector3(0.0, 0.1, 0.0),
		node.global_position + Vector3(0.0, -200.0, 0.0))
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return node.global_position.y
	var hit_pos: Variant = hit.get("position", node.global_position)
	if hit_pos is Vector3:
		node.global_position.y = (hit_pos as Vector3).y
	return node.global_position.y


## builds a world/local space toggle with the theme applied.
func make_space_toggle(on_changed: Callable = Callable()) -> CheckButton:
	var button := CheckButton.new()
	button.text = "local"
	button.button_pressed = true
	button.add_theme_font_size_override("font_size", 7)
	button.toggled.connect(func(pressed: bool) -> void:
		local_space = pressed
		button.text = "local" if pressed else "world"
		if on_changed.is_valid():
			on_changed.call(pressed))
	return button
