# WindShear — the health the player carries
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
## this piece gives the player a pool of hit points, so the things that hurt
## other things can hurt them too. it fastens a health component onto the player
## and no more: hazards, projectiles and anything else that deals damage through
## the studio's usual pipeline now wear the player down as well. every blow is
## announced with a signal, and so is the last one, so a game can flash the
## screen, stop the music or bring up a game over in response. a signal can put
## the player back on their feet with a full pool. nothing is preset; the pool,
## the signals and the respawn are set by hand.
##
## like the rest of the studio's logic, this only fastens while the play tool
## says a map is live, so editing a map never attaches health to anybody.
@tool
extends Node3D
class_name WSKitPlayerHealth

## the metadata key that says a map is live.
const LIVE_KEY := "ws_behaviors_live"
## the group sequences, behaviors and spawners share, so a signal can reach it.
const GROUP := "ws_behavior"
## the group the player joins, so this piece can find them.
const PLAYER_GROUP := "player"

## the most hit points the player can hold.
@export var max_health := 100.0:
	set(value):
		max_health = maxf(value, 1.0)
## the player to attach to, found by name. empty attaches to the player group.
@export var target_name := "":
	set(value):
		target_name = value
## a signal broadcast each time the player takes a blow.
@export var hurt_signal := "player_hurt":
	set(value):
		hurt_signal = value
## a signal broadcast when the player's health runs out.
@export var death_signal := "player_died":
	set(value):
		death_signal = value
## a signal that puts the player back on their feet with a full pool.
@export var respawn_signal := "":
	set(value):
		respawn_signal = value

var _player: Node3D
var _health: WSKitHealth


func _ready() -> void:
	add_to_group(GROUP)
	set_process(true)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if _player == null or not is_instance_valid(_player):
		_player = null
		_find_player()
	if _player != null and _health == null:
		_attach_health()


## called by the signal bus; a matching signal restores the player's health.
func receive_signal(signal_name: String) -> void:
	if Engine.is_editor_hint():
		return
	if not Engine.has_meta(LIVE_KEY):
		return
	if respawn_signal.is_empty() or signal_name != respawn_signal:
		return
	_respawn()


## the player's health left right now, or zero before it is attached.
func current_health() -> float:
	return _health.health if _health != null else 0.0


## the fraction of the player's pool still left, from 0 to 1.
func health_fraction() -> float:
	return _health.health_fraction() if _health != null else 0.0


## true once the player's health has run out.
func is_dead() -> bool:
	return _health != null and _health.is_dead()


## finds the player, by name or by the player group.
func _find_player() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if not target_name.is_empty():
		if tree.current_scene != null:
			_player = tree.current_scene.find_child(target_name, true, false) \
				as Node3D
		return
	_player = tree.get_first_node_in_group(PLAYER_GROUP) as Node3D


## fastens a health component onto the player, wired to announce every blow.
func _attach_health() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var health := WSKitHealth.new()
	health.name = "PlayerHealth"
	health.max_health = max_health
	health.health = max_health
	# the player is not removed when they fall; a signal puts them back up.
	health.destroy_on_death = false
	health.flash_on_hit = false
	health.on_hit_signal = hurt_signal
	health.on_death_signal = death_signal
	_player.add_child(health)
	_health = health


## tears the old pool away and fastens a fresh, full one.
func _respawn() -> void:
	if _health != null and is_instance_valid(_health):
		if _player != null and is_instance_valid(_player):
			_player.remove_child(_health)
		_health.free()
	_health = null
	_attach_health()