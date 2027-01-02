# WindShear — a point that makes more of something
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
## a spawner makes more of something: it takes a prefab scene and drops copies
## of it into the world. it can let them all out at once, or one at a time on a
## timer, up to a count you choose, spread in a circle around the spawner. it
## starts on its own, when a named signal arrives, or when something walks into
## it, so an enemy wave, a rain of pickups or a repeating hazard are all built
## from the same piece. nothing is preset; the prefab, the count and the timing
## are set by hand.
##
## like the rest of the studio's logic, a spawner only makes things while the
## play tool says a map is live, and what it makes lives only for that run, so
## editing a map never fills it with copies.
@tool
extends Node3D
class_name WSKitSpawner

## what starts a spawner.
enum Trigger {
	START,
	SIGNAL,
	TOUCH,
}

## the trigger names in enum order, for dropdowns.
const TRIGGER_NAMES := ["start", "signal", "touch"]
## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences and behaviors share, so a signal can start a spawner.
const GROUP := "ws_behavior"
## the golden angle, used to spread copies in a circle without any random number.
const GOLDEN_ANGLE := 2.3999632

## the scene copied for each spawn.
@export_file("*.tscn") var prefab_path := "":
	set(value):
		prefab_path = value
		_prefab = null
		_refresh()
## what starts the spawner.
@export var trigger: Trigger = Trigger.START:
	set(value):
		trigger = value
		_refresh()
## the signal that starts a spawner whose trigger is signal.
@export var signal_in := "":
	set(value):
		signal_in = value
		_refresh()
## how far the touch trigger reaches, in metres.
@export var touch_size := 2.0:
	set(value):
		touch_size = maxf(value, 0.1)
		_refresh()
## how many copies to make.
@export var count := 1:
	set(value):
		count = maxi(value, 0)
		_refresh()
## seconds between copies. zero makes them all at once.
@export var interval := 0.0:
	set(value):
		interval = maxf(value, 0.0)
		_refresh()
## how far around the spawner the copies spread, in metres.
@export var spread_radius := 0.0:
	set(value):
		spread_radius = maxf(value, 0.0)
		_refresh()
## how far above the spawner the copies appear, in metres.
@export var height_offset := 0.0:
	set(value):
		height_offset = value
		_refresh()

var _prefab: PackedScene
var _spawned := 0
var _spawning := false
var _timer := 0.0
var _started := false
var _touched := false
var _area: Area3D


func _ready() -> void:
	add_to_group(GROUP)
	_refresh()
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger == Trigger.START and not _started:
		_started = true
		_begin()
	if trigger == Trigger.TOUCH and _touched:
		_touched = false
		_begin()
	if _spawning:
		_timer += delta
		while interval > 0.0 and _timer >= interval and _spawned < count:
			_timer -= interval
			_spawn_one()
		if _spawned >= count:
			_spawning = false


## called by the signal bus; a matching signal starts the spawner.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if trigger != Trigger.SIGNAL or signal_in.is_empty():
		return
	if signal_name == signal_in:
		_begin()


## starts making copies: all at once when there is no interval, or one per
## interval when there is.
func _begin() -> void:
	if prefab_path.is_empty() or count <= 0:
		return
	_spawned = 0
	_timer = 0.0
	if interval <= 0.0:
		for _i in count:
			_spawn_one()
		_spawning = false
	else:
		_spawning = true


## makes one copy and returns true when it landed.
func _spawn_one() -> bool:
	if _spawned >= count:
		return false
	var scene := _load_prefab()
	if scene == null:
		return false
	var instance := scene.instantiate()
	if not (instance is Node3D):
		instance.free()
		return false
	var parent := get_parent()
	if parent == null:
		instance.free()
		return false
	var node := instance as Node3D
	parent.add_child(node)
	var angle := float(_spawned) * GOLDEN_ANGLE
	node.global_position = global_position + Vector3(
		cos(angle) * spread_radius, height_offset, sin(angle) * spread_radius)
	_spawned += 1
	return true


## the number of copies made so far this run.
func spawned_count() -> int:
	return _spawned


## loads and remembers the prefab scene.
func _load_prefab() -> PackedScene:
	if _prefab != null and is_instance_valid(_prefab):
		return _prefab
	if prefab_path.is_empty() or not ResourceLoader.exists(prefab_path):
		return null
	var resource := ResourceLoader.load(prefab_path)
	if resource is PackedScene:
		_prefab = resource as PackedScene
	return _prefab


## rebuilds the touch trigger volume when the trigger or size changes.
func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear_area()
	if trigger != Trigger.TOUCH or Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.name = "TouchTrigger"
	_area.set_meta("ws_spawner_generated", true)
	_area.monitoring = true
	_area.monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = touch_size
	shape.shape = sphere
	_area.add_child(shape)
	_area.body_entered.connect(_on_body_entered)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)


## removes the generated touch volume.
func _clear_area() -> void:
	if _area != null and is_instance_valid(_area):
		_area.queue_free()
	_area = null


## marks a touch when a physics body enters the volume.
func _on_body_entered(_body: Node3D) -> void:
	_touched = true
