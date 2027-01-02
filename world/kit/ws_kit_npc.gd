# WindShear — a character that moves on its own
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
## an NPC is a character that moves on its own. the designer picks what it does:
## stand still, patrol between two points, chase a target, or run away from one.
## it can wear an imported model or a plain capsule, turn to face the way it is
## going, and move at a speed of your choosing. nothing is preset; the behavior,
## the points and the target are all set by hand.
##
## like the rest of the studio's logic, an NPC only moves while the play tool
## says a map is live, so editing a map never sets its characters walking.
@tool
extends Node3D
class_name WSKitNPC

## what an NPC does on its own.
enum Mode {
	IDLE,
	PATROL,
	CHASE,
	FLEE,
}

## the mode names in enum order, for dropdowns.
const MODE_NAMES := ["idle", "patrol", "chase", "flee"]
## the runtime model loader, for glb, gltf and obj bodies.
const ModelLoader := preload("res://world/kit/ws_model_loader.gd")
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## how close the NPC gets before it counts as arrived, in metres.
const ARRIVE := 0.15
## how close a chase gets before it stops following, in metres.
const STOP := 1.0

## what the NPC does on its own.
@export var mode: Mode = Mode.IDLE:
	set(value):
		mode = value
		_refresh()
## how fast the NPC moves, in metres per second.
@export var speed := 3.0:
	set(value):
		speed = maxf(value, 0.0)
		_refresh()
## whether the NPC turns to face the way it is moving.
@export var rotate_to_face := true:
	set(value):
		rotate_to_face = value
		_refresh()
## the first point a patrol walks to.
@export var patrol_from := Vector3.ZERO:
	set(value):
		patrol_from = value
		_refresh()
## the second point a patrol walks to.
@export var patrol_to := Vector3(10.0, 0.0, 0.0):
	set(value):
		patrol_to = value
		_refresh()
## seconds the NPC rests at each end of a patrol.
@export var patrol_pause := 0.0:
	set(value):
		patrol_pause = maxf(value, 0.0)
		_refresh()
## the node a chase or flee NPC follows, found by name.
@export var target_name := "":
	set(value):
		target_name = value
		_refresh()
## how far away a chase will follow, in metres. zero follows forever.
@export var chase_range := 20.0:
	set(value):
		chase_range = maxf(value, 0.0)
		_refresh()
## an imported model the NPC wears. empty draws a plain capsule.
@export_file("*.glb", "*.gltf", "*.obj") var model_path := "":
	set(value):
		model_path = value
		_refresh()
## the colour of the plain capsule body.
@export var body_color := Color(0.55, 0.62, 0.7, 1.0):
	set(value):
		body_color = value
		_refresh()
## how tall and wide the plain capsule body is.
@export var body_size := Vector3(1.0, 2.0, 1.0):
	set(value):
		body_size = value
		_refresh()

var _body: Node3D
var _toward_end := true
var _rest := 0.0


func _ready() -> void:
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	match mode:
		Mode.PATROL:
			_patrol(delta)
		Mode.CHASE:
			_track(delta, false)
		Mode.FLEE:
			_track(delta, true)
		Mode.IDLE:
			pass


## walks between the two patrol points, resting at each end.
func _patrol(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		return
	var goal := patrol_to if _toward_end else patrol_from
	var to_goal := goal - global_position
	to_goal.y = 0.0
	if to_goal.length() <= ARRIVE:
		_toward_end = not _toward_end
		_rest = patrol_pause
		global_position = goal
		return
	_step(to_goal.normalized(), delta)


## moves toward (chase) or away from (flee) the target node.
func _track(delta: float, away: bool) -> void:
	var target := _resolve_target()
	if target == null:
		return
	var to_target := (target as Node3D).global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance <= ARRIVE:
		return
	if chase_range > 0.0 and not away and distance > chase_range:
		return
	_step(to_target.normalized() * (-1.0 if away else 1.0), delta)


## moves one step along a direction and faces the way it went.
func _step(direction: Vector3, delta: float) -> void:
	if direction.length_squared() <= 0.0:
		return
	global_position += direction * speed * delta
	if rotate_to_face:
		var heading := rotation_degrees
		heading.y = rad_to_deg(atan2(direction.x, direction.z))
		rotation_degrees = heading


## builds the model or capsule body when the appearance changes.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_body()
	if Engine.is_editor_hint():
		_build_capsule()
		return
	if not model_path.is_empty():
		var model := ModelLoader.build(model_path)
		if model != null:
			_body = model
			_body.set_meta("ws_npc_generated", true)
			add_child(_body, false, Node.INTERNAL_MODE_BACK)
			return
	_build_capsule()


## draws the plain capsule body.
func _build_capsule() -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = maxf(body_size.x, body_size.z) * 0.5
	mesh.height = maxf(body_size.y, mesh.radius * 2.0)
	mesh.radial_segments = 14
	mesh.rings = 8
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = body_color
	material.roughness = 0.6
	instance.material_override = material
	instance.position = Vector3(0.0, body_size.y * 0.5, 0.0)
	_body = instance
	_body.set_meta("ws_npc_generated", true)
	add_child(_body, false, Node.INTERNAL_MODE_BACK)


## removes the generated body.
func _clear_body() -> void:
	if _body != null and is_instance_valid(_body):
		_body.queue_free()
	_body = null


## finds the chase or flee target by name under the current scene.
func _resolve_target() -> Node3D:
	if target_name.is_empty():
		return null
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var found := tree.current_scene.find_child(target_name, true, false)
	return found as Node3D
