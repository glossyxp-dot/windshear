# WindShear — the sandbox rooms have to work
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
## a sandbox is a test room outside the campaign. it has its own id, its
## own folder and its own registry, and the game loads it the same way it
## loads a section.
##
## the campaign grid is canon and it must not grow a sandbox. these checks
## hold the two apart and prove that a sandbox really is made, exported and
## found.
extends "res://tests/ws_test.gd"

## the sandbox registry.
const SandboxIndex := preload("res://addons/windshear/world/ws_sandbox_index.gd")
## the designer-authored point.
const KitPoint := preload("res://world/kit/ws_kit_point.gd")
## the exporter.
const Exporter := preload("res://addons/level_tools/ws_section_exporter.gd")
## the builder that makes a new section scene.
const Builder := preload("res://addons/level_tools/ws_section_builder.gd")

## the registry that ships with the project.
const REGISTRY_PATH := "res://data/sandboxes/index.json"
## the campaign index.
const INDEX_PATH := "res://data/sections/index.json"
## where the fixture registry is written.
const FIXTURE_REGISTRY := "user://sandbox_fixture_index.json"
## where the fixture scene is written.
const FIXTURE_SCENE := "user://sandbox_fixture_scene.tscn"


func suite_name() -> String:
	return "the sandboxes stand outside the campaign"


func run_with_scene(scene: Node) -> void:
	_test_the_ids_are_separate()
	_test_the_registry_is_sound()
	_test_the_campaign_grid_is_untouched()
	_test_the_builder_makes_a_sandbox()
	_test_the_export_round_trips_a_sandbox()
	_test_the_registry_is_updated_from_the_scene()
	_test_the_manager_finds_a_sandbox(scene)
	_test_the_registry_is_written_the_same_way_twice()


## a sandbox id and a campaign id may never be the same id.
func _test_the_ids_are_separate() -> void:
	heading("the sandbox ids")
	ok(SandboxIndex.is_allowed_id("SB.01"), "SB.01 is a sandbox id")
	ok(SandboxIndex.is_allowed_id("MOV.01"), "MOV.01 is a sandbox id")
	ok(not SandboxIndex.is_allowed_id("P1.01"), "P1.01 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("20.12"), "20.12 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("P6.01"), "P6.01 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("SB.1"), "SB.1 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("SB.001"), "SB.001 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("SB.00"), "SB.00 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("sb.01"), "sb.01 is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id("SB"), "SB is not a sandbox id")
	ok(not SandboxIndex.is_allowed_id(""), "nothing is not a sandbox id")

	text(SandboxIndex.scene_path_for_id("SB.01"), "res://data/sandboxes/sSB_01.tscn",
		"a sandbox scene lives in the sandbox folder")
	text(SandboxIndex.scene_name_for_id("MOV.02"), "sMOV_02",
		"a sandbox scene is named after its id")


## the registry that ships with the project holds no sandbox yet.
func _test_the_registry_is_sound() -> void:
	heading("the registry")
	ok(FileAccess.file_exists(REGISTRY_PATH), "the sandbox registry is in the project")

	var text := FileAccess.get_file_as_string(REGISTRY_PATH)
	ok(text.contains("windshear.sandbox-index.v1"),
		"the registry says what it is")

	var registry := SandboxIndex.new()
	registry.read()

	var bad_ids: Array = []
	var bad_paths: Array = []
	var bad_names: Array = []
	for sandbox_id in registry.ids():
		if not SandboxIndex.is_allowed_id(sandbox_id):
			bad_ids.append(sandbox_id)
		var entry := registry.entry(sandbox_id)
		if str(entry.get("scene_path", "")) != SandboxIndex.scene_path_for_id(sandbox_id):
			bad_paths.append(sandbox_id)
		if str(entry.get("display_name", "")).strip_edges() == "":
			bad_names.append(sandbox_id)

	ok(bad_ids.is_empty(),
		"every sandbox in the registry has a sandbox id (%s)" % ", ".join(bad_ids))
	ok(bad_paths.is_empty(),
		"every sandbox points at its own scene (%s)" % ", ".join(bad_paths))
	ok(bad_names.is_empty(),
		"every sandbox has a name (%s)" % ", ".join(bad_names))

	# a sandbox that has a scene has to have its data exported, or the
	# build fails on a file nobody looked at.
	var exporter := Exporter.new()
	for sandbox_id in registry.ids():
		var scene_path := registry.scene_path(sandbox_id)
		if not ResourceLoader.exists(scene_path):
			continue
		exporter.sandbox_index.index_path = REGISTRY_PATH
		ok(exporter.check(scene_path, sandbox_id),
			"the data for %s is up to date (%s)" % [sandbox_id, ", ".join(exporter.problems)])


## the campaign grid is canon and a sandbox may not creep into it.
func _test_the_campaign_grid_is_untouched() -> void:
	heading("the campaign grid")
	var file := FileAccess.open(INDEX_PATH, FileAccess.READ)
	ok(file != null, "the campaign index can be read")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	ok(typeof(parsed) == TYPE_DICTIONARY, "the campaign index is a dictionary")
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	var sections: Array = parsed.get("sections", [])
	same(sections.size(), 300, "the grid still holds three hundred sections")
	ok(not parsed.has("sandboxes"), "the campaign index has no sandbox list")

	var strays: Array = []
	for section in sections:
		var section_id := str(section.get("id", ""))
		if SandboxIndex.is_allowed_id(section_id):
			strays.append(section_id)
	same(strays.size(), 0, "no section in the grid is a sandbox id")


## the builder makes a sandbox the same way it makes a section.
func _test_the_builder_makes_a_sandbox() -> void:
	heading("the builder")
	var registry := _fixture_registry()
	var entry := registry.entry("SB.01")
	ok(not entry.is_empty(), "the fixture registry has a SB.01")

	_clear_fixture_scene()
	var builder := Builder.new()
	var built := builder.build("SB.01", FIXTURE_SCENE, entry)
	ok(built, "the builder writes a sandbox scene")
	if not built:
		return

	var packed: PackedScene = load(FIXTURE_SCENE)
	ok(packed != null, "the sandbox scene loads")
	if packed == null:
		return

	var scene := packed.instantiate()
	var points: Array = []
	_collect_points(scene, points)
	same(points.size(), 4, "the sandbox has a trigger, two checkpoints and a split marker")

	var trigger := _point_by_id(scene, "SB.01.trigger")
	ok(trigger != null, "the trigger is named after the sandbox id")
	if trigger != null:
		text(str(trigger.get("section_id")), "SB.01",
			"the trigger says which sandbox it is")
		text(str(trigger.get("end_checkpoint_id")), "SB.01.end",
			"the trigger points at the end checkpoint")

	scene.free()


## a sandbox exports and checks like a section does.
func _test_the_export_round_trips_a_sandbox() -> void:
	heading("the export")
	var registry := _fixture_registry()
	var entry := registry.entry("SB.01")

	_clear_fixture_scene()
	var builder := Builder.new()
	if not builder.build("SB.01", FIXTURE_SCENE, entry):
		ok(false, "the fixture sandbox scene could be written")
		return

	var exporter := Exporter.new()
	exporter.sandbox_index.index_path = FIXTURE_REGISTRY
	var data := exporter.build(FIXTURE_SCENE, "SB.01")
	ok(exporter.problems.is_empty(), "the sandbox has no problems (%s)" % [
		", ".join(exporter.problems)])

	var section: Dictionary = data.get("section", {})
	text(str(section.get("id", "")), "SB.01", "the exported data names the sandbox")
	same(section.get("gates", []).size(), 0, "a sandbox has no gates")

	# the same bytes every time, so the file on disk can be compared.
	var first := exporter.to_text(exporter.build(FIXTURE_SCENE, "SB.01"))
	var second := exporter.to_text(exporter.build(FIXTURE_SCENE, "SB.01"))
	ok(first == second, "the export gives the same bytes every time")


## the game finds a sandbox the same way it finds a section.
func _test_the_manager_finds_a_sandbox(scene: Node) -> void:
	heading("the manager")
	var manager := scene.get_tree().root.get_node_or_null("WsSections")
	ok(manager != null, "the section manager is there")
	if manager == null:
		return

	_fixture_registry()
	var before := str(manager.get("sandbox_index").get("index_path"))
	manager.get("sandbox_index").set("index_path", FIXTURE_REGISTRY)
	manager.call("reload")

	text(str(manager.call("scene_path_for", "SB.01")),
		"res://data/sandboxes/sSB_01.tscn", "the manager knows where the sandbox is")
	ok(not manager.call("section_entry", "SB.01").is_empty(),
		"the manager knows what the sandbox is")
	ok(manager.call("sandbox_ids").has("SB.01"),
		"the manager lists the sandbox")
	ok(manager.call("section_ids").find("SB.01") < 0,
		"the sandbox is not in the campaign order")

	manager.get("sandbox_index").set("index_path", before)
	manager.call("reload")


## the registry is written the same way every time.
func _test_the_registry_is_written_the_same_way_twice() -> void:
	heading("the registry writes")
	var registry := _fixture_registry()
	ok(registry.add("SB.02", "Sandbox SB.02"), "a sandbox can be added")
	ok(not registry.add("SB.02", "Sandbox SB.02"), "a sandbox is not added twice")
	ok(not registry.add("P1.01", "Not a sandbox"), "a campaign id is not a sandbox")

	var first := FileAccess.get_file_as_string(FIXTURE_REGISTRY)
	registry.read()
	ok(registry.write(), "the registry can be written")
	var second := FileAccess.get_file_as_string(FIXTURE_REGISTRY)
	ok(first == second, "the registry gives the same bytes every time")

	same(registry.ids().size(), 2, "the fixture registry holds two sandboxes")
	ok(registry.has("SB.01"), "the fixture registry holds SB.01")
	ok(registry.has("SB.02"), "the fixture registry holds SB.02")


## a rename in the Inspector can be pushed into the sandbox registry.
func _test_the_registry_is_updated_from_the_scene() -> void:
	heading("the registry is updated from the scene")
	var registry := _fixture_registry()

	# the scene is the source of truth, so the name starts there.
	var entry := registry.entry("SB.01")
	entry["display_name"] = "The Movement Room"

	_clear_fixture_scene()
	var builder := Builder.new()
	if not builder.build("SB.01", FIXTURE_SCENE, entry):
		ok(false, "the fixture sandbox scene could be written")
		return

	var exporter := Exporter.new()
	exporter.sandbox_index.index_path = FIXTURE_REGISTRY
	ok(exporter.update_index(FIXTURE_SCENE, "SB.01"),
		"the registry can be updated from the scene (%s)" % [
			", ".join(exporter.problems)])

	var after := SandboxIndex.new()
	after.index_path = FIXTURE_REGISTRY
	after.read()
	text(str(after.entry("SB.01").get("display_name", "")),
		"The Movement Room", "the registry now says what the scene says")


## a registry with a sandbox in it, written to the fixture path.
##
## the fixture is taken away first, so a run starts from nothing and the
## checks do not depend on what the last run left behind.
func _fixture_registry() -> SandboxIndex:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_REGISTRY))
	var registry := SandboxIndex.new()
	registry.index_path = FIXTURE_REGISTRY
	registry.read()
	registry.add("SB.01", "Sandbox SB.01")
	return registry


## takes the fixture scene away, so a build starts from nothing.
func _clear_fixture_scene() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_SCENE))


## collects the designer-authored points in a scene.
func _collect_points(node: Node, points: Array) -> void:
	for child in node.get_children():
		if child is KitPoint:
			points.append(child)
		_collect_points(child, points)


## the point with that id.
func _point_by_id(root: Node, point_id: String) -> Node:
	var points: Array = []
	_collect_points(root, points)
	for point in points:
		if str(point.get("point_id")) == point_id:
			return point
	return null
