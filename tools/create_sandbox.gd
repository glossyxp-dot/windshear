# WindShear — makes a sandbox room from the command line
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
## makes a sandbox scene and puts it in the sandbox registry.
##
## [codeblock]
## godot --headless --path . --script res://tools/create_sandbox.gd -- SB.01
## [/codeblock]
##
## this is the same thing the **create sandbox scene** button in the level
## tools dock does, so the dock is a shortcut and not a gate. the room
## itself is the designer's: this makes the shell, the trigger, the two
## checkpoints and the split marker, and the designer lays out the space
## with the pieces in `world/kit/`.
##
## a sandbox that is already there is opened, not written over. the builder
## never throws away a room.
extends SceneTree

## the sandbox registry.
const SandboxIndex := preload("res://addons/windshear/world/ws_sandbox_index.gd")
## the builder that makes a new section scene.
const Builder := preload("res://addons/level_tools/ws_section_builder.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var sandbox_id := ""
	for argument in arguments:
		if argument.begins_with("--"):
			continue
		sandbox_id = str(argument).strip_edges()
		break

	if sandbox_id.is_empty():
		printerr("usage: godot --headless --path . --script res://tools/create_sandbox.gd -- SB.01")
		quit(1)
		return

	if not SandboxIndex.is_allowed_id(sandbox_id):
		printerr("%s is not a sandbox id, use something like SB.01" % sandbox_id)
		quit(1)
		return

	var registry := SandboxIndex.new()
	registry.read()

	if not registry.has(sandbox_id):
		if not registry.add(sandbox_id, "Sandbox %s" % sandbox_id):
			printerr("the sandbox registry could not be written")
			quit(1)
			return
		registry.read()
		print("the registry now has %s" % sandbox_id)

	var wanted := registry.scene_path(sandbox_id)
	if ResourceLoader.exists(wanted):
		print("there is already a scene at %s, so nothing was written" % wanted)
		print("open %s to lay it out" % wanted)
		quit(0)
		return

	var builder := Builder.new()
	if not builder.build(sandbox_id, wanted, registry.entry(sandbox_id)):
		if builder.last_problem.is_empty():
			printerr("the sandbox scene could not be written")
		else:
			printerr(builder.last_problem)
		quit(1)
		return

	print("made %s" % wanted)
	print("open it in the editor and lay it out with the pieces in world/kit/")
	quit(0)
