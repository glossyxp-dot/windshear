# WindShear — the self-contained GUI map editor
# Copyright (C) 2026 the WindShear contributors
#
# This program is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation; either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
# more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, see <https://www.gnu.org/licenses/>.
##
## the map editor that replaces the outside tools. one scene, one panel, no
## TrenchBroom.
##
## [br]- add and edit kit blocks, with position and size typed in the panel;
## [br]- import a model (glb, gltf or obj); it is copied into assets/models and
##   its own textures come with it; put a new texture on any block or model;
## [br]- add triggers and the other section points to the room;
## [br]- save the scene and export the section data the game and CI read.
##
## the editor camera flies with WASD and QE, right-drag turns the view, and a
## left click picks the piece under the crosshair. the mouse stays visible so
## the panel is always usable.
extends Node3D

## the kit pieces.
const KitBlock := preload("res://world/kit/ws_kit_block.gd")
const KitProp := preload("res://world/kit/ws_kit_prop.gd")
const KitPoint := preload("res://world/kit/ws_kit_point.gd")
const KitParticles := preload("res://world/kit/ws_kit_particles.gd")
const KitTerrain := preload("res://world/kit/ws_kit_terrain.gd")
const KitLadder := preload("res://world/kit/ws_kit_ladder.gd")
const KitVehicle := preload("res://world/kit/ws_kit_vehicle.gd")
const KitDecal := preload("res://world/kit/ws_kit_decal.gd")
const KitSky := preload("res://world/kit/ws_kit_sky.gd")
const KitSkyActor := preload("res://world/kit/ws_kit_sky_actor.gd")
const KitBehavior := preload("res://world/kit/ws_kit_behavior.gd")
const KitFX := preload("res://world/kit/ws_kit_fx.gd")
const KitUIElement := preload("res://world/kit/ws_kit_ui_element.gd")
const KitSequence := preload("res://world/kit/ws_kit_sequence.gd")
const KitNPC := preload("res://world/kit/ws_kit_npc.gd")
const KitAudio := preload("res://world/kit/ws_kit_audio.gd")
const KitSpawner := preload("res://world/kit/ws_kit_spawner.gd")
const KitHealth := preload("res://world/kit/ws_kit_health.gd")
const KitSensor := preload("res://world/kit/ws_kit_sensor.gd")
const KitPickup := preload("res://world/kit/ws_kit_pickup.gd")
const KitCamera := preload("res://world/kit/ws_kit_camera.gd")
const KitFlow := preload("res://world/kit/ws_kit_flow.gd")
const KitProjectile := preload("res://world/kit/ws_kit_projectile.gd")
const KitShooter := preload("res://world/kit/ws_kit_shooter.gd")
const KitHazard := preload("res://world/kit/ws_kit_hazard.gd")
const KitTeleport := preload("res://world/kit/ws_kit_teleport.gd")
const KitPlatform := preload("res://world/kit/ws_kit_platform.gd")
const KitDoor := preload("res://world/kit/ws_kit_door.gd")
const KitDialog := preload("res://world/kit/ws_kit_dialog.gd")
const KitWeapon := preload("res://world/kit/ws_kit_weapon.gd")
const KitHeal := preload("res://world/kit/ws_kit_heal.gd")
const KitCheckpoint := preload("res://world/kit/ws_kit_checkpoint.gd")
const KitBreakable := preload("res://world/kit/ws_kit_breakable.gd")
const KitPlayerHealth := preload("res://world/kit/ws_kit_player_health.gd")
## the section data exporter.
const Exporter := preload("res://addons/level_tools/ws_section_exporter.gd")
## the section root script, used by the new scene command.
const SectionScript := preload("res://world/kit/ws_section.gd")
## the surface helper, for reloading texture files from disk.
const Surface := preload("res://addons/windshear/render/ws_surface.gd")
## the studio theme.
const StudioTheme := preload("res://studio/studio_theme.gd")
const StudioWidgets := preload("res://studio/studio_widgets.gd")
## the startup splash.
const ToolSplash := preload("res://studio/tool_splash.gd")

## the room that opens by default.
const DEFAULT_SCENE := "res://data/sandboxes/sBaseplate.tscn"

# the panel is laid out in the studio's own units: the project draws at 480x270
# and scales the whole screen, so these numbers match studio.gd exactly.
## the editor panel width, in studio units.
const PANEL_WIDTH := 228.0
## the width of the readout panel at the top left.
const HUD_WIDTH := 164.0
## the font size of the panel rows.
const PANEL_FONT := 7
## the font size of panel titles.
const TITLE_FONT := 8
## the font size of the small readout text.
const STAT_FONT := 7
## the font size of the hint strip.
const HINT_FONT := 6
## the font size inside the file picker.
const DIALOG_FONT := 7
## the height of a tab, in studio units.
const TAB_HEIGHT := 16.0
## the height of a panel button.
const BUTTON_HEIGHT := 14.0
## the height of a value field.
const FIELD_HEIGHT := 16.0
## the height of a knob row.
const ROW_HEIGHT := 17.0
## the width of the label column in a row.
const LABEL_WIDTH := 36.0
## the clickable arrow strip at the right of a value field.
const ARROW_ZONE_WIDTH := 14.0
## how far one click on a value field's arrow moves the number.
const FIELD_STEP := 0.25
## how far one click on a rotation field's arrow turns the piece, in degrees.
const ROT_STEP := 5.0
## how many undo snapshots are kept.
const UNDO_LIMIT := 24

## the panel tabs, in the order they sit on the top edge.
const TAB_GROUPS := ["piece", "block", "model", "fx", "decal", "sky",
	"terrain", "parts", "point", "script", "explorer", "scene"]

## the particle effects in the order the dropdown shows them.
const FX_EFFECTS := ["dust", "sparks", "wind", "smoke", "fire", "artillery",
	"tracers", "rain"]
const TRIGGER_ACTIONS := ["none", "open_gate", "toggle_emit", "start_vehicle",
	"teleport", "play_sound"]

## the terrain brush modes in the order the dropdown shows them.
const BRUSH_MODES := ["raise", "lower", "smooth", "flatten"]

## the point kinds in the order the dropdown shows them.
const POINT_KINDS := [
	"section trigger", "regulation gate", "checkpoint", "wind volume",
	"hazard volume", "filament anchor", "parcel", "spawn", "split marker",
	"custom",
]

## the block shapes in the order the dropdown shows them.
const BLOCK_SHAPES := ["floor", "wall", "platform", "ramp", "wedge", "cylinder", "arch", "stairs", "hollow room"]

## the block materials in the order the dropdown shows them.
const BLOCK_PALETTES := ["surface", "deep", "charcoal", "glow"]

## the point properties that belong to each kind, in the same order as
## POINT_KINDS. the selected point's panel shows only these.
const POINT_KIND_PROPERTIES := {
	0: ["start_checkpoint_id", "end_checkpoint_id", "split_marker_id"],
	1: ["gate_state", "cycle_period_frames", "phase_offset_frames",
		"gate_width", "gate_height"],
	2: [],
	3: ["wind_kind", "wind_strength_mps", "wind_direction_degrees"],
	4: ["hazard_kind", "hazard_damage_per_second"],
	5: ["anchor_type"],
	6: [],
	7: [],
	8: [],
	9: ["custom_type"],
}

var _camera: Camera3D
var _world: Node3D
var _scene_path := DEFAULT_SCENE
var _selected: Node3D
var _selection: Array = []
var _marquee_rect: ColorRect
var _marquee_active := false
var _marquee_start := Vector2.ZERO
var _marquee_current := Vector2.ZERO
var _marquee_moved := false
var _marquee_additive := false
var _drag_start_transforms: Array = []
var _gizmo: MeshInstance3D
var _transform_gizmo: Node3D
var _arrow_nodes: Array = []
var _ring_nodes: Array = []
var _ball_node: MeshInstance3D
var _gizmo_dragging := false
var _gizmo_mode := ""
var _gizmo_axis := 0
var _drag_last_mouse := Vector2.ZERO
var _drag_start_position := Vector3.ZERO
var _drag_start_basis := Basis.IDENTITY
var _drag_start_scale := Vector3.ONE
var _drag_axis_screen := Vector2.ZERO
var _drag_pixels_per_unit := 1.0
var _drag_angle := 0.0
var _drag_scale_factor := 1.0
var _gizmo_scale := 1.0
var _markers_root: Node3D
var _marker_mesh: SphereMesh
var _marker_material: StandardMaterial3D
var _yaw := 0.0
var _pitch := -0.15
var _looking := false
var _last_pick := Vector3(0.0, 1.0, 0.0)
var _theme: Theme
var _status: Label
var _selected_label: Label
var _piece_label: Label
var _scene_label: Label
var _hud_title: Label
var _hud_stats: Label
var _transform_edits := {}
var _block_shape_opt: OptionButton
var _block_size_edits := []
var _block_pos_edits := []
var _kind_opt: OptionButton
var _id_edit: LineEdit
var _file_dialog: FileDialog
var _dialog_action := ""
var _counter := 0
var _group_rows: Dictionary = {}
var _group_tabs: Dictionary = {}
var _active_group := "piece"
var _undo_stack: Array = []
var _redo_stack: Array = []
var _dirty := false
var _snap_enabled := true
var _snap_step := 0.5
var _rot_edits := {}
var _block_palette_opt: OptionButton
var _block_solid_btn: Button
var _snap_btn: Button
var _snap_step_edit: LineEdit
var _piece_shape_opt: OptionButton
var _piece_palette_opt: OptionButton
var _piece_solid_btn: Button
var _piece_ramp_edit: LineEdit
var _piece_steps_edit: LineEdit
var _piece_recolor_rows: Array = []
var _piece_recolor_edit: LineEdit
## true only while the piece tab is being built, so its fields commit on Enter
## and the tool fields built afterwards keep their own behaviour.
var _piece_fields_commit := false
var _piece_name_edit: LineEdit
var _piece_name_row: Control
var _piece_mat_enable_btn: Button
var _piece_mat_color_edit: LineEdit
var _piece_mat_rough_edit: LineEdit
var _piece_mat_metal_edit: LineEdit
var _piece_mat_emit_edit: LineEdit
var _piece_mat_emit_energy_edit: LineEdit
var _piece_uvsx_edit: LineEdit
var _piece_uvsy_edit: LineEdit
var _piece_uvox_edit: LineEdit
var _piece_uvoy_edit: LineEdit
var _piece_uvrot_edit: LineEdit
var _piece_triplanar_btn: Button
var _piece_scale_edit: LineEdit
var _piece_visible_btn: Button
var _piece_kind_opt: OptionButton
var _piece_id_edit: LineEdit
var _piece_section_edit: LineEdit
var _piece_note_edit: LineEdit
var _piece_block_rows: Array = []
var _piece_prop_rows: Array = []
var _piece_point_common_rows: Array = []
var _piece_point_rows: Array = []
var _point_fields: Dictionary = {}
var _point_rows: Dictionary = {}
## the note, property container and add-button row shown only for a custom
## entity, so the from-scratch fields never clutter the other kinds.
var _piece_custom_note: Label
var _piece_custom_box: VBoxContainer
var _piece_custom_add_row: HBoxContainer
## the live property rows, each a {"row", "key", "value"} dictionary.
var _piece_custom_entries: Array = []
## the point the live rows currently mirror. apply only reads the rows when they
## belong to the point being applied, so flipping kinds never wipes a bag.
var _custom_rows_owner: Node
var _scene_id_edit: LineEdit
var _scene_name_edit: LineEdit
var _scene_objective_edit: LineEdit
var _piece_texture_rows: Array = []
var _piece_tile_edit: LineEdit
var _piece_tint_edit: LineEdit
var _piece_resolution_edit: LineEdit
var _piece_particle_rows: Array = []
var _piece_effect_opt: OptionButton
var _piece_amount_edit: LineEdit
var _piece_life_edit: LineEdit
var _piece_speed_edit: LineEdit
var _piece_psize_edit: LineEdit
var _piece_radius_edit: LineEdit
var _piece_color_edit: LineEdit
var _piece_gravity_edits: Array = []
var _piece_emit_btn: Button
var _piece_particle_texture_edit: LineEdit
var _piece_particle_texres_edit: LineEdit
var _fx_effect_opt: OptionButton
var _terrain_size_edits: Array = []
var _terrain_cells_edit: LineEdit
var _brush_radius_edit: LineEdit
var _brush_strength_edit: LineEdit
var _brush_mode_opt: OptionButton
var _sculpt_btn: Button
var _sculpt_enabled := false
var _sculpt_active := false
var _brush_radius := 2.0
var _brush_strength := 0.08
var _brush_mode := 0
var _piece_rigid_btn: Button
var _piece_mass_edit: LineEdit
var _piece_ladder_rows: Array = []
var _piece_climb_edit: LineEdit
var _piece_ladder_scale_edit: LineEdit
var _piece_vehicle_rows: Array = []
var _piece_vehicle_speed_edit: LineEdit
var _piece_vehicle_travel_edit: LineEdit
var _piece_vehicle_scale_edit: LineEdit
var _piece_decal_rows: Array = []
var _piece_decal_opacity_edit: LineEdit
var _decal_size_edits: Array = []
var _decal_resolution_edit: LineEdit
var _decal_tiling_edit: LineEdit
var _decal_opacity_edit: LineEdit
var _piece_sky_rows: Array = []
var _piece_sky_top_edit: LineEdit
var _piece_sky_horizon_edit: LineEdit
var _piece_sky_ground_edit: LineEdit
var _piece_sky_energy_edit: LineEdit
var _piece_sky_ambient_edit: LineEdit
var _piece_sky_fog_edit: LineEdit
var _piece_behavior_rows: Array = []
var _piece_behavior_enabled_btn: Button
var _piece_behavior_event_opt: OptionButton
var _piece_behavior_interval_edit: LineEdit
var _piece_behavior_signal_in_edit: LineEdit
var _piece_behavior_signal_out_edit: LineEdit
var _piece_behavior_action_opt: OptionButton
var _piece_behavior_target_edit: LineEdit
var _piece_behavior_move_edits: Dictionary = {}
var _piece_behavior_speed_edit: LineEdit
var _piece_behavior_touch_edit: LineEdit
var _piece_behavior_cond_var_edit: LineEdit
var _piece_behavior_cond_op_opt: OptionButton
var _piece_behavior_cond_value_edit: LineEdit
var _piece_behavior_set_var_edit: LineEdit
var _piece_behavior_set_value_edit: LineEdit
var _piece_behavior_save_file_edit: LineEdit
var _piece_fx_rows: Array = []
var _piece_fx_target_edit: LineEdit
var _piece_fx_shape_opt: OptionButton
var _piece_fx_shape_size_edits: Dictionary = {}
var _piece_fx_shape_color_edit: LineEdit
var _piece_fx_glow_btn: Button
var _piece_fx_glow_color_edit: LineEdit
var _piece_fx_glow_energy_edit: LineEdit
var _piece_fx_glow_pulse_btn: Button
var _piece_fx_glow_pulse_speed_edit: LineEdit
var _piece_fx_glow_pulse_min_edit: LineEdit
var _piece_fx_glow_pulse_max_edit: LineEdit
var _piece_fx_tint_btn: Button
var _piece_fx_tint_color_edit: LineEdit
var _piece_fx_fade_btn: Button
var _piece_fx_fade_alpha_edit: LineEdit
var _piece_fx_fade_pulse_btn: Button
var _piece_fx_fade_pulse_speed_edit: LineEdit
var _piece_fx_fade_pulse_min_edit: LineEdit
var _piece_fx_fade_pulse_max_edit: LineEdit
var _piece_fx_bob_btn: Button
var _piece_fx_bob_height_edit: LineEdit
var _piece_fx_bob_width_edit: LineEdit
var _piece_fx_bob_speed_edit: LineEdit
var _piece_fx_bob_phase_edit: LineEdit
var _piece_fx_spin_btn: Button
var _piece_fx_spin_speed_edit: LineEdit
var _piece_fx_spin_axis_opt: OptionButton
var _piece_fx_scale_btn: Button
var _piece_fx_scale_amount_edit: LineEdit
var _piece_fx_scale_speed_edit: LineEdit
var _piece_ui_rows: Array = []
var _piece_ui_kind_opt: OptionButton
var _piece_ui_text_edit: LineEdit
var _piece_ui_follow_var_edit: LineEdit
var _piece_ui_texture_edit: LineEdit
var _piece_ui_rect_x_edit: LineEdit
var _piece_ui_rect_y_edit: LineEdit
var _piece_ui_rect_w_edit: LineEdit
var _piece_ui_rect_h_edit: LineEdit
var _piece_ui_color_edit: LineEdit
var _piece_ui_font_size_edit: LineEdit
var _piece_ui_align_opt: OptionButton
var _piece_ui_signal_edit: LineEdit
var _piece_ui_visible_btn: Button
var _piece_ui_show_var_edit: LineEdit
var _piece_sequence_rows: Array = []
var _piece_sequence_timeline: TextEdit
var _piece_sequence_trigger_opt: OptionButton
var _piece_sequence_signal_edit: LineEdit
var _piece_sequence_touch_edit: LineEdit
var _piece_sequence_loop_btn: Button
var _piece_npc_rows: Array = []
var _piece_npc_mode_opt: OptionButton
var _piece_npc_speed_edit: LineEdit
var _piece_npc_face_btn: Button
var _piece_npc_patrol_from_edits: Dictionary = {}
var _piece_npc_patrol_to_edits: Dictionary = {}
var _piece_npc_pause_edit: LineEdit
var _piece_npc_target_edit: LineEdit
var _piece_npc_range_edit: LineEdit
var _piece_npc_model_edit: LineEdit
var _piece_npc_color_edit: LineEdit
var _piece_npc_size_edits: Dictionary = {}
var _piece_audio_rows: Array = []
var _piece_audio_kind_opt: OptionButton
var _piece_audio_stream_edit: LineEdit
var _piece_audio_volume_edit: LineEdit
var _piece_audio_pitch_edit: LineEdit
var _piece_audio_loop_btn: Button
var _piece_audio_autoplay_btn: Button
var _piece_audio_signal_edit: LineEdit
var _piece_audio_distance_edit: LineEdit
var _piece_spawner_rows: Array = []
var _piece_spawner_prefab_edit: LineEdit
var _piece_spawner_trigger_opt: OptionButton
var _piece_spawner_signal_edit: LineEdit
var _piece_spawner_touch_edit: LineEdit
var _piece_spawner_count_edit: LineEdit
var _piece_spawner_interval_edit: LineEdit
var _piece_spawner_spread_edit: LineEdit
var _piece_spawner_height_edit: LineEdit
var _piece_health_rows: Array = []
var _piece_health_max_edit: LineEdit
var _piece_health_current_edit: LineEdit
var _piece_health_damage_signal_edit: LineEdit
var _piece_health_damage_amount_edit: LineEdit
var _piece_health_hit_signal_edit: LineEdit
var _piece_health_death_signal_edit: LineEdit
var _piece_health_destroy_btn: Button
var _piece_health_drop_edit: LineEdit
var _piece_health_flash_btn: Button
var _piece_health_flash_time_edit: LineEdit
var _piece_health_flash_color_edit: LineEdit
var _piece_sensor_rows: Array = []
var _piece_sensor_enter_edit: LineEdit
var _piece_sensor_exit_edit: LineEdit
var _piece_sensor_group_edit: LineEdit
var _piece_sensor_once_btn: Button
var _piece_sensor_size_edit: LineEdit
var _piece_pickup_rows: Array = []
var _piece_pickup_var_edit: LineEdit
var _piece_pickup_amount_edit: LineEdit
var _piece_pickup_mode_opt: OptionButton
var _piece_pickup_signal_edit: LineEdit
var _piece_pickup_sound_edit: LineEdit
var _piece_pickup_respawn_btn: Button
var _piece_pickup_respawn_time_edit: LineEdit
var _piece_pickup_size_edit: LineEdit
var _piece_pickup_group_edit: LineEdit
var _piece_pickup_color_edit: LineEdit
var _piece_camera_rows: Array = []
var _piece_camera_mode_opt: OptionButton
var _piece_camera_target_edit: LineEdit
var _piece_camera_distance_edit: LineEdit
var _piece_camera_height_edit: LineEdit
var _piece_camera_smooth_edit: LineEdit
var _piece_camera_radius_edit: LineEdit
var _piece_camera_orbit_height_edit: LineEdit
var _piece_camera_speed_edit: LineEdit
var _piece_camera_fov_edit: LineEdit
var _piece_camera_cut_edit: LineEdit
var _piece_camera_start_btn: Button
var _piece_flow_rows: Array = []
var _piece_flow_start_edit: LineEdit
var _piece_flow_transitions: TextEdit
var _piece_flow_auto_btn: Button
var _piece_projectile_rows: Array = []
var _piece_projectile_speed_edit: LineEdit
var _piece_projectile_dir_edits: Dictionary = {}
var _piece_projectile_gravity_edit: LineEdit
var _piece_projectile_lifetime_edit: LineEdit
var _piece_projectile_damage_edit: LineEdit
var _piece_projectile_group_edit: LineEdit
var _piece_projectile_pierce_btn: Button
var _piece_projectile_impact_signal_edit: LineEdit
var _piece_projectile_impact_sound_edit: LineEdit
var _piece_projectile_launch_edit: LineEdit
var _piece_projectile_auto_btn: Button
var _piece_projectile_arm_edit: LineEdit
var _piece_projectile_size_edit: LineEdit
var _piece_projectile_color_edit: LineEdit
var _piece_shooter_rows: Array = []
var _piece_shooter_prefab_edit: LineEdit
var _piece_shooter_trigger_opt: OptionButton
var _piece_shooter_signal_edit: LineEdit
var _piece_shooter_count_edit: LineEdit
var _piece_shooter_interval_edit: LineEdit
var _piece_shooter_target_edit: LineEdit
var _piece_shooter_muzzle_edits: Dictionary = {}
var _piece_hazard_rows: Array = []
var _piece_hazard_damage_edit: LineEdit
var _piece_hazard_interval_edit: LineEdit
var _piece_hazard_group_edit: LineEdit
var _piece_hazard_signal_edit: LineEdit
var _piece_hazard_size_edit: LineEdit
var _piece_hazard_color_edit: LineEdit
var _piece_teleport_rows: Array = []
var _piece_teleport_dest_edit: LineEdit
var _piece_teleport_offset_edits: Dictionary = {}
var _piece_teleport_group_edit: LineEdit
var _piece_teleport_signal_edit: LineEdit
var _piece_teleport_cooldown_edit: LineEdit
var _piece_teleport_size_edit: LineEdit
var _piece_teleport_color_edit: LineEdit
var _piece_platform_rows: Array = []
var _piece_platform_a_edits: Dictionary = {}
var _piece_platform_b_edits: Dictionary = {}
var _piece_platform_speed_edit: LineEdit
var _piece_platform_pause_edit: LineEdit
var _piece_platform_size_edits: Dictionary = {}
var _piece_platform_color_edit: LineEdit
var _piece_door_rows: Array = []
var _piece_door_offset_edits: Dictionary = {}
var _piece_door_speed_edit: LineEdit
var _piece_door_autoclose_edit: LineEdit
var _piece_door_startopen_btn: Button
var _piece_door_open_signal_edit: LineEdit
var _piece_door_close_signal_edit: LineEdit
var _piece_door_toggle_signal_edit: LineEdit
var _piece_door_opened_signal_edit: LineEdit
var _piece_door_closed_signal_edit: LineEdit
var _piece_door_size_edits: Dictionary = {}
var _piece_door_color_edit: LineEdit
var _piece_dialog_rows: Array = []
var _piece_dialog_lines: TextEdit
var _piece_dialog_start_edit: LineEdit
var _piece_dialog_advance_edit: LineEdit
var _piece_dialog_end_edit: LineEdit
var _piece_dialog_auto_edit: LineEdit
var _piece_dialog_font_edit: LineEdit
var _piece_dialog_text_color_edit: LineEdit
var _piece_dialog_speaker_color_edit: LineEdit
var _piece_weapon_rows: Array = []
var _piece_weapon_prefab_edit: LineEdit
var _piece_weapon_rate_edit: LineEdit
var _piece_weapon_target_edit: LineEdit
var _piece_weapon_muzzle_edits: Dictionary = {}
var _piece_weapon_signal_edit: LineEdit
var _piece_weapon_sound_edit: LineEdit
var _piece_heal_rows: Array = []
var _piece_heal_amount_edit: LineEdit
var _piece_heal_interval_edit: LineEdit
var _piece_heal_group_edit: LineEdit
var _piece_heal_signal_edit: LineEdit
var _piece_heal_size_edit: LineEdit
var _piece_heal_color_edit: LineEdit
var _piece_checkpoint_rows: Array = []
var _piece_checkpoint_size_edit: LineEdit
var _piece_checkpoint_group_edit: LineEdit
var _piece_checkpoint_offset_edits: Dictionary = {}
var _piece_checkpoint_death_edit: LineEdit
var _piece_checkpoint_respawn_edit: LineEdit
var _piece_checkpoint_signal_edit: LineEdit
var _piece_checkpoint_color_edit: LineEdit
var _piece_checkpoint_active_color_edit: LineEdit
var _piece_breakable_rows: Array = []
var _piece_breakable_health_edit: LineEdit
var _piece_breakable_size_edits: Dictionary = {}
var _piece_breakable_color_edit: LineEdit
var _piece_breakable_signal_edit: LineEdit
var _piece_breakable_drop_edit: LineEdit
var _piece_player_health_rows: Array = []
var _piece_player_health_max_edit: LineEdit
var _piece_player_health_target_edit: LineEdit
var _piece_player_health_hurt_edit: LineEdit
var _piece_player_health_death_edit: LineEdit
var _piece_player_health_respawn_edit: LineEdit
var _piece_actor_rows: Array = []
var _piece_actor_model_edit: LineEdit
var _piece_actor_mscale_edit: LineEdit
var _piece_actor_mrot_edits: Dictionary = {}
var _piece_actor_travel_edit: LineEdit
var _piece_actor_duration_edit: LineEdit
var _piece_actor_interval_edit: LineEdit
var _piece_actor_arc_edit: LineEdit
var _piece_actor_play_btn: Button
var _piece_actor_sound_edit: LineEdit
var _piece_actor_volume_edit: LineEdit
var _piece_actor_pitch_edit: LineEdit
var _piece_actor_loop_btn: Button
var _piece_actor_color_edit: LineEdit
var _piece_actor_swing_btn: Button
var _piece_actor_swing_height_edit: LineEdit
var _piece_actor_swing_width_edit: LineEdit
var _piece_actor_swing_speed_edit: LineEdit
var _piece_actor_ab_btn: Button
var _piece_actor_ab_tex_edit: LineEdit
var _piece_actor_ab_color_edit: LineEdit
var _piece_actor_ab_amount_edit: LineEdit
var _piece_actor_ab_life_edit: LineEdit
var _piece_actor_ab_speed_edit: LineEdit
var _piece_actor_ab_size_edit: LineEdit
var _piece_actor_ab_spread_edit: LineEdit
var _piece_actor_ab_radius_edit: LineEdit
var _piece_actor_ab_offset_edits: Dictionary = {}
var _piece_actor_ab_gravity_edits: Dictionary = {}
var _piece_actor_kind_opt: OptionButton
var _piece_actor_orbit_radius_edit: LineEdit
var _piece_actor_orbit_height_edit: LineEdit
var _piece_actor_orbit_speed_edit: LineEdit
var _piece_actor_fire_mode_opt: OptionButton
var _piece_actor_rof_edit: LineEdit
var _piece_actor_burst_edit: LineEdit
var _piece_actor_burst_pause_edit: LineEdit
var _piece_actor_gun_range_edit: LineEdit
var _piece_actor_tracer_speed_edit: LineEdit
var _piece_actor_tracer_length_edit: LineEdit
var _piece_actor_tracer_width_edit: LineEdit
var _piece_actor_tracer_spread_edit: LineEdit
var _piece_actor_tracer_color_edit: LineEdit
var _piece_actor_tracer_tex_edit: LineEdit
var _piece_actor_muzzle_btn: Button
var _piece_actor_blast_tex_edit: LineEdit
var _piece_actor_blast_color_edit: LineEdit
var _piece_actor_blast_amount_edit: LineEdit
var _piece_actor_blast_life_edit: LineEdit
var _piece_actor_blast_speed_edit: LineEdit
var _piece_actor_blast_size_edit: LineEdit
var _piece_actor_blast_spread_edit: LineEdit
var _piece_actor_blast_radius_edit: LineEdit
var _piece_actor_blast_gravity_edits: Dictionary = {}
var _piece_trigger_rows: Array = []
var _piece_trigger_target_edit: LineEdit
var _piece_trigger_action_opt: OptionButton
var _piece_trigger_value_edit: LineEdit
var _sky_mode_opt: OptionButton
var _skybox_opt: OptionButton
var _skybox_paths: Array = []
var _skybox_kind_opt: OptionButton
var _explorer_list: ItemList
var _explorer_nodes: Array = []
var _explorer_filter_edit: LineEdit
var _prefab_opt: OptionButton
var _prefab_paths: Array = []
var _prefab_name_edit: LineEdit
var _paint_texture := ""
var _paint_tint := Color.WHITE
var _paint_tiling := 0.5
var _paint_resolution := 0
var _paint_palette := 0
var _ladder_size_edits: Array = []
var _ladder_speed_edit: LineEdit
var _vehicle_size_edits: Array = []
var _vehicle_speed_edit: LineEdit
var _vehicle_travel_edit: LineEdit
var _view_layer: CanvasLayer
var _viewport_container: TextureRect
var _subviewport: SubViewport
var _editor_window: Window
var _editor_environment: WorldEnvironment
var _tutorial_layer: CanvasLayer
var _tutorial_label: Label
var _tutorial_next: Button
var _tutorial_back: Button
var _tutorial_steps: Array = []
var _tutorial_step := 0
var _cloud_name_edit: LineEdit
var _cloud_timer: Timer
var _script_edit: TextEdit
var _script_template_opt: OptionButton
var _script_verb_opt: OptionButton
var _script_target_opt: OptionButton
var _script_value_edit: LineEdit
var _script_output: Label
var _script_target_names: Array = []
const SCRIPT_TEMPLATES := {
	"hide a piece": "hide Block\nprint map script ran",
	"recolor a piece": "color Block #ff8844",
	"move and spin": "move Block 0 2 0\nrotate Block 0 45 0",
	"turn particles off": "emit Particles off",
	"show a hidden piece": "show Block",
}
var _cloud_name := "untitled"
var _cloud_saved_path := ""
const CLOUD_DIR := "user://windshear_cloud_maps"



func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# editing a map never runs its behaviors; only the play tool does.
	if Engine.has_meta("ws_behaviors_live"):
		Engine.remove_meta("ws_behaviors_live")
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# let the editor panel live in its own native window when the platform
	# supports separate windows.
	get_window().set("gui_embed_subwindows", false)
	_build_view()
	_build_camera()
	_build_environment()
	_build_gizmo()
	_build_transform_gizmo()
	var args := OS.get_cmdline_user_args()
	var first_scene := ""
	if Engine.has_meta("ws_open_map"):
		first_scene = str(Engine.get_meta("ws_open_map"))
		Engine.remove_meta("ws_open_map")
		_cloud_name = first_scene.get_file().get_basename()
	if args.size() > 0 and not str(args[0]).is_empty() and first_scene.is_empty():
		first_scene = _resolve_scene_path(str(args[0]))
	_build_markers()
	if first_scene.is_empty():
		_new_scene()
	else:
		_load_scene(first_scene)
	_build_file_dialog()
	_build_ui()
	if _file_dialog != null and _theme != null:
		_file_dialog.theme = _build_dialog_theme()
	_cloud_timer = Timer.new()
	_cloud_timer.one_shot = true
	_cloud_timer.wait_time = 0.8
	_cloud_timer.timeout.connect(_on_cloud_timer_timeout)
	add_child(_cloud_timer)
	if _dirty:
		_cloud_timer.start()
	_sync_scene_meta()
	_sync_script_editor()
	_update_selection_ui()
	_refresh_skybox_list()
	_refresh_explorer()
	StudioWidgets.add_workspace_bar(self, "Map")
	if StudioWidgets.wants_splash():
		add_child(ToolSplash.new())
	_set_status("editing " + _scene_path.get_file())
	if not FileAccess.file_exists("user://ws_tutorial_done"):
		_start_tutorial.call_deferred()


## the 3D view sits beside the panel instead of under it.
##
## the left part of the screen is a SubViewport that draws the room. the right
## part is the editor panel, so nothing covers the view the designer is working
## in.
func _build_view() -> void:
	_view_layer = CanvasLayer.new()
	_view_layer.name = "ViewLayer"
	_view_layer.layer = 0
	add_child(_view_layer)
	_viewport_container = TextureRect.new()
	_viewport_container.name = "ViewportContainer"
	_viewport_container.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_viewport_container.stretch_mode = TextureRect.STRETCH_SCALE
	_viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport_container.anchor_left = 0.0
	_viewport_container.anchor_top = 0.0
	_viewport_container.anchor_right = 1.0
	_viewport_container.anchor_bottom = 1.0
	_viewport_container.offset_left = 0.0
	_viewport_container.offset_top = 0.0
	_viewport_container.offset_right = 0.0
	_viewport_container.offset_bottom = 0.0
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_layer.add_child(_viewport_container)
	_subviewport = SubViewport.new()
	_subviewport.name = "EditorViewport"
	_subviewport.own_world_3d = false
	_subviewport.handle_input_locally = false
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view_layer.add_child(_subviewport)
	_viewport_container.texture = _subviewport.get_texture()
	get_window().size_changed.connect(_sync_viewport_size)
	_sync_viewport_size.call_deferred()


## keeps the 3D subviewport at the exact pixel resolution of its part of the
## window, so the picture is not blurred by a fixed guess at the window scale.
func _sync_viewport_size() -> void:
	if _viewport_container == null or _subviewport == null:
		return
	var base := _viewport_container.size
	if base.x <= 1.0 or base.y <= 1.0:
		base = get_viewport().get_visible_rect().size
	var visible := get_viewport().get_visible_rect().size
	var factor := 1.0
	if visible.x > 0.0 and visible.y > 0.0:
		factor = maxf(1.0, maxf(
			float(get_window().size.x) / visible.x,
			float(get_window().size.y) / visible.y))
	_subviewport.size = Vector2i(
		maxi(int(round(base.x * factor)), 1),
		maxi(int(round(base.y * factor)), 1))


## the mouse position inside the 3D view, in the viewport's own pixels.
func _viewport_mouse() -> Vector2:
	if _viewport_container != null and _subviewport != null:
		var local := _viewport_container.get_local_mouse_position()
		var owner_size := _viewport_container.size
		if owner_size.x > 0.0 and owner_size.y > 0.0:
			return Vector2(
				local.x * float(_subviewport.size.x) / owner_size.x,
				local.y * float(_subviewport.size.y) / owner_size.y)
		return local
	return get_viewport().get_mouse_position()


## the mouse position in the view container's own units.
func _container_mouse() -> Vector2:
	if _viewport_container != null:
		return _viewport_container.get_local_mouse_position()
	return get_viewport().get_mouse_position()


## the physics space of the editor's isolated 3D world.
func _editor_space() -> PhysicsDirectSpaceState3D:
	if _subviewport != null:
		var world := _subviewport.find_world_3d()
		if world != null:
			return world.direct_space_state
	return get_world_3d().direct_space_state


## the free-flying editor camera.
func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "EditorCamera"
	_camera.current = true
	_camera.fov = 70.0
	_camera.far = 500.0
	_subviewport.add_child(_camera)
	_camera.global_position = Vector3(0.0, 6.0, 28.0)
	_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)


## the editor's sun and ambient light, so the room is lit like it is in play.
##
## the section scenes carry no light or environment of their own; the first
## person view adds them. the editor needs its own copies, and they sit on the
## editor node so they never end up in the saved scene.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "EditorSun"
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	_subviewport.add_child(sun)

	var environment := _make_editor_environment()
	if environment == null:
		return
	var world_environment := WorldEnvironment.new()
	world_environment.name = "EditorEnvironment"
	world_environment.environment = environment
	_editor_environment = world_environment
	_subviewport.add_child(world_environment)


## a clean private copy of the editor's daylight, with distance fog off so the
## sky stays easy to see while designing. it prefers the project's day light
## files and falls back to a procedural sky, so the editor is never left with a
## black viewport in a project without the WindShear art.
func _make_editor_environment() -> Environment:
	for preferred in [
		"res://assets/environments/act0_day_light.tres",
		"res://assets/environments/section_light.tres",
	]:
		if ResourceLoader.exists(preferred):
			var base_environment := load(preferred) as Environment
			if base_environment != null:
				var environment := base_environment.duplicate() as Environment
				if environment != null:
					environment.fog_enabled = false
					return environment
	return StudioWidgets.procedural_day_environment()


## collects every WSKitSky node under a root.
func _collect_kit_skies(parent: Node, skies: Array) -> void:
	for child in parent.get_children():
		if child is KitSky:
			skies.append(child)
		_collect_kit_skies(child, skies)


## keeps the editor's Environment as the only active one and previews the
## map's sky node in it.
##
## a KitSky inside the edited scene builds its own WorldEnvironment. the editor
## suppresses that internal environment and takes the sky node's Environment
## onto its own EditorEnvironment, so saving the scene never stores the editor
## light and the viewport always shows the sky that will be played.
func _adopt_editor_sky_environment() -> void:
	if _editor_environment == null:
		return
	var chosen: KitSky = null
	if _world != null and is_instance_valid(_world):
		var skies: Array = []
		_collect_kit_skies(_world, skies)
		for raw_sky in skies:
			var sky := raw_sky as KitSky
			if sky == null or not is_instance_valid(sky):
				continue
			sky.take_environment()
			if sky == _selected:
				chosen = sky
		if chosen == null:
			for raw_sky in skies:
				var sky := raw_sky as KitSky
				if sky == null or not is_instance_valid(sky):
					continue
				if chosen == null \
						or (chosen.skybox_path.is_empty() \
						and not sky.skybox_path.is_empty()):
					chosen = sky
	var environment: Environment = null
	if chosen != null:
		environment = chosen.current_environment()
	if environment == null:
		environment = _make_editor_environment()
	if environment != null:
		_editor_environment.environment = environment


## the box that highlights the selected piece.
func _build_gizmo() -> void:
	_gizmo = MeshInstance3D.new()
	_gizmo.name = "SelectionGizmo"
	_gizmo.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.25, 1.0, 0.45, 0.22)
	_gizmo.material_override = material
	_gizmo.visible = false
	_subviewport.add_child(_gizmo)


## builds the translate arrows, rotate rings and scale ball.
func _build_transform_gizmo() -> void:
	_transform_gizmo = Node3D.new()
	_transform_gizmo.name = "TransformGizmo"
	_transform_gizmo.visible = false
	_subviewport.add_child(_transform_gizmo)
	var axis_dirs := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var colors := [
		Color(1.0, 0.25, 0.25, 1.0),
		Color(0.3, 1.0, 0.4, 1.0),
		Color(0.35, 0.6, 1.0, 1.0),
	]
	for axis_index in 3:
		var axis_dir := axis_dirs[axis_index] as Vector3
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = colors[axis_index] as Color
		material.no_depth_test = true
		var arrow_root := Node3D.new()
		_transform_gizmo.add_child(arrow_root)
		var shaft := MeshInstance3D.new()
		var shaft_mesh := CylinderMesh.new()
		shaft_mesh.top_radius = 0.025
		shaft_mesh.bottom_radius = 0.025
		shaft_mesh.height = 0.72
		shaft.mesh = shaft_mesh
		shaft.material_override = material
		shaft.position = axis_dir * 0.36
		shaft.rotation = _axis_cylinder_rotation(axis_index)
		arrow_root.add_child(shaft)
		var tip := MeshInstance3D.new()
		var tip_mesh := CylinderMesh.new()
		tip_mesh.top_radius = 0.0
		tip_mesh.bottom_radius = 0.075
		tip_mesh.height = 0.2
		tip.mesh = tip_mesh
		tip.material_override = material
		tip.position = axis_dir * 0.82
		tip.rotation = _axis_cylinder_rotation(axis_index)
		arrow_root.add_child(tip)
		_arrow_nodes.append(arrow_root)

		var ring_material := StandardMaterial3D.new()
		ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_material.albedo_color = colors[axis_index] as Color
		ring_material.no_depth_test = true
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.08
		torus.outer_radius = 1.16
		torus.rings = 48
		torus.ring_segments = 8
		ring.mesh = torus
		ring.material_override = ring_material
		ring.rotation = _ring_rotation(axis_index)
		_transform_gizmo.add_child(ring)
		_ring_nodes.append(ring)

	var ball_material := StandardMaterial3D.new()
	ball_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball_material.albedo_color = Color(1.0, 0.92, 0.35, 1.0)
	ball_material.no_depth_test = true
	_ball_node = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	_ball_node.mesh = sphere
	_ball_node.material_override = ball_material
	_transform_gizmo.add_child(_ball_node)


## the rotation that lays a Y-up cylinder along an axis.
func _axis_cylinder_rotation(axis_index: int) -> Vector3:
	match axis_index:
		0:
			return Vector3(0.0, 0.0, -PI * 0.5)
		2:
			return Vector3(PI * 0.5, 0.0, 0.0)
	return Vector3.ZERO


## the rotation that lays a Y-up torus around an axis.
func _ring_rotation(axis_index: int) -> Vector3:
	match axis_index:
		0:
			return Vector3(0.0, 0.0, PI * 0.5)
		2:
			return Vector3(PI * 0.5, 0.0, 0.0)
	return Vector3.ZERO


## the editor-only spheres that show where the section points sit.
##
## kit points are plain nodes with no mesh, which is right for the saved scene
## and impossible to click otherwise. the markers are children of the editor,
## not of the edited room, so they never end up in the saved scene.
func _build_markers() -> void:
	_markers_root = Node3D.new()
	_markers_root.name = "PointMarkers"
	_subviewport.add_child(_markers_root)
	_marker_mesh = SphereMesh.new()
	_marker_mesh.radius = 0.22
	_marker_mesh.height = 0.44
	_marker_material = StandardMaterial3D.new()
	_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_material.albedo_color = Color(1.0, 0.78, 0.2)


## rebuilds the editor markers for the points in the edited room.
func _refresh_point_markers() -> void:
	if _markers_root == null:
		return
	for marker in _markers_root.get_children():
		_markers_root.remove_child(marker)
		marker.queue_free()
	if _world == null:
		return
	for child in _world.get_children():
		var show_marker := child is KitPoint or child is KitParticles \
			or child is KitLadder or child is KitDecal
		if child is KitSkyActor:
			# a blank actor has no model yet, so the editor marker is the only
			# thing showing where it sits until a model file is chosen.
			show_marker = not (child as KitSkyActor).has_model()
		if not show_marker:
			continue
		var node := child as Node3D
		var marker := MeshInstance3D.new()
		marker.mesh = _marker_mesh
		marker.material_override = _marker_material
		marker.position = node.global_position
		marker.scale = Vector3.ONE * 1.8 if _selection.has(node) else Vector3.ONE
		_markers_root.add_child(marker)


## the file picker used for model import and texture overrides.
func _build_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.name = "FileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	var home := OS.get_environment("HOME")
	_file_dialog.current_dir = home if not home.is_empty() \
		else ProjectSettings.globalize_path("res://")
	add_child(_file_dialog)
	_file_dialog.file_selected.connect(_on_file_selected)


## turns a user-supplied scene path into one Godot can open.
##
## accepts a res:// path, a path relative to the project or an absolute file
## path. a file inside the project is localised back to res:// so the saved
## scene keeps a portable path.
func _resolve_scene_path(path: String) -> String:
	var raw := path.strip_edges()
	if raw.is_empty():
		return DEFAULT_SCENE
	if raw.begins_with("res://") or raw.begins_with("user://"):
		return raw
	if raw.is_absolute_path():
		return ProjectSettings.localize_path(raw.simplify_path())
	if raw.begins_with("./") or raw.begins_with("../"):
		var cwd_abs := OS.get_environment("PWD").path_join(raw).simplify_path()
		if FileAccess.file_exists(cwd_abs):
			return ProjectSettings.localize_path(cwd_abs)
	var project_abs := ProjectSettings.globalize_path("res://").path_join(raw).simplify_path()
	if FileAccess.file_exists(project_abs):
		return ProjectSettings.localize_path(project_abs)
	if ResourceLoader.exists(raw):
		return raw
	return "res://" + raw.trim_prefix("/")


## loads a section scene into the editor. returns false and leaves the current
## room alone when the file cannot be opened.
func _load_scene(path: String) -> bool:
	var resolved := _resolve_scene_path(path)
	if not FileAccess.file_exists(resolved) and not ResourceLoader.exists(resolved):
		_set_status("could not find " + resolved.get_file())
		return false
	if _dirty and _world != null and resolved != _scene_path:
		_autosave_cloud()
	var resource: Resource = ResourceLoader.load(resolved, "PackedScene",
		ResourceLoader.CACHE_MODE_IGNORE)
	var packed: PackedScene = resource as PackedScene
	if packed == null:
		_set_status("could not open " + resolved.get_file())
		return false
	var replacement := packed.instantiate() as Node3D
	if replacement == null:
		_set_status("could not open " + resolved.get_file())
		return false
	if _world != null:
		if _world.get_parent() != null:
			_world.get_parent().remove_child(_world)
		_world.queue_free()
		_world = null
	_selected = null
	_world = replacement
	_subviewport.add_child(_world)
	_adopt_editor_sky_environment()
	_scene_path = resolved
	_cloud_saved_path = resolved if resolved.begins_with(CLOUD_DIR) else ""
	_cloud_name = resolved.get_file().get_basename()
	if _cloud_name_edit != null:
		_cloud_name_edit.text = _cloud_name
	_dirty = false
	if _cloud_timer != null:
		_cloud_timer.stop()
	_undo_stack.clear()
	_redo_stack.clear()
	_marker_resize_after_load()
	_select(null)
	if _scene_label != null:
		_scene_label.text = resolved.get_file()
	_sync_scene_meta()
	_sync_script_editor()
	_set_status("editing " + resolved.get_file())
	return true


## the markers were built before the first scene loaded; give them a clean list.
func _marker_resize_after_load() -> void:
	if _markers_root != null:
		_refresh_point_markers()


## the studio-style layer: readout top left, hint strip along the bottom and
## the tabbed panel on the right.
func _build_ui() -> void:
	_theme = StudioTheme.build()
	var layer := CanvasLayer.new()
	layer.name = "MapUI"
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.name = "Root"
	root.theme = _theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_build_readout(root)
	_build_hint_strip(root)
	_build_panel(root)
	_marquee_rect = ColorRect.new()
	_marquee_rect.name = "Marquee"
	_marquee_rect.color = Color(0.35, 0.9, 1.0, 0.18)
	_marquee_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_rect.visible = false
	root.add_child(_marquee_rect)


## the top left readout: the editor tab, the scene name, the selected piece and
## how many pieces the room holds.
func _build_readout(root: Control) -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(3.0, 24.0)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)

	var tab := Label.new()
	tab.text = "MAP"
	tab.theme_type_variation = ""
	tab.add_theme_stylebox_override("normal",
		_theme.get_stylebox("pressed", "StudioTab"))
	tab.add_theme_font_size_override("font_size", TITLE_FONT)
	tab.add_theme_color_override("font_color", Color.WHITE)
	tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	tab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tab)

	var panel := PanelContainer.new()
	panel.name = "ReadoutPanel"
	panel.custom_minimum_size = Vector2(HUD_WIDTH, 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	_hud_title = _label(_scene_path.get_file(), TITLE_FONT)
	column.add_child(_hud_title)
	_selected_label = _label("selected: none", STAT_FONT)
	column.add_child(_selected_label)
	_hud_stats = _label("", STAT_FONT)
	column.add_child(_hud_stats)


## the hint strip along the bottom edge, matching the studio's.
func _build_hint_strip(root: Control) -> void:
	var hint_panel := PanelContainer.new()
	hint_panel.name = "HintStrip"
	hint_panel.theme_type_variation = "StudioHint"
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 1.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 3.0
	hint_panel.offset_right = -3.0
	hint_panel.offset_top = -20.0
	hint_panel.offset_bottom = -3.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_panel)

	var hint := _label(
		"LMB pick / drag gizmo / marquee   RMB look   WASD QE fly   Shift fast   Ctrl+G group   Ctrl+A all",
		HINT_FONT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_panel.add_child(hint)


## the tabbed panel on the right side of the screen.
func _build_panel(root: Control) -> void:
	_editor_window = Window.new()
	_editor_window.name = "EditorWindow"
	_editor_window.title = "WindShear Map Editor"
	_editor_window.size = Vector2i(456, 540)
	_editor_window.content_scale_size = Vector2i(int(PANEL_WIDTH), 270)
	_editor_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_editor_window.min_size = Vector2i(280, 300)
	_editor_window.close_requested.connect(_on_editor_window_closed)
	_editor_window.size_changed.connect(_sync_panel_window_height)
	_editor_window.window_input.connect(_on_editor_window_input)
	add_child(_editor_window)
	_sync_panel_window_height.call_deferred()

	var panel_root := Control.new()
	panel_root.name = "PanelRoot"
	panel_root.theme = _theme
	panel_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel_root.anchor_left = 1.0
	panel_root.anchor_right = 1.0
	panel_root.anchor_top = 0.0
	panel_root.anchor_bottom = 1.0
	panel_root.offset_left = -PANEL_WIDTH
	panel_root.offset_right = 0.0
	panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_editor_window.add_child(panel_root)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 0)
	panel_root.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tabs := HFlowContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("h_separation", 1)
	tabs.add_theme_constant_override("v_separation", 2)
	shell.add_child(tabs)

	var tab_group := ButtonGroup.new()
	for group_name in TAB_GROUPS:
		var tab := Button.new()
		tab.text = str(group_name)
		tab.theme_type_variation = "StudioTab"
		tab.toggle_mode = true
		tab.button_group = tab_group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
		tab.button_pressed = str(group_name) == _active_group
		tab.pressed.connect(_on_group_tab.bind(str(group_name)))
		tabs.add_child(tab)
		_group_tabs[str(group_name)] = tab

	var panel := PanelContainer.new()
	panel.name = "EditorPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label("map editor", TITLE_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	_scene_label = _label(_scene_path.get_file(), STAT_FONT)
	_scene_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_scene_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_scene_label)

	var scroll := ScrollContainer.new()
	scroll.name = "Rows"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var rows_root := VBoxContainer.new()
	rows_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_root.add_theme_constant_override("separation", 2)
	scroll.add_child(rows_root)

	for group_name in TAB_GROUPS:
		var group_rows := VBoxContainer.new()
		group_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group_rows.add_theme_constant_override("separation", 2)
		group_rows.visible = str(group_name) == _active_group
		rows_root.add_child(group_rows)
		_group_rows[str(group_name)] = group_rows

	# the piece tab's fields commit on Enter; the tool tabs built after this
	# window keep their own handlers, so the flag only covers the piece fields.
	_piece_fields_commit = true
	_build_piece_group(_group_rows["piece"] as VBoxContainer)
	_piece_fields_commit = false
	_build_block_group(_group_rows["block"] as VBoxContainer)
	_build_model_group(_group_rows["model"] as VBoxContainer)
	_build_fx_group(_group_rows["fx"] as VBoxContainer)
	_build_decal_group(_group_rows["decal"] as VBoxContainer)
	_build_sky_group(_group_rows["sky"] as VBoxContainer)
	_build_terrain_group(_group_rows["terrain"] as VBoxContainer)
	_build_parts_group(_group_rows["parts"] as VBoxContainer)
	_build_point_group(_group_rows["point"] as VBoxContainer)
	_build_script_group(_group_rows["script"] as VBoxContainer)
	_build_explorer_group(_group_rows["explorer"] as VBoxContainer)
	_build_scene_group(_group_rows["scene"] as VBoxContainer)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	column.add_child(buttons)
	var save_button := _button("save")
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_button.pressed.connect(_save_scene)
	buttons.add_child(save_button)
	var export_button := _button("export")
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.pressed.connect(_export_json)
	buttons.add_child(export_button)

	_status = _label("", STAT_FONT)
	_status.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	column.add_child(_status)


func _sync_panel_window_height() -> void:
	if _editor_window == null:
		return
	_editor_window.content_scale_size = Vector2i(
		int(PANEL_WIDTH), maxi(270, int(round(_editor_window.size.y * 0.5))))


## the selected piece tab: its transform, properties, apply, duplicate and
## delete.
func _build_piece_group(col: VBoxContainer) -> void:
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 2)
	top_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	col.add_child(top_row)
	top_row.add_child(_row_label("piece"))
	_piece_label = _label("none", PANEL_FONT)
	_piece_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_piece_label.clip_text = true
	_piece_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(_piece_label)

	_piece_name_edit = _labeled_field_row(col, "name", "", 0.0, false)
	_piece_name_row = _row_of(_piece_name_edit)
	_piece_name_edit.tooltip_text = "rename the selected piece (Enter commits)"
	_piece_name_edit.text_submitted.connect(func(_text: String) -> void:
		_apply_piece_name())

	col.add_child(_labeled_row("pos",
		_make_triple(_transform_edits, "pos", 0.0, FIELD_STEP)))
	col.add_child(_labeled_row("rot",
		_make_triple(_rot_edits, "rot", 0.0, ROT_STEP)))
	col.add_child(_labeled_row("size",
		_make_triple(_transform_edits, "size", 1.0, FIELD_STEP)))
	_piece_recolor_edit = _labeled_field_row(col, "recolor", "ffffff", 0.0)
	_piece_recolor_rows.append(_row_of(_piece_recolor_edit))
	for store in [_transform_edits, _rot_edits]:
		for edit in (store as Dictionary).values():
			if edit is LineEdit:
				(edit as LineEdit).text_submitted.connect(func(_text: String) -> void:
					_apply_transform())

	_piece_shape_opt = _make_option(BLOCK_SHAPES)
	var shape_row := _labeled_row("shape", _piece_shape_opt)
	col.add_child(shape_row)
	_piece_block_rows.append(shape_row)
	_piece_palette_opt = _make_option(BLOCK_PALETTES)
	var palette_row := _labeled_row("palette", _piece_palette_opt)
	col.add_child(palette_row)
	_piece_block_rows.append(palette_row)
	_piece_ramp_edit = _labeled_field_row(col, "rise", "0.00", FIELD_STEP)
	_piece_block_rows.append(_row_of(_piece_ramp_edit))
	_piece_steps_edit = _labeled_field_row(col, "steps", "6", 1.0)
	_piece_block_rows.append(_row_of(_piece_steps_edit))
	_piece_mat_enable_btn = _labeled_toggle_row(col, "procedural material")
	_piece_mat_enable_btn.button_pressed = false
	_piece_mat_enable_btn.text = "off"
	_piece_block_rows.append(_row_of(_piece_mat_enable_btn))
	_piece_mat_color_edit = _labeled_field_row(col, "mat color", "7c8a98", 0.0)
	_piece_block_rows.append(_row_of(_piece_mat_color_edit))
	_piece_mat_rough_edit = _labeled_field_row(col, "rough", "0.75", 0.05)
	_piece_block_rows.append(_row_of(_piece_mat_rough_edit))
	_piece_mat_metal_edit = _labeled_field_row(col, "metal", "0.00", 0.05)
	_piece_block_rows.append(_row_of(_piece_mat_metal_edit))
	_piece_mat_emit_edit = _labeled_field_row(col, "emission", "000000", 0.0)
	_piece_block_rows.append(_row_of(_piece_mat_emit_edit))
	_piece_mat_emit_energy_edit = _labeled_field_row(col, "glow", "1.00", 0.1)
	_piece_block_rows.append(_row_of(_piece_mat_emit_energy_edit))
	_piece_uvsx_edit = _labeled_field_row(col, "uv sx", "1.00", 0.1)
	_piece_block_rows.append(_row_of(_piece_uvsx_edit))
	_piece_uvsy_edit = _labeled_field_row(col, "uv sy", "1.00", 0.1)
	_piece_block_rows.append(_row_of(_piece_uvsy_edit))
	_piece_uvox_edit = _labeled_field_row(col, "uv ox", "0.00", 0.1)
	_piece_block_rows.append(_row_of(_piece_uvox_edit))
	_piece_uvoy_edit = _labeled_field_row(col, "uv oy", "0.00", 0.1)
	_piece_block_rows.append(_row_of(_piece_uvoy_edit))
	_piece_uvrot_edit = _labeled_field_row(col, "uv rot", "0.00", 5.0)
	_piece_block_rows.append(_row_of(_piece_uvrot_edit))
	_piece_triplanar_btn = _labeled_toggle_row(col, "triplanar")
	_piece_triplanar_btn.button_pressed = false
	_piece_triplanar_btn.text = "off"
	_piece_block_rows.append(_row_of(_piece_triplanar_btn))
	_piece_solid_btn = _labeled_toggle_row(col, "solid")
	var solid_row := _row_of(_piece_solid_btn)
	_piece_block_rows.append(solid_row)
	_piece_prop_rows.append(solid_row)

	_piece_scale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	_piece_prop_rows.append(_row_of(_piece_scale_edit))
	_piece_visible_btn = _labeled_toggle_row(col, "visible")
	_piece_prop_rows.append(_row_of(_piece_visible_btn))
	_piece_rigid_btn = _labeled_toggle_row(col, "physics")
	_piece_prop_rows.append(_row_of(_piece_rigid_btn))
	_piece_mass_edit = _labeled_field_row(col, "mass", "5.00", FIELD_STEP)
	_piece_prop_rows.append(_row_of(_piece_mass_edit))

	_piece_climb_edit = _labeled_field_row(col, "climb", "4.00", FIELD_STEP)
	_piece_ladder_rows.append(_row_of(_piece_climb_edit))
	_piece_ladder_scale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	_piece_ladder_rows.append(_row_of(_piece_ladder_scale_edit))

	_piece_vehicle_speed_edit = _labeled_field_row(col, "speed", "4.00", FIELD_STEP)
	_piece_vehicle_rows.append(_row_of(_piece_vehicle_speed_edit))
	_piece_vehicle_travel_edit = _labeled_field_row(col, "travel", "6.00", FIELD_STEP)
	_piece_vehicle_rows.append(_row_of(_piece_vehicle_travel_edit))
	_piece_vehicle_scale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	_piece_vehicle_rows.append(_row_of(_piece_vehicle_scale_edit))

	_piece_kind_opt = _make_option(POINT_KINDS)
	_piece_kind_opt.item_selected.connect(_on_point_kind_chosen)
	var kind_row := _labeled_row("kind", _piece_kind_opt)
	col.add_child(kind_row)
	_piece_point_common_rows.append(kind_row)
	_piece_id_edit = _labeled_field_row(col, "id", "", 0.0)
	_piece_point_common_rows.append(_row_of(_piece_id_edit))
	_piece_section_edit = _labeled_field_row(col, "section", "", 0.0)
	_piece_point_common_rows.append(_row_of(_piece_section_edit))
	_piece_note_edit = _labeled_field_row(col, "note", "", 0.0)
	_piece_point_common_rows.append(_row_of(_piece_note_edit))

	# the point rows only matter for the selected point's kind.
	_add_point_row(col, "start_checkpoint_id", "start id", "", 0.0)
	_add_point_row(col, "end_checkpoint_id", "end id", "", 0.0)
	_add_point_row(col, "split_marker_id", "split id", "", 0.0)
	_add_point_row(col, "gate_state", "gate", "open", 0.0)
	_add_point_row(col, "cycle_period_frames", "period", "0", 1.0)
	_add_point_row(col, "phase_offset_frames", "phase", "0", 1.0)
	_add_point_row(col, "gate_width", "width", "4.00", FIELD_STEP)
	_add_point_row(col, "gate_height", "height", "3.00", FIELD_STEP)
	_add_point_row(col, "wind_kind", "wind", "thermal", 0.0)
	_add_point_row(col, "wind_strength_mps", "strength", "0.00", FIELD_STEP)
	_add_point_row(col, "wind_direction_degrees", "heading", "0.00", ROT_STEP)
	_add_point_row(col, "hazard_kind", "hazard", "fall", 0.0)
	_add_point_row(col, "hazard_damage_per_second", "damage", "0.00", FIELD_STEP)
	_add_point_row(col, "anchor_type", "anchor", "zip", 0.0)

	# the custom entity: a from-scratch type the designer names and fills with
	# any properties they like. nothing is preset; the game ignores it, a fork
	# reads back whatever was written.
	_add_point_row(col, "custom_type", "type", "", 0.0)
	_piece_custom_note = _note_label(
		"custom entity: name your own type, then add as many properties as you like")
	_piece_custom_note.visible = false
	col.add_child(_piece_custom_note)
	_piece_custom_box = VBoxContainer.new()
	_piece_custom_box.add_theme_constant_override("separation", 2)
	_piece_custom_box.visible = false
	col.add_child(_piece_custom_box)
	_piece_custom_add_row = HBoxContainer.new()
	_piece_custom_add_row.add_theme_constant_override("separation", 2)
	_piece_custom_add_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	_piece_custom_add_row.visible = false
	col.add_child(_piece_custom_add_row)
	var custom_add := _button("add property", _on_add_custom_property)
	custom_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_piece_custom_add_row.add_child(custom_add)

	# texture controls shared by blocks, models and terrains.
	_piece_tile_edit = _labeled_field_row(col, "tile", "1.00", FIELD_STEP)
	_piece_texture_rows.append(_row_of(_piece_tile_edit))
	_piece_tint_edit = _labeled_field_row(col, "tint", "ffffff", 0.0)
	_piece_texture_rows.append(_row_of(_piece_tint_edit))
	_piece_resolution_edit = _labeled_field_row(col, "res", "0", 16.0)
	_piece_resolution_edit.tooltip_text = "texture pixels: 0 keeps the source size"
	_piece_texture_rows.append(_row_of(_piece_resolution_edit))

	# particle emitter controls, shown only when a particle node is selected.
	_piece_effect_opt = _make_option(FX_EFFECTS)
	var fx_effect_row := _labeled_row("effect", _piece_effect_opt)
	col.add_child(fx_effect_row)
	_piece_particle_rows.append(fx_effect_row)
	_piece_amount_edit = _labeled_field_row(col, "density", "24", 1.0)
	_piece_particle_rows.append(_row_of(_piece_amount_edit))
	_piece_speed_edit = _labeled_field_row(col, "speed", "0.60", FIELD_STEP)
	_piece_particle_rows.append(_row_of(_piece_speed_edit))
	_piece_radius_edit = _labeled_field_row(col, "reach", "0.30", FIELD_STEP)
	_piece_particle_rows.append(_row_of(_piece_radius_edit))
	_piece_life_edit = _labeled_field_row(col, "length", "1.40", FIELD_STEP)
	_piece_particle_rows.append(_row_of(_piece_life_edit))
	_piece_psize_edit = _labeled_field_row(col, "size", "0.12", FIELD_STEP)
	_piece_particle_rows.append(_row_of(_piece_psize_edit))
	_piece_color_edit = _labeled_field_row(col, "color", "bfbfb8", 0.0)
	_piece_particle_rows.append(_row_of(_piece_color_edit))
	for axis in ["gx", "gy", "gz"]:
		var gravity_edit := _labeled_field_row(col, axis, "0.00", FIELD_STEP)
		_piece_gravity_edits.append(gravity_edit)
		_piece_particle_rows.append(_row_of(gravity_edit))
	_piece_emit_btn = _labeled_toggle_row(col, "emitting")
	_piece_emit_btn.button_pressed = true
	_piece_emit_btn.text = "on"
	_piece_particle_rows.append(_row_of(_piece_emit_btn))
	_piece_particle_texture_edit = _labeled_field_row(col, "texture", "", 0.0)
	_piece_particle_texture_edit.tooltip_text = "picture drawn on every particle of this effect"
	_piece_particle_rows.append(_row_of(_piece_particle_texture_edit))
	_piece_particle_rows.append(_button_pair(col, "texture file...",
		_open_particle_texture_dialog, "clear texture", _clear_texture))
	_piece_particle_texres_edit = _labeled_field_row(col, "tex res", "0", 16.0)
	_piece_particle_texres_edit.tooltip_text = "particle picture pixels: 0 keeps the source size"
	_piece_particle_rows.append(_row_of(_piece_particle_texres_edit))

	_piece_decal_opacity_edit = _labeled_field_row(col, "opacity", "1.00", 0.05)
	_piece_decal_rows.append(_row_of(_piece_decal_opacity_edit))

	_sky_mode_opt = _make_option(["procedural", "panorama", "cubemap"])
	var sky_mode_row := _labeled_row("mode", _sky_mode_opt)
	col.add_child(sky_mode_row)
	_piece_sky_rows.append(sky_mode_row)
	_piece_sky_top_edit = _labeled_field_row(col, "top", "618fbf", 0.0)
	_piece_sky_rows.append(_row_of(_piece_sky_top_edit))
	_piece_sky_horizon_edit = _labeled_field_row(col, "horizon", "c7d1db", 0.0)
	_piece_sky_rows.append(_row_of(_piece_sky_horizon_edit))
	_piece_sky_ground_edit = _labeled_field_row(col, "ground", "292e33", 0.0)
	_piece_sky_rows.append(_row_of(_piece_sky_ground_edit))
	_piece_sky_energy_edit = _labeled_field_row(col, "sky", "1.00", 0.1)
	_piece_sky_rows.append(_row_of(_piece_sky_energy_edit))
	_piece_sky_ambient_edit = _labeled_field_row(col, "ambient", "0.35", 0.05)
	_piece_sky_rows.append(_row_of(_piece_sky_ambient_edit))
	_piece_sky_fog_edit = _labeled_field_row(col, "fog", "0.00", 0.005)
	_piece_sky_rows.append(_row_of(_piece_sky_fog_edit))

	# sky actor controls: a blank actor built entirely from chosen files. pick a
	# behavior, then give it a model, sound, tracers, particles or orbit path.
	var actor_note := _note_label(
		"sky actor starts blank: pick a behavior, then choose model, sound and texture files by hand")
	col.add_child(actor_note)
	_piece_actor_rows.append(actor_note)
	_piece_actor_kind_opt = _make_option(KitSkyActor.KIND_NAMES)
	var actor_kind_row := _labeled_row("behavior", _piece_actor_kind_opt)
	col.add_child(actor_kind_row)
	_piece_actor_rows.append(actor_kind_row)
	_piece_actor_rows.append(_button_pair(col, "load actor file...",
		_open_actor_file_dialog, "save actor...", _open_save_actor_dialog))
	_piece_actor_model_edit = _labeled_field_row(col, "model", "", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_model_edit))
	_piece_actor_rows.append(_button_pair(col, "model file...",
		_open_jet_model_dialog, "clear model", _clear_actor_model))
	_piece_actor_mscale_edit = _labeled_field_row(col, "scale", "1.00", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_mscale_edit))
	var mrot_row := _labeled_row("model rot",
		_make_triple(_piece_actor_mrot_edits, "mrot", 0.0, ROT_STEP))
	col.add_child(mrot_row)
	_piece_actor_rows.append(mrot_row)
	_piece_actor_travel_edit = _labeled_field_row(col, "travel", "90.00", 1.0)
	_piece_actor_rows.append(_row_of(_piece_actor_travel_edit))
	_piece_actor_duration_edit = _labeled_field_row(col, "duration", "4.50", 0.25)
	_piece_actor_rows.append(_row_of(_piece_actor_duration_edit))
	_piece_actor_interval_edit = _labeled_field_row(col, "delay", "3.00", 0.1)
	_piece_actor_rows.append(_row_of(_piece_actor_interval_edit))
	_piece_actor_arc_edit = _labeled_field_row(col, "arc", "0.00", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_arc_edit))
	_piece_actor_play_btn = _labeled_toggle_row(col, "playing")
	_piece_actor_play_btn.button_pressed = true
	_piece_actor_play_btn.text = "on"
	_piece_actor_rows.append(_row_of(_piece_actor_play_btn))
	_piece_actor_color_edit = _labeled_field_row(col, "tint", "ffffff", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_color_edit))
	_piece_actor_swing_btn = _labeled_toggle_row(col, "swing")
	_piece_actor_swing_btn.button_pressed = true
	_piece_actor_swing_btn.text = "on"
	_piece_actor_rows.append(_row_of(_piece_actor_swing_btn))
	_piece_actor_swing_height_edit = _labeled_field_row(col, "swing h", "2.00", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_swing_height_edit))
	_piece_actor_swing_width_edit = _labeled_field_row(col, "swing w", "1.00", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_swing_width_edit))
	_piece_actor_swing_speed_edit = _labeled_field_row(col, "swing spd", "1.50", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_swing_speed_edit))
	_piece_actor_sound_edit = _labeled_field_row(col, "sound", "", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_sound_edit))
	_piece_actor_rows.append(_button_pair(col, "sound file...",
		_open_actor_sound_dialog, "clear sound", _clear_actor_sound))
	_piece_actor_volume_edit = _labeled_field_row(col, "vol db", "-8.0", 0.5)
	_piece_actor_rows.append(_row_of(_piece_actor_volume_edit))
	_piece_actor_pitch_edit = _labeled_field_row(col, "pitch", "1.00", 0.05)
	_piece_actor_rows.append(_row_of(_piece_actor_pitch_edit))
	_piece_actor_loop_btn = _labeled_toggle_row(col, "sound loop")
	_piece_actor_loop_btn.button_pressed = true
	_piece_actor_loop_btn.text = "on"
	_piece_actor_rows.append(_row_of(_piece_actor_loop_btn))
	_piece_actor_ab_btn = _labeled_toggle_row(col, "burner")
	_piece_actor_ab_btn.button_pressed = false
	_piece_actor_ab_btn.text = "off"
	_piece_actor_rows.append(_row_of(_piece_actor_ab_btn))
	_piece_actor_ab_tex_edit = _labeled_field_row(col, "burner tex", "", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_tex_edit))
	_piece_actor_rows.append(_button_pair(col, "burner file...",
		_open_actor_afterburner_texture_dialog, "clear burner", _clear_actor_afterburner_texture))
	_piece_actor_ab_color_edit = _labeled_field_row(col, "burner col", "ff8c2e", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_color_edit))
	_piece_actor_ab_amount_edit = _labeled_field_row(col, "burner amt", "48", 1.0)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_amount_edit))
	_piece_actor_ab_life_edit = _labeled_field_row(col, "burner life", "0.55", 0.05)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_life_edit))
	_piece_actor_ab_speed_edit = _labeled_field_row(col, "burner spd", "8.00", 0.25)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_speed_edit))
	_piece_actor_ab_size_edit = _labeled_field_row(col, "burner size", "0.55", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_size_edit))
	_piece_actor_ab_spread_edit = _labeled_field_row(col, "burner cone", "12.00", 1.0)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_spread_edit))
	_piece_actor_ab_radius_edit = _labeled_field_row(col, "burner rad", "0.12", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_ab_radius_edit))
	var ab_offset_row := _labeled_row("burner pos",
		_make_triple(_piece_actor_ab_offset_edits, "aboff", 0.0, FIELD_STEP))
	(_piece_actor_ab_offset_edits["aboff_x"] as LineEdit).text = "-3.40"
	col.add_child(ab_offset_row)
	_piece_actor_rows.append(ab_offset_row)
	var ab_gravity_row := _labeled_row("burner grav",
		_make_triple(_piece_actor_ab_gravity_edits, "abgrav", 0.0, FIELD_STEP))
	col.add_child(ab_gravity_row)
	_piece_actor_rows.append(ab_gravity_row)

	# orbit behavior: the model circles the actor origin on this path.
	var orbit_note := _note_label("orbit: the model circles the origin")
	col.add_child(orbit_note)
	_piece_actor_rows.append(orbit_note)
	_piece_actor_orbit_radius_edit = _labeled_field_row(col, "radius", "18.00", 0.5)
	_piece_actor_rows.append(_row_of(_piece_actor_orbit_radius_edit))
	_piece_actor_orbit_height_edit = _labeled_field_row(col, "height", "0.00", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_orbit_height_edit))
	_piece_actor_orbit_speed_edit = _labeled_field_row(col, "deg/s", "45.00", 5.0)
	_piece_actor_rows.append(_row_of(_piece_actor_orbit_speed_edit))

	# gunfire behavior: tracer rounds fire along the local -Z axis, with no model.
	var gun_note := _note_label("gunfire: tracer rounds fire along local -Z, no model needed")
	col.add_child(gun_note)
	_piece_actor_rows.append(gun_note)
	_piece_actor_fire_mode_opt = _make_option(KitSkyActor.FIRE_MODE_NAMES)
	var fire_mode_row := _labeled_row("mode", _piece_actor_fire_mode_opt)
	col.add_child(fire_mode_row)
	_piece_actor_rows.append(fire_mode_row)
	_piece_actor_rof_edit = _labeled_field_row(col, "rate/s", "8.00", 0.5)
	_piece_actor_rows.append(_row_of(_piece_actor_rof_edit))
	_piece_actor_burst_edit = _labeled_field_row(col, "burst", "6", 1.0)
	_piece_actor_rows.append(_row_of(_piece_actor_burst_edit))
	_piece_actor_burst_pause_edit = _labeled_field_row(col, "pause", "2.00", 0.1)
	_piece_actor_rows.append(_row_of(_piece_actor_burst_pause_edit))
	_piece_actor_gun_range_edit = _labeled_field_row(col, "range", "90.00", 2.0)
	_piece_actor_rows.append(_row_of(_piece_actor_gun_range_edit))
	_piece_actor_tracer_speed_edit = _labeled_field_row(col, "t spd", "60.00", 2.0)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_speed_edit))
	_piece_actor_tracer_length_edit = _labeled_field_row(col, "t len", "3.00", 0.1)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_length_edit))
	_piece_actor_tracer_width_edit = _labeled_field_row(col, "t thick", "0.08", 0.01)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_width_edit))
	_piece_actor_tracer_spread_edit = _labeled_field_row(col, "t spread", "2.00", 0.5)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_spread_edit))
	_piece_actor_tracer_color_edit = _labeled_field_row(col, "t color", "ffc759", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_color_edit))
	_piece_actor_tracer_tex_edit = _labeled_field_row(col, "t tex", "", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_tracer_tex_edit))
	_piece_actor_rows.append(_button_pair(col, "tracer file...",
		_open_actor_tracer_texture_dialog, "clear tracer", _clear_actor_tracer_texture))
	_piece_actor_muzzle_btn = _labeled_toggle_row(col, "muzzle flash")
	_piece_actor_muzzle_btn.button_pressed = true
	_piece_actor_muzzle_btn.text = "on"
	_piece_actor_rows.append(_row_of(_piece_actor_muzzle_btn))

	# explosion behavior: a timed burst of particles on the delay beat.
	var blast_note := _note_label("explosion: a particle burst, delayed by the delay field above")
	col.add_child(blast_note)
	_piece_actor_rows.append(blast_note)
	_piece_actor_blast_tex_edit = _labeled_field_row(col, "blast tex", "", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_tex_edit))
	_piece_actor_rows.append(_button_pair(col, "blast file...",
		_open_actor_blast_texture_dialog, "clear blast", _clear_actor_blast_texture))
	_piece_actor_blast_color_edit = _labeled_field_row(col, "blast col", "ff9e40", 0.0)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_color_edit))
	_piece_actor_blast_amount_edit = _labeled_field_row(col, "blast amt", "42", 1.0)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_amount_edit))
	_piece_actor_blast_life_edit = _labeled_field_row(col, "blast life", "0.90", 0.05)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_life_edit))
	_piece_actor_blast_speed_edit = _labeled_field_row(col, "blast spd", "6.00", 0.5)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_speed_edit))
	_piece_actor_blast_size_edit = _labeled_field_row(col, "blast size", "1.40", 0.1)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_size_edit))
	_piece_actor_blast_spread_edit = _labeled_field_row(col, "blast cone", "180.00", 5.0)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_spread_edit))
	_piece_actor_blast_radius_edit = _labeled_field_row(col, "blast rad", "0.25", FIELD_STEP)
	_piece_actor_rows.append(_row_of(_piece_actor_blast_radius_edit))
	var blast_gravity_row := _labeled_row("blast grav",
		_make_triple(_piece_actor_blast_gravity_edits, "bgrav", 0.0, FIELD_STEP))
	col.add_child(blast_gravity_row)
	_piece_actor_rows.append(blast_gravity_row)

	# behavior controls: a from-scratch logic entity. pick an event, an action
	# and a signal name; wire behaviors together by signal to make the map react.
	var behavior_note := _note_label(
		"behavior: when the event happens, do the action and fire the output signal")
	col.add_child(behavior_note)
	_piece_behavior_rows.append(behavior_note)
	_piece_behavior_enabled_btn = _labeled_toggle_row(col, "enabled")
	_piece_behavior_enabled_btn.button_pressed = true
	_piece_behavior_enabled_btn.text = "on"
	_piece_behavior_rows.append(_row_of(_piece_behavior_enabled_btn))
	_piece_behavior_event_opt = _make_option(KitBehavior.EVENT_NAMES)
	var behavior_event_row := _labeled_row("event", _piece_behavior_event_opt)
	col.add_child(behavior_event_row)
	_piece_behavior_rows.append(behavior_event_row)
	_piece_behavior_interval_edit = _labeled_field_row(col, "interval", "2.00", 0.1)
	_piece_behavior_rows.append(_row_of(_piece_behavior_interval_edit))
	_piece_behavior_signal_in_edit = _labeled_field_row(col, "wait for", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_signal_in_edit))
	_piece_behavior_signal_out_edit = _labeled_field_row(col, "fire", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_signal_out_edit))
	_piece_behavior_action_opt = _make_option(KitBehavior.ACTION_NAMES)
	var behavior_action_row := _labeled_row("action", _piece_behavior_action_opt)
	col.add_child(behavior_action_row)
	_piece_behavior_rows.append(behavior_action_row)
	_piece_behavior_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_target_edit))
	var behavior_move_row := _labeled_row("move to",
		_make_triple(_piece_behavior_move_edits, "bmove", 0.0, FIELD_STEP))
	col.add_child(behavior_move_row)
	_piece_behavior_rows.append(behavior_move_row)
	_piece_behavior_speed_edit = _labeled_field_row(col, "speed", "1.00", FIELD_STEP)
	_piece_behavior_rows.append(_row_of(_piece_behavior_speed_edit))
	_piece_behavior_touch_edit = _labeled_field_row(col, "touch r", "2.00", FIELD_STEP)
	_piece_behavior_rows.append(_row_of(_piece_behavior_touch_edit))
	var behavior_logic_note := _note_label(
		"logic: a condition makes the rule fire only when a stored variable matches")
	col.add_child(behavior_logic_note)
	_piece_behavior_rows.append(behavior_logic_note)
	_piece_behavior_cond_var_edit = _labeled_field_row(col, "if var", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_cond_var_edit))
	_piece_behavior_cond_op_opt = _make_option(KitBehavior.OP_NAMES)
	var behavior_cond_op_row := _labeled_row("is", _piece_behavior_cond_op_opt)
	col.add_child(behavior_cond_op_row)
	_piece_behavior_rows.append(behavior_cond_op_row)
	_piece_behavior_cond_value_edit = _labeled_field_row(col, "value", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_cond_value_edit))
	_piece_behavior_set_var_edit = _labeled_field_row(col, "set var", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_set_var_edit))
	_piece_behavior_set_value_edit = _labeled_field_row(col, "to", "", 0.0)
	_piece_behavior_rows.append(_row_of(_piece_behavior_set_value_edit))
	_piece_behavior_save_file_edit = _labeled_field_row(col, "save file", "", 0.0)
	_piece_behavior_save_file_edit.tooltip_text = "file the save game / load game actions use"
	_piece_behavior_rows.append(_row_of(_piece_behavior_save_file_edit))

	# effect controls: a stack of independent, tunable modules an object wears.
	# every module carries its own colour, speed, depth and pulse numbers, so a
	# designer shapes the look and motion by hand instead of picking a preset.
	var fx_note := _note_label(
		"effect: switch on as many modules as you like and tune each one")
	col.add_child(fx_note)
	_piece_fx_rows.append(fx_note)
	_piece_fx_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_fx_target_edit.tooltip_text = "node to dress, or empty for this effect's own shape"
	_piece_fx_rows.append(_row_of(_piece_fx_target_edit))
	_piece_fx_shape_opt = _make_option(KitFX.SHAPE_NAMES)
	var fx_shape_row := _labeled_row("shape", _piece_fx_shape_opt)
	col.add_child(fx_shape_row)
	_piece_fx_rows.append(fx_shape_row)
	var fx_size_row := _labeled_row("size",
		_make_triple(_piece_fx_shape_size_edits, "fxsize", 1.0, FIELD_STEP))
	col.add_child(fx_size_row)
	_piece_fx_rows.append(fx_size_row)
	_piece_fx_shape_color_edit = _labeled_field_row(col, "base col", "b3bfc", 0.0)
	_piece_fx_rows.append(_row_of(_piece_fx_shape_color_edit))

	_piece_fx_glow_btn = _labeled_toggle_row(col, "glow")
	_piece_fx_rows.append(_row_of(_piece_fx_glow_btn))
	_piece_fx_glow_color_edit = _labeled_field_row(col, "glow col", "ffd966", 0.0)
	_piece_fx_rows.append(_row_of(_piece_fx_glow_color_edit))
	_piece_fx_glow_energy_edit = _labeled_field_row(col, "glow str", "1.00", 0.1)
	_piece_fx_rows.append(_row_of(_piece_fx_glow_energy_edit))
	_piece_fx_glow_pulse_btn = _labeled_toggle_row(col, "glow pulse")
	_piece_fx_rows.append(_row_of(_piece_fx_glow_pulse_btn))
	_piece_fx_glow_pulse_speed_edit = _labeled_field_row(col, "pulse spd", "1.00", 0.1)
	_piece_fx_rows.append(_row_of(_piece_fx_glow_pulse_speed_edit))
	_piece_fx_glow_pulse_min_edit = _labeled_field_row(col, "pulse min", "0.40", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_glow_pulse_min_edit))
	_piece_fx_glow_pulse_max_edit = _labeled_field_row(col, "pulse max", "1.00", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_glow_pulse_max_edit))

	_piece_fx_tint_btn = _labeled_toggle_row(col, "tint")
	_piece_fx_rows.append(_row_of(_piece_fx_tint_btn))
	_piece_fx_tint_color_edit = _labeled_field_row(col, "tint col", "ffffff", 0.0)
	_piece_fx_rows.append(_row_of(_piece_fx_tint_color_edit))

	_piece_fx_fade_btn = _labeled_toggle_row(col, "fade")
	_piece_fx_rows.append(_row_of(_piece_fx_fade_btn))
	_piece_fx_fade_alpha_edit = _labeled_field_row(col, "opacity", "1.00", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_fade_alpha_edit))
	_piece_fx_fade_pulse_btn = _labeled_toggle_row(col, "fade pulse")
	_piece_fx_rows.append(_row_of(_piece_fx_fade_pulse_btn))
	_piece_fx_fade_pulse_speed_edit = _labeled_field_row(col, "fade spd", "1.00", 0.1)
	_piece_fx_rows.append(_row_of(_piece_fx_fade_pulse_speed_edit))
	_piece_fx_fade_pulse_min_edit = _labeled_field_row(col, "fade min", "0.30", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_fade_pulse_min_edit))
	_piece_fx_fade_pulse_max_edit = _labeled_field_row(col, "fade max", "1.00", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_fade_pulse_max_edit))

	_piece_fx_bob_btn = _labeled_toggle_row(col, "bob")
	_piece_fx_rows.append(_row_of(_piece_fx_bob_btn))
	_piece_fx_bob_height_edit = _labeled_field_row(col, "bob h", "1.00", FIELD_STEP)
	_piece_fx_rows.append(_row_of(_piece_fx_bob_height_edit))
	_piece_fx_bob_width_edit = _labeled_field_row(col, "bob w", "0.50", FIELD_STEP)
	_piece_fx_rows.append(_row_of(_piece_fx_bob_width_edit))
	_piece_fx_bob_speed_edit = _labeled_field_row(col, "bob spd", "1.50", FIELD_STEP)
	_piece_fx_rows.append(_row_of(_piece_fx_bob_speed_edit))
	_piece_fx_bob_phase_edit = _labeled_field_row(col, "bob phase", "0.00", FIELD_STEP)
	_piece_fx_rows.append(_row_of(_piece_fx_bob_phase_edit))

	_piece_fx_spin_btn = _labeled_toggle_row(col, "spin")
	_piece_fx_rows.append(_row_of(_piece_fx_spin_btn))
	_piece_fx_spin_speed_edit = _labeled_field_row(col, "spin spd", "45.00", 5.0)
	_piece_fx_rows.append(_row_of(_piece_fx_spin_speed_edit))
	_piece_fx_spin_axis_opt = _make_option(KitFX.SPIN_AXIS_NAMES)
	var fx_spin_axis_row := _labeled_row("spin axis", _piece_fx_spin_axis_opt)
	col.add_child(fx_spin_axis_row)
	_piece_fx_rows.append(fx_spin_axis_row)

	_piece_fx_scale_btn = _labeled_toggle_row(col, "scale pulse")
	_piece_fx_rows.append(_row_of(_piece_fx_scale_btn))
	_piece_fx_scale_amount_edit = _labeled_field_row(col, "scale amt", "0.15", 0.05)
	_piece_fx_rows.append(_row_of(_piece_fx_scale_amount_edit))
	_piece_fx_scale_speed_edit = _labeled_field_row(col, "scale spd", "2.00", 0.1)
	_piece_fx_rows.append(_row_of(_piece_fx_scale_speed_edit))

	# UI element controls: one modular piece of the interface. a label, button,
	# panel or image, placed in screen space, with a button firing a signal.
	var ui_note := _note_label(
		"UI element: a label, button, panel or image in screen space")
	col.add_child(ui_note)
	_piece_ui_rows.append(ui_note)
	_piece_ui_kind_opt = _make_option(KitUIElement.KIND_NAMES)
	var ui_kind_row := _labeled_row("kind", _piece_ui_kind_opt)
	col.add_child(ui_kind_row)
	_piece_ui_rows.append(ui_kind_row)
	_piece_ui_text_edit = _labeled_field_row(col, "text", "", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_text_edit))
	_piece_ui_follow_var_edit = _labeled_field_row(col, "follow var", "", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_follow_var_edit))
	_piece_ui_texture_edit = _labeled_field_row(col, "image", "", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_texture_edit))
	_piece_ui_rows.append(_button_pair(col, "image file...",
		_open_ui_texture_dialog, "clear image", _clear_ui_texture))
	_piece_ui_rect_x_edit = _labeled_field_row(col, "x", "0.05", 0.01)
	_piece_ui_rows.append(_row_of(_piece_ui_rect_x_edit))
	_piece_ui_rect_y_edit = _labeled_field_row(col, "y", "0.05", 0.01)
	_piece_ui_rows.append(_row_of(_piece_ui_rect_y_edit))
	_piece_ui_rect_w_edit = _labeled_field_row(col, "w", "0.30", 0.01)
	_piece_ui_rows.append(_row_of(_piece_ui_rect_w_edit))
	_piece_ui_rect_h_edit = _labeled_field_row(col, "h", "0.08", 0.01)
	_piece_ui_rows.append(_row_of(_piece_ui_rect_h_edit))
	_piece_ui_color_edit = _labeled_field_row(col, "color", "ffffff", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_color_edit))
	_piece_ui_font_size_edit = _labeled_field_row(col, "font", "12", 1.0)
	_piece_ui_rows.append(_row_of(_piece_ui_font_size_edit))
	_piece_ui_align_opt = _make_option(KitUIElement.ALIGN_NAMES)
	var ui_align_row := _labeled_row("align", _piece_ui_align_opt)
	col.add_child(ui_align_row)
	_piece_ui_rows.append(ui_align_row)
	_piece_ui_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_signal_edit))
	_piece_ui_visible_btn = _labeled_toggle_row(col, "visible")
	_piece_ui_visible_btn.button_pressed = true
	_piece_ui_visible_btn.text = "on"
	_piece_ui_rows.append(_row_of(_piece_ui_visible_btn))
	_piece_ui_show_var_edit = _labeled_field_row(col, "show when var", "", 0.0)
	_piece_ui_rows.append(_row_of(_piece_ui_show_var_edit))

	# sequence controls: a cutscene or event written as a short timeline of
	# steps, each line waiting, moving, showing, hiding, setting or signalling.
	var sequence_note := _note_label(
		"sequence: write a cutscene, one step per line")
	col.add_child(sequence_note)
	_piece_sequence_rows.append(sequence_note)
	_piece_sequence_timeline = TextEdit.new()
	_piece_sequence_timeline.custom_minimum_size = Vector2(0.0, 90.0)
	_piece_sequence_timeline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piece_sequence_timeline.add_theme_font_size_override("font_size", 7)
	_piece_sequence_timeline.tooltip_text = "one step per line: wait 1.5 / move Door 0,3,0 / show Key / hide Door / set has_key true / signal door_open"
	col.add_child(_piece_sequence_timeline)
	_piece_sequence_rows.append(_piece_sequence_timeline)
	_piece_sequence_trigger_opt = _make_option(KitSequence.TRIGGER_NAMES)
	var sequence_trigger_row := _labeled_row("start on", _piece_sequence_trigger_opt)
	col.add_child(sequence_trigger_row)
	_piece_sequence_rows.append(sequence_trigger_row)
	_piece_sequence_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_sequence_rows.append(_row_of(_piece_sequence_signal_edit))
	_piece_sequence_touch_edit = _labeled_field_row(col, "touch r", "2.00", FIELD_STEP)
	_piece_sequence_rows.append(_row_of(_piece_sequence_touch_edit))
	_piece_sequence_loop_btn = _labeled_toggle_row(col, "loop")
	_piece_sequence_loop_btn.button_pressed = false
	_piece_sequence_loop_btn.text = "off"
	_piece_sequence_rows.append(_row_of(_piece_sequence_loop_btn))

	# NPC controls: a character that moves on its own. pick what it does, where
	# it walks, and what it chases or runs from. it wears a model or a capsule.
	var npc_note := _note_label("NPC: a character that moves on its own")
	col.add_child(npc_note)
	_piece_npc_rows.append(npc_note)
	_piece_npc_mode_opt = _make_option(KitNPC.MODE_NAMES)
	var npc_mode_row := _labeled_row("does", _piece_npc_mode_opt)
	col.add_child(npc_mode_row)
	_piece_npc_rows.append(npc_mode_row)
	_piece_npc_speed_edit = _labeled_field_row(col, "speed", "3.00", 0.25)
	_piece_npc_rows.append(_row_of(_piece_npc_speed_edit))
	_piece_npc_face_btn = _labeled_toggle_row(col, "face way")
	_piece_npc_face_btn.button_pressed = true
	_piece_npc_face_btn.text = "on"
	_piece_npc_rows.append(_row_of(_piece_npc_face_btn))
	var npc_from_row := _labeled_row("patrol A",
		_make_triple(_piece_npc_patrol_from_edits, "npca", 0.0, FIELD_STEP))
	col.add_child(npc_from_row)
	_piece_npc_rows.append(npc_from_row)
	var npc_to_row := _labeled_row("patrol B",
		_make_triple(_piece_npc_patrol_to_edits, "npcb", 10.0, FIELD_STEP))
	col.add_child(npc_to_row)
	_piece_npc_rows.append(npc_to_row)
	_piece_npc_pause_edit = _labeled_field_row(col, "pause", "0.00", 0.1)
	_piece_npc_rows.append(_row_of(_piece_npc_pause_edit))
	_piece_npc_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_npc_rows.append(_row_of(_piece_npc_target_edit))
	_piece_npc_range_edit = _labeled_field_row(col, "range", "20.00", 1.0)
	_piece_npc_rows.append(_row_of(_piece_npc_range_edit))
	_piece_npc_model_edit = _labeled_field_row(col, "model", "", 0.0)
	_piece_npc_rows.append(_row_of(_piece_npc_model_edit))
	_piece_npc_rows.append(_button_pair(col, "model file...",
		_open_npc_model_dialog, "clear model", _clear_npc_model))
	_piece_npc_color_edit = _labeled_field_row(col, "body col", "8c9eb3", 0.0)
	_piece_npc_rows.append(_row_of(_piece_npc_color_edit))
	var npc_size_row := _labeled_row("body size",
		_make_triple(_piece_npc_size_edits, "npcs", 1.0, FIELD_STEP))
	col.add_child(npc_size_row)
	_piece_npc_rows.append(npc_size_row)

	# audio controls: a sound or a music track. pick the file and how it plays;
	# it sounds on its own, on a signal, or both.
	var audio_note := _note_label("audio: a sound or a music track")
	col.add_child(audio_note)
	_piece_audio_rows.append(audio_note)
	_piece_audio_kind_opt = _make_option(KitAudio.KIND_NAMES)
	var audio_kind_row := _labeled_row("kind", _piece_audio_kind_opt)
	col.add_child(audio_kind_row)
	_piece_audio_rows.append(audio_kind_row)
	_piece_audio_stream_edit = _labeled_field_row(col, "file", "", 0.0)
	_piece_audio_rows.append(_row_of(_piece_audio_stream_edit))
	_piece_audio_rows.append(_button_pair(col, "sound file...",
		_open_audio_stream_dialog, "clear sound", _clear_audio_stream))
	_piece_audio_volume_edit = _labeled_field_row(col, "vol db", "0.0", 0.5)
	_piece_audio_rows.append(_row_of(_piece_audio_volume_edit))
	_piece_audio_pitch_edit = _labeled_field_row(col, "pitch", "1.00", 0.05)
	_piece_audio_rows.append(_row_of(_piece_audio_pitch_edit))
	_piece_audio_loop_btn = _labeled_toggle_row(col, "loop")
	_piece_audio_rows.append(_row_of(_piece_audio_loop_btn))
	_piece_audio_autoplay_btn = _labeled_toggle_row(col, "autoplay")
	_piece_audio_rows.append(_row_of(_piece_audio_autoplay_btn))
	_piece_audio_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_audio_rows.append(_row_of(_piece_audio_signal_edit))
	_piece_audio_distance_edit = _labeled_field_row(col, "range", "60.00", 2.0)
	_piece_audio_rows.append(_row_of(_piece_audio_distance_edit))

	# spawner controls: a point that makes copies of a prefab. pick the prefab,
	# the count and the timing; it starts on its own, on a signal, or on touch.
	var spawner_note := _note_label("spawner: makes copies of a prefab scene")
	col.add_child(spawner_note)
	_piece_spawner_rows.append(spawner_note)
	_piece_spawner_prefab_edit = _labeled_field_row(col, "prefab", "", 0.0)
	_piece_spawner_rows.append(_row_of(_piece_spawner_prefab_edit))
	_piece_spawner_rows.append(_button_pair(col, "prefab file...",
		_open_spawner_prefab_dialog, "clear prefab", _clear_spawner_prefab))
	_piece_spawner_trigger_opt = _make_option(KitSpawner.TRIGGER_NAMES)
	var spawner_trigger_row := _labeled_row("start on", _piece_spawner_trigger_opt)
	col.add_child(spawner_trigger_row)
	_piece_spawner_rows.append(spawner_trigger_row)
	_piece_spawner_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_spawner_rows.append(_row_of(_piece_spawner_signal_edit))
	_piece_spawner_touch_edit = _labeled_field_row(col, "touch r", "2.00", FIELD_STEP)
	_piece_spawner_rows.append(_row_of(_piece_spawner_touch_edit))
	_piece_spawner_count_edit = _labeled_field_row(col, "count", "1", 1.0)
	_piece_spawner_rows.append(_row_of(_piece_spawner_count_edit))
	_piece_spawner_interval_edit = _labeled_field_row(col, "interval", "0.00", 0.1)
	_piece_spawner_rows.append(_row_of(_piece_spawner_interval_edit))
	_piece_spawner_spread_edit = _labeled_field_row(col, "spread", "0.00", FIELD_STEP)
	_piece_spawner_rows.append(_row_of(_piece_spawner_spread_edit))
	_piece_spawner_height_edit = _labeled_field_row(col, "height", "0.00", FIELD_STEP)
	_piece_spawner_rows.append(_row_of(_piece_spawner_height_edit))

	# health controls: give anything that can be hurt a pool of hit points, a
	# way to be damaged, and a death that fires a signal and can drop something.
	var health_note := _note_label("health: hit points, damage and death")
	col.add_child(health_note)
	_piece_health_rows.append(health_note)
	_piece_health_max_edit = _labeled_field_row(col, "max hp", "100", 1.0)
	_piece_health_rows.append(_row_of(_piece_health_max_edit))
	_piece_health_current_edit = _labeled_field_row(col, "hp", "100", 1.0)
	_piece_health_rows.append(_row_of(_piece_health_current_edit))
	_piece_health_damage_signal_edit = _labeled_field_row(col, "hurt by", "", 0.0)
	_piece_health_rows.append(_row_of(_piece_health_damage_signal_edit))
	_piece_health_damage_amount_edit = _labeled_field_row(col, "dmg", "10.00", 1.0)
	_piece_health_rows.append(_row_of(_piece_health_damage_amount_edit))
	_piece_health_hit_signal_edit = _labeled_field_row(col, "on hit", "", 0.0)
	_piece_health_rows.append(_row_of(_piece_health_hit_signal_edit))
	_piece_health_death_signal_edit = _labeled_field_row(col, "on death", "", 0.0)
	_piece_health_rows.append(_row_of(_piece_health_death_signal_edit))
	_piece_health_destroy_btn = _labeled_toggle_row(col, "vanish")
	_piece_health_destroy_btn.button_pressed = true
	_piece_health_destroy_btn.text = "on"
	_piece_health_rows.append(_row_of(_piece_health_destroy_btn))
	_piece_health_drop_edit = _labeled_field_row(col, "drop", "", 0.0)
	_piece_health_rows.append(_row_of(_piece_health_drop_edit))
	_piece_health_rows.append(_button_pair(col, "drop file...",
		_open_health_drop_dialog, "clear drop", _clear_health_drop))
	_piece_health_flash_btn = _labeled_toggle_row(col, "flash")
	_piece_health_flash_btn.button_pressed = true
	_piece_health_flash_btn.text = "on"
	_piece_health_rows.append(_row_of(_piece_health_flash_btn))
	_piece_health_flash_time_edit = _labeled_field_row(col, "flash t", "0.12", 0.01)
	_piece_health_rows.append(_row_of(_piece_health_flash_time_edit))
	_piece_health_flash_color_edit = _labeled_field_row(col, "flash col", "ff4033", 0.0)
	_piece_health_rows.append(_row_of(_piece_health_flash_color_edit))

	# sensor controls: a zone that fires a signal when something enters and when
	# something leaves, so a plate, a door trigger or a music zone is one piece.
	var sensor_note := _note_label("sensor: a zone that notices entering and leaving")
	col.add_child(sensor_note)
	_piece_sensor_rows.append(sensor_note)
	_piece_sensor_enter_edit = _labeled_field_row(col, "enter sig", "", 0.0)
	_piece_sensor_rows.append(_row_of(_piece_sensor_enter_edit))
	_piece_sensor_exit_edit = _labeled_field_row(col, "exit sig", "", 0.0)
	_piece_sensor_rows.append(_row_of(_piece_sensor_exit_edit))
	_piece_sensor_group_edit = _labeled_field_row(col, "watches", "player", 0.0)
	_piece_sensor_rows.append(_row_of(_piece_sensor_group_edit))
	_piece_sensor_once_btn = _labeled_toggle_row(col, "once")
	_piece_sensor_rows.append(_row_of(_piece_sensor_once_btn))
	_piece_sensor_size_edit = _labeled_field_row(col, "size", "2.00", 0.1)
	_piece_sensor_rows.append(_row_of(_piece_sensor_size_edit))

	# pickup controls: a collectible that hands over a gift, fires a signal,
	# plays a sound and vanishes, and can come back after a while.
	var pickup_note := _note_label("pickup: a thing you walk over and collect")
	col.add_child(pickup_note)
	_piece_pickup_rows.append(pickup_note)
	_piece_pickup_var_edit = _labeled_field_row(col, "gives", "coins", 0.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_var_edit))
	_piece_pickup_amount_edit = _labeled_field_row(col, "amount", "1.00", 1.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_amount_edit))
	_piece_pickup_mode_opt = _make_option(KitPickup.MODE_NAMES)
	var pickup_mode_row := _labeled_row("mode", _piece_pickup_mode_opt)
	col.add_child(pickup_mode_row)
	_piece_pickup_rows.append(pickup_mode_row)
	_piece_pickup_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_signal_edit))
	_piece_pickup_sound_edit = _labeled_field_row(col, "sound", "", 0.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_sound_edit))
	_piece_pickup_rows.append(_button_pair(col, "sound file...",
		_open_pickup_sound_dialog, "clear sound", _clear_pickup_sound))
	_piece_pickup_respawn_btn = _labeled_toggle_row(col, "respawn")
	_piece_pickup_rows.append(_row_of(_piece_pickup_respawn_btn))
	_piece_pickup_respawn_time_edit = _labeled_field_row(col, "respawn t", "5.00", 0.5)
	_piece_pickup_rows.append(_row_of(_piece_pickup_respawn_time_edit))
	_piece_pickup_size_edit = _labeled_field_row(col, "size", "1.00", 0.1)
	_piece_pickup_rows.append(_row_of(_piece_pickup_size_edit))
	_piece_pickup_group_edit = _labeled_field_row(col, "watches", "player", 0.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_group_edit))
	_piece_pickup_color_edit = _labeled_field_row(col, "color", "ffd94d", 0.0)
	_piece_pickup_rows.append(_row_of(_piece_pickup_color_edit))

	# camera controls: how the game sees the world. stand still, follow, orbit
	# or watch a target, and let any named signal cut the view to it.
	var camera_note := _note_label("camera: follow, orbit or watch, and cut to it")
	col.add_child(camera_note)
	_piece_camera_rows.append(camera_note)
	_piece_camera_mode_opt = _make_option(KitCamera.MODE_NAMES)
	var camera_mode_row := _labeled_row("mode", _piece_camera_mode_opt)
	col.add_child(camera_mode_row)
	_piece_camera_rows.append(camera_mode_row)
	_piece_camera_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_camera_rows.append(_row_of(_piece_camera_target_edit))
	_piece_camera_distance_edit = _labeled_field_row(col, "dist", "6.00", 0.5)
	_piece_camera_rows.append(_row_of(_piece_camera_distance_edit))
	_piece_camera_height_edit = _labeled_field_row(col, "height", "3.00", 0.5)
	_piece_camera_rows.append(_row_of(_piece_camera_height_edit))
	_piece_camera_smooth_edit = _labeled_field_row(col, "smooth", "8.00", 0.5)
	_piece_camera_rows.append(_row_of(_piece_camera_smooth_edit))
	_piece_camera_radius_edit = _labeled_field_row(col, "radius", "8.00", 0.5)
	_piece_camera_rows.append(_row_of(_piece_camera_radius_edit))
	_piece_camera_orbit_height_edit = _labeled_field_row(col, "orb h", "4.00", 0.5)
	_piece_camera_rows.append(_row_of(_piece_camera_orbit_height_edit))
	_piece_camera_speed_edit = _labeled_field_row(col, "orb spd", "20.00", 1.0)
	_piece_camera_rows.append(_row_of(_piece_camera_speed_edit))
	_piece_camera_fov_edit = _labeled_field_row(col, "fov", "75", 1.0)
	_piece_camera_rows.append(_row_of(_piece_camera_fov_edit))
	_piece_camera_cut_edit = _labeled_field_row(col, "cut sig", "", 0.0)
	_piece_camera_rows.append(_row_of(_piece_camera_cut_edit))
	_piece_camera_start_btn = _labeled_toggle_row(col, "on start")
	_piece_camera_rows.append(_row_of(_piece_camera_start_btn))

	# flow controls: the director that keeps the game's phases straight. write
	# your own signal-to-phase mapping and the phases land in the shared state.
	var flow_note := _note_label("flow: menu, playing, won, lost — your phases")
	col.add_child(flow_note)
	_piece_flow_rows.append(flow_note)
	_piece_flow_start_edit = _labeled_field_row(col, "start", "menu", 0.0)
	_piece_flow_rows.append(_row_of(_piece_flow_start_edit))
	_piece_flow_transitions = TextEdit.new()
	_piece_flow_transitions.custom_minimum_size = Vector2(0.0, 70.0)
	_piece_flow_transitions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piece_flow_transitions.add_theme_font_size_override("font_size", 7)
	_piece_flow_transitions.tooltip_text = "one mapping per line: start_game=playing / win=won / lose=lost / restart=menu"
	col.add_child(_piece_flow_transitions)
	_piece_flow_rows.append(_piece_flow_transitions)
	_piece_flow_auto_btn = _labeled_toggle_row(col, "auto start")
	_piece_flow_rows.append(_row_of(_piece_flow_auto_btn))

	# projectile controls: a shot that flies and hurts. set its speed, direction
	# and punch; it can fall, expire, pierce, and make a sound on impact.
	var projectile_note := _note_label("projectile: a shot that flies and hurts")
	col.add_child(projectile_note)
	_piece_projectile_rows.append(projectile_note)
	_piece_projectile_speed_edit = _labeled_field_row(col, "speed", "20.00", 1.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_speed_edit))
	var projectile_dir_row := _labeled_row("direction",
		_make_triple(_piece_projectile_dir_edits, "projdir", 0.0, FIELD_STEP))
	col.add_child(projectile_dir_row)
	_piece_projectile_rows.append(projectile_dir_row)
	_piece_projectile_gravity_edit = _labeled_field_row(col, "gravity", "0.00", 0.1)
	_piece_projectile_rows.append(_row_of(_piece_projectile_gravity_edit))
	_piece_projectile_lifetime_edit = _labeled_field_row(col, "life", "5.00", 0.5)
	_piece_projectile_rows.append(_row_of(_piece_projectile_lifetime_edit))
	_piece_projectile_damage_edit = _labeled_field_row(col, "damage", "10.00", 1.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_damage_edit))
	_piece_projectile_group_edit = _labeled_field_row(col, "hit group", "", 0.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_group_edit))
	_piece_projectile_pierce_btn = _labeled_toggle_row(col, "pierce")
	_piece_projectile_rows.append(_row_of(_piece_projectile_pierce_btn))
	_piece_projectile_impact_signal_edit = _labeled_field_row(col, "impact sig", "", 0.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_impact_signal_edit))
	_piece_projectile_impact_sound_edit = _labeled_field_row(col, "impact snd", "", 0.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_impact_sound_edit))
	_piece_projectile_rows.append(_button_pair(col, "sound file...",
		_open_projectile_sound_dialog, "clear sound", _clear_projectile_sound))
	_piece_projectile_launch_edit = _labeled_field_row(col, "launch sig", "", 0.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_launch_edit))
	_piece_projectile_auto_btn = _labeled_toggle_row(col, "auto launch")
	_piece_projectile_rows.append(_row_of(_piece_projectile_auto_btn))
	_piece_projectile_arm_edit = _labeled_field_row(col, "arm delay", "0.05", 0.01)
	_piece_projectile_rows.append(_row_of(_piece_projectile_arm_edit))
	_piece_projectile_size_edit = _labeled_field_row(col, "size", "0.25", 0.05)
	_piece_projectile_rows.append(_row_of(_piece_projectile_size_edit))
	_piece_projectile_color_edit = _labeled_field_row(col, "color", "ffcc4d", 0.0)
	_piece_projectile_rows.append(_row_of(_piece_projectile_color_edit))

	# shooter controls: a gun or turret that launches projectile prefabs, aiming
	# at a target or straight ahead, on its own, on a signal, or on a rhythm.
	var shooter_note := _note_label("shooter: a gun or turret that launches shots")
	col.add_child(shooter_note)
	_piece_shooter_rows.append(shooter_note)
	_piece_shooter_prefab_edit = _labeled_field_row(col, "prefab", "", 0.0)
	_piece_shooter_rows.append(_row_of(_piece_shooter_prefab_edit))
	_piece_shooter_rows.append(_button_pair(col, "prefab file...",
		_open_shooter_prefab_dialog, "clear prefab", _clear_shooter_prefab))
	_piece_shooter_trigger_opt = _make_option(KitShooter.TRIGGER_NAMES)
	var shooter_trigger_row := _labeled_row("start on", _piece_shooter_trigger_opt)
	col.add_child(shooter_trigger_row)
	_piece_shooter_rows.append(shooter_trigger_row)
	_piece_shooter_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_shooter_rows.append(_row_of(_piece_shooter_signal_edit))
	_piece_shooter_count_edit = _labeled_field_row(col, "count", "1", 1.0)
	_piece_shooter_rows.append(_row_of(_piece_shooter_count_edit))
	_piece_shooter_interval_edit = _labeled_field_row(col, "interval", "0.00", 0.1)
	_piece_shooter_rows.append(_row_of(_piece_shooter_interval_edit))
	_piece_shooter_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_shooter_rows.append(_row_of(_piece_shooter_target_edit))
	var shooter_muzzle_row := _labeled_row("muzzle",
		_make_triple(_piece_shooter_muzzle_edits, "muzzle", 0.0, FIELD_STEP))
	col.add_child(shooter_muzzle_row)
	_piece_shooter_rows.append(shooter_muzzle_row)

	# hazard controls: a zone that keeps hurting whatever stands in it. set the
	# burn, the rhythm and who it hurts; lava, poison and grinders are all this.
	var hazard_note := _note_label("hazard: a zone that keeps hurting")
	col.add_child(hazard_note)
	_piece_hazard_rows.append(hazard_note)
	_piece_hazard_damage_edit = _labeled_field_row(col, "damage", "10.00", 1.0)
	_piece_hazard_rows.append(_row_of(_piece_hazard_damage_edit))
	_piece_hazard_interval_edit = _labeled_field_row(col, "every", "0.50", 0.1)
	_piece_hazard_interval_edit.tooltip_text = "seconds between hurts; zero hurts only on entry"
	_piece_hazard_rows.append(_row_of(_piece_hazard_interval_edit))
	_piece_hazard_group_edit = _labeled_field_row(col, "hurts", "", 0.0)
	_piece_hazard_rows.append(_row_of(_piece_hazard_group_edit))
	_piece_hazard_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_hazard_rows.append(_row_of(_piece_hazard_signal_edit))
	_piece_hazard_size_edit = _labeled_field_row(col, "size", "2.00", 0.1)
	_piece_hazard_rows.append(_row_of(_piece_hazard_size_edit))
	_piece_hazard_color_edit = _labeled_field_row(col, "color", "ff7319", 0.0)
	_piece_hazard_rows.append(_row_of(_piece_hazard_color_edit))

	# teleport controls: a doorway that moves whatever walks through it to a
	# destination you name, plus an offset; warp pads, doors and respawns.
	var teleport_note := _note_label("teleport: a doorway that moves what enters")
	col.add_child(teleport_note)
	_piece_teleport_rows.append(teleport_note)
	_piece_teleport_dest_edit = _labeled_field_row(col, "to node", "", 0.0)
	_piece_teleport_rows.append(_row_of(_piece_teleport_dest_edit))
	var teleport_offset_row := _labeled_row("offset",
		_make_triple(_piece_teleport_offset_edits, "tpoffset", 0.0, FIELD_STEP))
	col.add_child(teleport_offset_row)
	_piece_teleport_rows.append(teleport_offset_row)
	_piece_teleport_group_edit = _labeled_field_row(col, "moves", "player", 0.0)
	_piece_teleport_rows.append(_row_of(_piece_teleport_group_edit))
	_piece_teleport_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_teleport_rows.append(_row_of(_piece_teleport_signal_edit))
	_piece_teleport_cooldown_edit = _labeled_field_row(col, "cooldown", "0.50", 0.1)
	_piece_teleport_rows.append(_row_of(_piece_teleport_cooldown_edit))
	_piece_teleport_size_edit = _labeled_field_row(col, "size", "1.50", 0.1)
	_piece_teleport_rows.append(_row_of(_piece_teleport_size_edit))
	_piece_teleport_color_edit = _labeled_field_row(col, "color", "66b2ff", 0.0)
	_piece_teleport_rows.append(_row_of(_piece_teleport_color_edit))

	# platform controls: a floor that travels between two points and carries
	# whatever rides it; elevators, drawbridges and floating islands.
	var platform_note := _note_label("platform: a floor that travels and carries")
	col.add_child(platform_note)
	_piece_platform_rows.append(platform_note)
	var platform_a_row := _labeled_row("end A",
		_make_triple(_piece_platform_a_edits, "platfa", 0.0, FIELD_STEP))
	col.add_child(platform_a_row)
	_piece_platform_rows.append(platform_a_row)
	var platform_b_row := _labeled_row("end B",
		_make_triple(_piece_platform_b_edits, "platfb", 10.0, FIELD_STEP))
	col.add_child(platform_b_row)
	_piece_platform_rows.append(platform_b_row)
	_piece_platform_speed_edit = _labeled_field_row(col, "speed", "4.00", 0.5)
	_piece_platform_rows.append(_row_of(_piece_platform_speed_edit))
	_piece_platform_pause_edit = _labeled_field_row(col, "pause", "1.00", 0.1)
	_piece_platform_rows.append(_row_of(_piece_platform_pause_edit))
	var platform_size_row := _labeled_row("size",
		_make_triple(_piece_platform_size_edits, "plats", 4.0, FIELD_STEP))
	col.add_child(platform_size_row)
	_piece_platform_rows.append(platform_size_row)
	_piece_platform_color_edit = _labeled_field_row(col, "color", "808c99", 0.0)
	_piece_platform_rows.append(_row_of(_piece_platform_color_edit))

	# door controls: a barrier that slides open and shut. set where it slides,
	# how fast, and the signals that open, close and announce it.
	var door_note := _note_label("door: a barrier that slides open and shut")
	col.add_child(door_note)
	_piece_door_rows.append(door_note)
	var door_offset_row := _labeled_row("slide to",
		_make_triple(_piece_door_offset_edits, "dooroff", 0.0, FIELD_STEP))
	col.add_child(door_offset_row)
	_piece_door_rows.append(door_offset_row)
	_piece_door_speed_edit = _labeled_field_row(col, "speed", "3.00", 0.5)
	_piece_door_rows.append(_row_of(_piece_door_speed_edit))
	_piece_door_autoclose_edit = _labeled_field_row(col, "autoclose", "0.00", 0.5)
	_piece_door_autoclose_edit.tooltip_text = "seconds open before it shuts; zero stays open"
	_piece_door_rows.append(_row_of(_piece_door_autoclose_edit))
	_piece_door_startopen_btn = _labeled_toggle_row(col, "starts open")
	_piece_door_rows.append(_row_of(_piece_door_startopen_btn))
	_piece_door_open_signal_edit = _labeled_field_row(col, "open on", "", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_open_signal_edit))
	_piece_door_close_signal_edit = _labeled_field_row(col, "close on", "", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_close_signal_edit))
	_piece_door_toggle_signal_edit = _labeled_field_row(col, "toggle on", "", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_toggle_signal_edit))
	_piece_door_opened_signal_edit = _labeled_field_row(col, "announces open", "", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_opened_signal_edit))
	_piece_door_closed_signal_edit = _labeled_field_row(col, "announces shut", "", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_closed_signal_edit))
	var door_size_row := _labeled_row("size",
		_make_triple(_piece_door_size_edits, "doors", 2.0, FIELD_STEP))
	col.add_child(door_size_row)
	_piece_door_rows.append(door_size_row)
	_piece_door_color_edit = _labeled_field_row(col, "color", "736659", 0.0)
	_piece_door_rows.append(_row_of(_piece_door_color_edit))

	# dialog controls: a conversation shown one line at a time. write the lines,
	# pick how it opens and moves on, and the signals it speaks.
	var dialog_note := _note_label("dialog: a conversation, one line at a time")
	col.add_child(dialog_note)
	_piece_dialog_rows.append(dialog_note)
	_piece_dialog_lines = TextEdit.new()
	_piece_dialog_lines.custom_minimum_size = Vector2(0.0, 90.0)
	_piece_dialog_lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piece_dialog_lines.add_theme_font_size_override("font_size", 7)
	_piece_dialog_lines.tooltip_text = "one line each; put a name and a colon in front for a speaker, like: Elder: The tower is sealed."
	col.add_child(_piece_dialog_lines)
	_piece_dialog_rows.append(_piece_dialog_lines)
	_piece_dialog_start_edit = _labeled_field_row(col, "open on", "", 0.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_start_edit))
	_piece_dialog_advance_edit = _labeled_field_row(col, "advance on", "", 0.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_advance_edit))
	_piece_dialog_end_edit = _labeled_field_row(col, "ends with", "", 0.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_end_edit))
	_piece_dialog_auto_edit = _labeled_field_row(col, "auto secs", "0.00", 0.5)
	_piece_dialog_auto_edit.tooltip_text = "seconds each line waits; zero waits for the advance signal"
	_piece_dialog_rows.append(_row_of(_piece_dialog_auto_edit))
	_piece_dialog_font_edit = _labeled_field_row(col, "font", "20", 1.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_font_edit))
	_piece_dialog_text_color_edit = _labeled_field_row(col, "text col", "f2f2f2", 0.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_text_color_edit))
	_piece_dialog_speaker_color_edit = _labeled_field_row(col, "speaker col", "ffd966", 0.0)
	_piece_dialog_rows.append(_row_of(_piece_dialog_speaker_color_edit))

	# weapon controls: the gun the player fires. point it at a projectile prefab
	# and a rate; it launches shots from the player's eye down their sight.
	var weapon_note := _note_label("weapon: the gun the player fires")
	col.add_child(weapon_note)
	_piece_weapon_rows.append(weapon_note)
	_piece_weapon_prefab_edit = _labeled_field_row(col, "prefab", "", 0.0)
	_piece_weapon_rows.append(_row_of(_piece_weapon_prefab_edit))
	_piece_weapon_rows.append(_button_pair(col, "prefab file...",
		_open_weapon_prefab_dialog, "clear prefab", _clear_weapon_prefab))
	_piece_weapon_rate_edit = _labeled_field_row(col, "shots/sec", "3.00", 0.5)
	_piece_weapon_rows.append(_row_of(_piece_weapon_rate_edit))
	_piece_weapon_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_weapon_rows.append(_row_of(_piece_weapon_target_edit))
	var weapon_muzzle_row := _labeled_row("muzzle",
		_make_triple(_piece_weapon_muzzle_edits, "muzzle", 0.0, FIELD_STEP))
	col.add_child(weapon_muzzle_row)
	_piece_weapon_rows.append(weapon_muzzle_row)
	_piece_weapon_signal_edit = _labeled_field_row(col, "fire on", "", 0.0)
	_piece_weapon_rows.append(_row_of(_piece_weapon_signal_edit))
	_piece_weapon_sound_edit = _labeled_field_row(col, "fire snd", "", 0.0)
	_piece_weapon_rows.append(_row_of(_piece_weapon_sound_edit))
	_piece_weapon_rows.append(_button_pair(col, "sound file...",
		_open_weapon_sound_dialog, "clear sound", _clear_weapon_sound))

	# heal controls: a zone that mends whatever stands in it. set the mend, the
	# rhythm and who it mends; health fountains, respawn rooms and regen auras.
	var heal_note := _note_label("heal: a zone that mends what stands in it")
	col.add_child(heal_note)
	_piece_heal_rows.append(heal_note)
	_piece_heal_amount_edit = _labeled_field_row(col, "heal", "10.00", 1.0)
	_piece_heal_rows.append(_row_of(_piece_heal_amount_edit))
	_piece_heal_interval_edit = _labeled_field_row(col, "every", "1.00", 0.1)
	_piece_heal_interval_edit.tooltip_text = "seconds between mends; zero mends only on entry"
	_piece_heal_rows.append(_row_of(_piece_heal_interval_edit))
	_piece_heal_group_edit = _labeled_field_row(col, "mends", "player", 0.0)
	_piece_heal_rows.append(_row_of(_piece_heal_group_edit))
	_piece_heal_signal_edit = _labeled_field_row(col, "signal", "", 0.0)
	_piece_heal_rows.append(_row_of(_piece_heal_signal_edit))
	_piece_heal_size_edit = _labeled_field_row(col, "size", "2.00", 0.1)
	_piece_heal_rows.append(_row_of(_piece_heal_size_edit))
	_piece_heal_color_edit = _labeled_field_row(col, "color", "4dff80", 0.0)
	_piece_heal_rows.append(_row_of(_piece_heal_color_edit))

	# checkpoint controls: a place the player can begin again. it remembers the
	# spot when touched and puts the player back there when they die.
	var checkpoint_note := _note_label("checkpoint: a place the player can begin again")
	col.add_child(checkpoint_note)
	_piece_checkpoint_rows.append(checkpoint_note)
	_piece_checkpoint_size_edit = _labeled_field_row(col, "size", "2.00", 0.1)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_size_edit))
	_piece_checkpoint_group_edit = _labeled_field_row(col, "carries", "player", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_group_edit))
	var checkpoint_offset_row := _labeled_row("offset",
		_make_triple(_piece_checkpoint_offset_edits, "cpoffset", 0.0, FIELD_STEP))
	col.add_child(checkpoint_offset_row)
	_piece_checkpoint_rows.append(checkpoint_offset_row)
	_piece_checkpoint_death_edit = _labeled_field_row(col, "on death", "player_died", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_death_edit))
	_piece_checkpoint_respawn_edit = _labeled_field_row(col, "respawn sig", "respawn", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_respawn_edit))
	_piece_checkpoint_signal_edit = _labeled_field_row(col, "touched sig", "checkpoint", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_signal_edit))
	_piece_checkpoint_color_edit = _labeled_field_row(col, "color", "808ca6", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_color_edit))
	_piece_checkpoint_active_color_edit = _labeled_field_row(col, "lit col", "4dff8c", 0.0)
	_piece_checkpoint_rows.append(_row_of(_piece_checkpoint_active_color_edit))

	# breakable controls: an object that takes damage and comes apart. it is a
	# solid body with health, so shots and hazards can destroy it for real.
	var breakable_note := _note_label("breakable: an object shots can destroy")
	col.add_child(breakable_note)
	_piece_breakable_rows.append(breakable_note)
	_piece_breakable_health_edit = _labeled_field_row(col, "health", "30", 1.0)
	_piece_breakable_rows.append(_row_of(_piece_breakable_health_edit))
	var breakable_size_row := _labeled_row("size",
		_make_triple(_piece_breakable_size_edits, "brksize", 1.0, FIELD_STEP))
	col.add_child(breakable_size_row)
	_piece_breakable_rows.append(breakable_size_row)
	_piece_breakable_color_edit = _labeled_field_row(col, "color", "9e784d", 0.0)
	_piece_breakable_rows.append(_row_of(_piece_breakable_color_edit))
	_piece_breakable_signal_edit = _labeled_field_row(col, "breaks with", "broke", 0.0)
	_piece_breakable_rows.append(_row_of(_piece_breakable_signal_edit))
	_piece_breakable_drop_edit = _labeled_field_row(col, "drops", "", 0.0)
	_piece_breakable_rows.append(_row_of(_piece_breakable_drop_edit))
	_piece_breakable_rows.append(_button_pair(col, "drop file...",
		_open_breakable_drop_dialog, "clear drop", _clear_breakable_drop))

	# player health controls: the pool the player carries, so hazards, shots and
	# anything else that deals damage can hurt them too. every blow and the last
	# one are announced with a signal, and a signal can put them back up.
	var player_health_note := _note_label(
		"player health: the pool the player carries, so they can be hurt")
	col.add_child(player_health_note)
	_piece_player_health_rows.append(player_health_note)
	_piece_player_health_max_edit = _labeled_field_row(col, "max hp", "100", 1.0)
	_piece_player_health_rows.append(_row_of(_piece_player_health_max_edit))
	_piece_player_health_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_player_health_rows.append(_row_of(_piece_player_health_target_edit))
	_piece_player_health_hurt_edit = _labeled_field_row(col, "on hurt",
		"player_hurt", 0.0)
	_piece_player_health_rows.append(_row_of(_piece_player_health_hurt_edit))
	_piece_player_health_death_edit = _labeled_field_row(col, "on death",
		"player_died", 0.0)
	_piece_player_health_rows.append(_row_of(_piece_player_health_death_edit))
	_piece_player_health_respawn_edit = _labeled_field_row(col, "respawn on",
		"", 0.0)
	_piece_player_health_rows.append(_row_of(_piece_player_health_respawn_edit))

	_piece_trigger_target_edit = _labeled_field_row(col, "target", "", 0.0)
	_piece_trigger_rows.append(_row_of(_piece_trigger_target_edit))
	_piece_trigger_action_opt = _make_option(TRIGGER_ACTIONS)
	var trigger_action_row := _labeled_row("action", _piece_trigger_action_opt)
	col.add_child(trigger_action_row)
	_piece_trigger_rows.append(trigger_action_row)
	_piece_trigger_value_edit = _labeled_field_row(col, "value", "", 0.0)
	_piece_trigger_rows.append(_row_of(_piece_trigger_value_edit))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	col.add_child(buttons)
	var apply_button := _button("apply")
	apply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_button.pressed.connect(_apply_transform)
	buttons.add_child(apply_button)
	var duplicate_button := _button("copy")
	duplicate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duplicate_button.tooltip_text = "duplicate the selected piece (Ctrl+D)"
	duplicate_button.pressed.connect(_duplicate_selected)
	buttons.add_child(duplicate_button)
	var delete_button := _button("delete")
	delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete_button.pressed.connect(_delete_selected)
	buttons.add_child(delete_button)
	col.add_child(_note_label(
		"arrows nudge, F focus, Home frame all, Ctrl+Z undo, Ctrl+Y redo, "
		+ "Del remove, Ctrl+D copy, Ctrl+G group, Ctrl+A select all, Ctrl+S save"))


## the block tab: pick a shape and drop a new box in the room.
func _build_block_group(col: VBoxContainer) -> void:
	_block_shape_opt = _make_option(BLOCK_SHAPES)
	_block_shape_opt.selected = 2
	col.add_child(_labeled_row("shape", _block_shape_opt))
	_block_palette_opt = _make_option(BLOCK_PALETTES)
	col.add_child(_labeled_row("palette", _block_palette_opt))
	_block_solid_btn = _labeled_toggle_row(col, "solid")
	_block_solid_btn.button_pressed = true
	_block_solid_btn.text = "on"
	col.add_child(_labeled_row("size",
		_make_list_triple(_block_size_edits, [4.0, 0.5, 4.0], FIELD_STEP)))
	col.add_child(_labeled_row("pos",
		_make_list_triple(_block_pos_edits, [0.0, 2.0, 0.0], FIELD_STEP)))
	col.add_child(_button("add block", _add_block))
	col.add_child(_note_label("stretch in place: opposite face stays fixed"))
	var stretch_row := HBoxContainer.new()
	stretch_row.add_theme_constant_override("separation", 2)
	col.add_child(stretch_row)
	for axis in range(3):
		var minus := _button("-%s" % ["X", "Y", "Z"][axis])
		minus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		minus.pressed.connect(_stretch_selected_block.bind(axis, -1.0))
		stretch_row.add_child(minus)
		var plus := _button("+%s" % ["X", "Y", "Z"][axis])
		plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plus.pressed.connect(_stretch_selected_block.bind(axis, 1.0))
		stretch_row.add_child(plus)
	col.add_child(_button("copy material", _copy_material_from_selection))
	col.add_child(_button("paste material", _paste_material_to_selection))
	col.add_child(_note_label("CSG: select two or more blocks"))
	var csg_row := HBoxContainer.new()
	csg_row.add_theme_constant_override("separation", 2)
	col.add_child(csg_row)
	for op in [["union", 0], ["subtract", 1], ["intersect", 2]]:
		var csg_button := _button(str(op[0]))
		csg_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		csg_button.pressed.connect(_csg_selected_blocks.bind(int(op[1])))
		csg_row.add_child(csg_button)


## the model tab: import a model, override a texture or clear it.
func _build_model_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("glb, gltf or obj; their textures come along"))
	col.add_child(_button("import model...", _open_import_dialog))
	col.add_child(_button("import physics prop...", _open_physics_model_dialog))
	col.add_child(_note_label(
		"physics props are solid and loose; tune their mass in the piece tab"))
	col.add_child(_note_label("put a new texture on the selected block or model"))
	col.add_child(_button("set texture...", _open_texture_dialog))
	col.add_child(_button("clear texture", _clear_texture))


## the parts tab: ladders and rideable vehicles.
func _build_parts_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("ladders: walk into one and hold forward to climb"))
	col.add_child(_labeled_row("size",
		_make_list_triple(_ladder_size_edits, [1.2, 4.0, 0.3], FIELD_STEP)))
	_ladder_speed_edit = _labeled_field_row(col, "climb", "4.00", FIELD_STEP)
	col.add_child(_button("add ladder", _add_ladder))
	col.add_child(_button("ladder model...", _open_ladder_model_dialog))
	col.add_child(_note_label("vehicles: solid boxes that drive back and forth"))
	col.add_child(_labeled_row("size",
		_make_list_triple(_vehicle_size_edits, [2.0, 1.0, 4.0], FIELD_STEP)))
	_vehicle_speed_edit = _labeled_field_row(col, "speed", "4.00", FIELD_STEP)
	_vehicle_travel_edit = _labeled_field_row(col, "travel", "6.00", FIELD_STEP)
	col.add_child(_button("add vehicle", _add_vehicle))
	col.add_child(_button("vehicle model...", _open_vehicle_model_dialog))


## the fx tab: drop a particle effect in the room.
func _build_fx_group(col: VBoxContainer) -> void:
	_fx_effect_opt = _make_option(FX_EFFECTS)
	col.add_child(_labeled_row("effect", _fx_effect_opt))
	col.add_child(_button("add particles", _add_particles))
	col.add_child(_button("particle texture...", _open_particle_texture_dialog))
	col.add_child(_note_label(
		"drops at the last picked spot; select it to tune density, speed, reach, length and its particle texture"))
	col.add_child(_note_label(
		"dust, sparks, wind, smoke, fire, artillery, tracers and rain are built in"))


## the decal tab: drop a flat picture on a surface.
func _build_decal_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("a flat picture for signs, stains and particle sprites"))
	col.add_child(_labeled_row("size",
		_make_list_triple(_decal_size_edits, [2.0, 2.0, 0.0], FIELD_STEP)))
	_decal_resolution_edit = _labeled_field_row(col, "res", "0", 16.0)
	_decal_tiling_edit = _labeled_field_row(col, "tile", "1.00", FIELD_STEP)
	_decal_opacity_edit = _labeled_field_row(col, "opacity", "1.00", 0.05)
	col.add_child(_button("add decal", _add_decal))
	col.add_child(_button("decal texture...", _open_decal_texture_dialog))
	col.add_child(_note_label("select a decal to change its resolution, texture and tint"))


## the sky tab: import a sky image or pick a saved skybox.
func _build_sky_group(col: VBoxContainer) -> void:
	col.add_child(_note_label(
		"import a sky image to make and save a skybox, then apply a saved one"))
	_skybox_kind_opt = _make_option(["panorama", "cubic 4x3"])
	col.add_child(_labeled_row("kind", _skybox_kind_opt))
	col.add_child(_button("skybox from image...", _open_sky_image_dialog))
	col.add_child(_note_label(
		"cubic template: assets/textures/skyboxes/cubic_sky_template.svg"))
	_skybox_opt = _make_option(["none"])
	col.add_child(_labeled_row("skybox", _skybox_opt))
	col.add_child(_button("apply skybox", _apply_skybox_choice))
	col.add_child(_button("clear saved skybox", _clear_skybox_source))
	col.add_child(_button("refresh library", _refresh_skybox_list))
	col.add_child(_button("add blank sky", _add_sky))
	col.add_child(_button("sky panorama...", _open_sky_texture_dialog))
	col.add_child(_note_label(
		"imported skyboxes are saved under data/skyboxes"))
	col.add_child(_note_label(
		"sky actors start blank: add one, then choose its model, sound and afterburner files and tune its flight on the piece tab"))
	col.add_child(_button("add blank sky actor", _add_sky_actor))


## the terrain tab: drop a sculptable height field and shape it with a brush.
func _build_terrain_group(col: VBoxContainer) -> void:
	col.add_child(_labeled_row("size",
		_make_list_triple(_terrain_size_edits, [16.0, 4.0, 16.0], FIELD_STEP)))
	_terrain_cells_edit = _labeled_field_row(col, "cells", "16", 1.0)
	col.add_child(_button("add terrain", _add_terrain))
	_brush_radius_edit = _labeled_field_row(col, "radius", "2.00", FIELD_STEP)
	_brush_strength_edit = _labeled_field_row(col, "strength", "0.08", 0.01)
	_brush_mode_opt = _make_option(BRUSH_MODES)
	col.add_child(_labeled_row("brush", _brush_mode_opt))
	_sculpt_btn = _button("sculpt off")
	_sculpt_btn.toggle_mode = true
	_sculpt_btn.pressed.connect(_on_sculpt_toggled)
	col.add_child(_sculpt_btn)
	col.add_child(_note_label(
		"select a terrain, turn sculpt on and drag on it with the left mouse"))


## the point tab: add a trigger or any other section point.
func _build_point_group(col: VBoxContainer) -> void:
	_kind_opt = _make_option(POINT_KINDS)
	_kind_opt.selected = 2  # checkpoint: safe to add more than once
	col.add_child(_labeled_row("kind", _kind_opt))
	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 2)
	id_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	col.add_child(id_row)
	id_row.add_child(_row_label("id"))
	_id_edit = _add_field(id_row, "", 0.0)
	col.add_child(_button("add point", _add_point))
	col.add_child(_note_label("drops at the last picked spot"))
	col.add_child(_note_label(
		"select a point to edit its id and its own fields in the piece tab"))
	col.add_child(_note_label(
		"behaviors make the map react: add one, then pick its event, action and signal names on the piece tab"))
	col.add_child(_button("add behavior", _add_behavior))
	col.add_child(_note_label(
		"effects dress any object: add one, give it a shape or point it at a node, then tune its glow, tint, fade, bob, spin and scale modules"))
	col.add_child(_button("add effect", _add_fx))
	col.add_child(_note_label(
		"UI elements are the interface: add labels, buttons, panels and images, place them in screen space, and fire signals from buttons"))
	col.add_child(_button("add UI element", _add_ui_element))
	col.add_child(_note_label(
		"sequences play cutscenes and events: write a timeline of steps, and start it on its own, on a signal, or on touch"))
	col.add_child(_button("add sequence", _add_sequence))
	col.add_child(_note_label(
		"NPCs are characters that move on their own: pick idle, patrol, chase or flee, and give them a model or a body"))
	col.add_child(_button("add NPC", _add_npc))
	col.add_child(_note_label(
		"audio adds a sound or a music track: pick the file, and play it on its own, on a signal, or both"))
	col.add_child(_button("add audio", _add_audio))
	col.add_child(_note_label(
		"spawners make copies of a prefab: an enemy wave, a rain of pickups, or a repeating hazard, started on its own, on a signal, or on touch"))
	col.add_child(_button("add spawner", _add_spawner))
	col.add_child(_note_label(
		"health gives anything that can be hurt hit points, a way to be damaged, and a death that fires a signal and can drop something"))
	col.add_child(_button("add health", _add_health))
	col.add_child(_note_label(
		"sensors are zones that fire a signal when something enters and leaves: a pressure plate, a door trigger, a music zone"))
	col.add_child(_button("add sensor", _add_sensor))
	col.add_child(_note_label(
		"pickups are collectibles: they give a variable, fire a signal, play a sound and vanish, and can come back"))
	col.add_child(_button("add pickup", _add_pickup))
	col.add_child(_note_label(
		"cameras are how the game sees the world: follow, orbit or watch a target, and let any signal cut the view to one"))
	col.add_child(_button("add camera", _add_camera))
	col.add_child(_note_label(
		"flow is the director that keeps the game's phases straight: write your own signal-to-phase mapping for menu, playing, won and lost"))
	col.add_child(_button("add flow", _add_flow))
	col.add_child(_note_label(
		"projectiles are shots that fly and hurt: give one a speed, a direction and a punch, and it strikes whatever it hits"))
	col.add_child(_button("add projectile", _add_projectile))
	col.add_child(_note_label(
		"shooters are guns and turrets: point one at a projectile prefab and it fires on its own, on a signal, or on a rhythm"))
	col.add_child(_button("add shooter", _add_shooter))
	col.add_child(_note_label(
		"hazards are zones that keep hurting: lava, poison and grinders burn whatever stands in them on a rhythm"))
	col.add_child(_button("add hazard", _add_hazard))
	col.add_child(_note_label(
		"teleports are doorways: whatever walks in is moved to a node you name, for warp pads, doors and respawn points"))
	col.add_child(_button("add teleport", _add_teleport))
	col.add_child(_note_label(
		"platforms are floors that travel: they move between two points and carry whatever stands on them, for elevators and drawbridges"))
	col.add_child(_button("add platform", _add_platform))
	col.add_child(_note_label(
		"doors are barriers that slide open and shut: signal them from a plate, a switch or a sequence, for gates and secret passages"))
	col.add_child(_button("add door", _add_door))
	col.add_child(_note_label(
		"dialogs are conversations shown one line at a time: write the lines, open them on a signal, and let the reader advance or a timer carry on"))
	col.add_child(_button("add dialog", _add_dialog))
	col.add_child(_note_label(
		"weapons are how the player fights: point one at a projectile prefab and the fire button launches shots down the player's sight"))
	col.add_child(_button("add weapon", _add_weapon))
	col.add_child(_note_label(
		"heal zones are the opposite of hazards: they mend whatever stands inside, for health fountains, respawn rooms and regen auras"))
	col.add_child(_button("add heal", _add_heal))
	col.add_child(_note_label(
		"checkpoints remember where the player stood and put them back there when they die, for save rooms and respawn flags"))
	col.add_child(_button("add checkpoint", _add_checkpoint))
	col.add_child(_note_label(
		"breakables are solid objects with health that shots and hazards can destroy: crates, barrels, windows and ice"))
	col.add_child(_button("add breakable", _add_breakable))
	col.add_child(_note_label(
		"player health gives the player a pool so hazards, shots and anything else can hurt them, and announces every blow and the last"))
	col.add_child(_button("add player health", _add_player_health))


func _play_here() -> void:
	if _world == null:
		return
	if _autosave_cloud(true):
		Engine.set_meta("ws_play_map", _scene_path)
	Engine.set_meta("ws_play_here", _camera.global_transform if _camera != null
		else Transform3D.IDENTITY)
	StudioWidgets.skip_next_splash()
	get_tree().change_scene_to_file("res://studio/studio.tscn")


## the script tab: a tiny plain-English command list saved with the map.
func _build_script_group(col: VBoxContainer) -> void:
	col.add_child(_note_label(
		"simple commands, one per line:\nmove NAME x y z\nrotate NAME x y z\ncolor NAME #rrggbb\nshow NAME / hide NAME\nemit NAME on|off\nspeed NAME value\nprint hello"))
	_script_template_opt = _make_option(SCRIPT_TEMPLATES.keys())
	_script_template_opt.item_selected.connect(_on_script_template_selected)
	col.add_child(_labeled_row("templates", _script_template_opt))
	col.add_child(_note_label("visual script builder: pick an action, pick a target, type a value, press add step"))
	_script_verb_opt = _make_option(["hide", "show", "move", "rotate",
		"color", "emit", "speed", "print"])
	col.add_child(_labeled_row("do", _script_verb_opt))
	_script_target_opt = _make_option(["none"])
	col.add_child(_labeled_row("on", _script_target_opt))
	_script_value_edit = _labeled_field_row(col, "value", "", 0.0)
	col.add_child(_button("add step", _add_script_step))
	_script_edit = TextEdit.new()
	_script_edit.custom_minimum_size = Vector2(0.0, 110.0)
	_script_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_script_edit.add_theme_font_size_override("font_size", 7)
	col.add_child(_script_edit)
	_sync_script_editor()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	col.add_child(row)
	var apply_button := _button("save script")
	apply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_button.pressed.connect(_save_map_script)
	row.add_child(apply_button)
	var run_button := _button("run once")
	run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_button.pressed.connect(_run_map_script)
	row.add_child(run_button)
	_script_output = _note_label("script ready")
	col.add_child(_script_output)


func _on_script_template_selected(index: int) -> void:
	if _script_edit == null:
		return
	var keys := SCRIPT_TEMPLATES.keys()
	if index >= 0 and index < keys.size():
		_script_edit.text = str(SCRIPT_TEMPLATES[keys[index]])


func _refresh_script_targets() -> void:
	if _script_target_opt == null or _world == null:
		return
	var names: Array = ["none"]
	_collect_script_targets(_world, names)
	if names == _script_target_names:
		return
	var keep := ""
	if _script_target_opt.selected >= 0 \
			and _script_target_opt.selected < _script_target_names.size():
		keep = str(_script_target_names[_script_target_opt.selected])
	_script_target_names = names
	_script_target_opt.clear()
	for raw_name in names:
		_script_target_opt.add_item(str(raw_name))
	var index := names.find(keep)
	if index >= 0:
		_script_target_opt.select(index)


func _collect_script_targets(parent: Node, names: Array) -> void:
	for child in parent.get_children():
		if child is Node3D:
			names.append(str(child.name))
		_collect_script_targets(child, names)


## puts the current world's saved script into the script editor.
func _sync_script_editor() -> void:
	if _script_edit == null:
		return
	_script_edit.text = str(_world.get_meta("ws_script", "")) if _world != null else ""
	if _script_output != null:
		_script_output.text = "script ready"


func _add_script_step() -> void:
	if _script_edit == null or _script_verb_opt == null:
		return
	var verb := str(_script_verb_opt.get_item_text(_script_verb_opt.selected))
	var target := "none"
	if _script_target_opt != null and _script_target_opt.selected >= 0:
		target = _script_target_opt.get_item_text(_script_target_opt.selected)
	var value := _script_value_edit.text.strip_edges() if _script_value_edit != null else ""
	if verb != "print" and (target.is_empty() or target == "none"):
		if _script_output != null:
			_script_output.text = "pick a target first"
		return
	var line := ""
	match verb:
		"hide", "show":
			line = "%s %s" % [verb, target]
		"emit":
			line = "emit %s %s" % [target, "on" if value.to_lower() != "off" else "off"]
		"print":
			line = "print %s" % value
		_:
			if value.is_empty():
				if _script_output != null:
					_script_output.text = "type a value first"
				return
			line = "%s %s %s" % [verb, target, value]
	if not _script_edit.text.strip_edges().is_empty():
		_script_edit.text += "\n"
	_script_edit.text += line
	_save_map_script()
	if _script_output != null:
		_script_output.text = "added: " + line


func _save_map_script() -> void:
	if _world == null or _script_edit == null:
		return
	_world.set_meta("ws_script", _script_edit.text)
	_mark_dirty()
	if _script_output != null:
		_script_output.text = "script saved with the map"


func _run_map_script() -> void:
	if _world == null or _script_edit == null:
		return
	_push_undo()
	_world.set_meta("ws_script", _script_edit.text)
	var messages: Array = []
	for raw_line in _script_edit.text.split("\n"):
		var line := str(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		var command := str(parts[0]).to_lower()
		if command == "print":
			var spoken := " ".join(parts.slice(1))
			messages.append(spoken)
			continue
		if parts.size() < 2:
			messages.append("missing name")
			continue
		var node := _world.find_child(str(parts[1]), true, false) as Node3D
		if node == null:
			messages.append("not found: " + str(parts[1]))
			continue
		match command:
			"hide":
				node.visible = false
			"show":
				node.visible = true
			"emit":
				if parts.size() >= 3 and node is KitParticles:
					(node as KitParticles).emitting = str(parts[2]).to_lower() != "off"
			"move":
				if parts.size() >= 5:
					node.position = Vector3(float(parts[2]), float(parts[3]), float(parts[4]))
			"rotate":
				if parts.size() >= 5:
					node.rotation_degrees = Vector3(float(parts[2]), float(parts[3]), float(parts[4]))
			"color":
				if parts.size() >= 3:
					var picked := Color.from_string(str(parts[2]), Color.WHITE)
					_apply_color_to_node(node, picked)
			"speed":
				if parts.size() >= 3:
					var value := float(parts[2])
					if node is KitVehicle:
						(node as KitVehicle).drive_speed = value
					elif node is KitSkyActor:
						(node as KitSkyActor).speed = value
					elif node is KitParticles:
						(node as KitParticles).speed = value
			_:
				messages.append("unknown command: " + command)
	_mark_dirty()
	_update_selection_ui()
	_refresh_point_markers()
	_refresh_explorer()
	if _script_output != null:
		_script_output.text = "ran: " + (", ".join(messages) if not messages.is_empty() else "ok")


func _apply_color_to_node(node: Node3D, color: Color) -> void:
	if node is KitBlock:
		var block := node as KitBlock
		block.texture_tint = color
		if block.custom_material:
			block.material_color = color
	elif node is KitProp:
		(node as KitProp).texture_tint = color
	elif node is KitTerrain:
		(node as KitTerrain).texture_tint = color
	elif node is KitDecal:
		(node as KitDecal).texture_tint = color
	elif node is KitParticles:
		(node as KitParticles).color = color
	elif node is KitVehicle:
		(node as KitVehicle).color = color
	elif node is KitSkyActor:
		(node as KitSkyActor).color = color


## the explorer tab: every piece in the room, ready to click and select.
func _build_explorer_group(col: VBoxContainer) -> void:
	col.add_child(_note_label("every piece in the room"))
	_explorer_filter_edit = _labeled_field_row(col, "filter", "", 0.0)
	_explorer_filter_edit.text_changed.connect(func(_text: String) -> void:
		_refresh_explorer())
	_explorer_list = ItemList.new()
	_explorer_list.name = "ExplorerList"
	_explorer_list.custom_minimum_size = Vector2(0.0, 130.0)
	_explorer_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_explorer_list.add_theme_font_size_override("font_size", PANEL_FONT)
	_explorer_list.add_theme_color_override("font_color", Color.WHITE)
	_explorer_list.add_theme_color_override("font_selected_color", Color.WHITE)
	_explorer_list.add_theme_color_override("font_hovered_color", Color.WHITE)
	_explorer_list.item_selected.connect(_on_explorer_selected)
	_explorer_list.item_activated.connect(_on_explorer_selected)
	col.add_child(_explorer_list)
	var tree_row := HBoxContainer.new()
	tree_row.add_theme_constant_override("separation", 2)
	col.add_child(tree_row)
	var group_button := _button("group")
	group_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_button.pressed.connect(_group_selection)
	tree_row.add_child(group_button)
	var ungroup_button := _button("ungroup")
	ungroup_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ungroup_button.pressed.connect(_ungroup_selection)
	tree_row.add_child(ungroup_button)
	col.add_child(_button("refresh explorer", _refresh_explorer))
	var vis_row := HBoxContainer.new()
	vis_row.add_theme_constant_override("separation", 2)
	col.add_child(vis_row)
	var vis_button := _button("hide/show")
	vis_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vis_button.pressed.connect(_toggle_selected_visibility)
	vis_row.add_child(vis_button)
	var lock_button := _button("lock/unlock")
	lock_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lock_button.pressed.connect(_toggle_selected_lock)
	vis_row.add_child(lock_button)
	col.add_child(_note_label("reusable prefabs"))
	_prefab_name_edit = _labeled_field_row(col, "name", "prefab", 0.0)
	col.add_child(_button("save selection as prefab", _save_selection_prefab))
	_prefab_opt = _make_option(["none"])
	col.add_child(_labeled_row("prefab", _prefab_opt))
	col.add_child(_button("stamp prefab", _stamp_prefab))
	_refresh_prefab_list()


## rebuilds the explorer list from the room's pieces.
func _refresh_explorer() -> void:
	if _explorer_list == null:
		return
	_explorer_list.clear()
	_explorer_nodes.clear()
	if _world == null:
		return
	var needle := _explorer_filter_edit.text.strip_edges().to_lower() \
		if _explorer_filter_edit != null else ""
	var selected_index := _add_explorer_children(_world, 0, needle, -1)
	if selected_index >= 0:
		_explorer_list.select(selected_index)


func _add_explorer_children(parent: Node, depth: int, needle: String,
		selected_index: int) -> int:
	for child in parent.get_children():
		if not (child is Node3D):
			continue
		var piece := child as Node3D
		var name_text := str(piece.name)
		var matches := needle.is_empty() or name_text.to_lower().contains(needle)
		var has_visible_child := false
		for grand in piece.get_children():
			if grand is Node3D and (needle.is_empty() \
					or str(grand.name).to_lower().contains(needle)):
				has_visible_child = true
				break
		if matches or has_visible_child:
			var prefix := "  ".repeat(depth)
			var suffix := "  [hidden]" if not piece.visible else ""
			var index := _explorer_list.add_item(prefix + name_text + suffix)
			_explorer_nodes.append(piece)
			if piece == _selected:
				selected_index = index
		if piece.visible or not needle.is_empty():
			selected_index = _add_explorer_children(piece, depth + 1, needle,
				selected_index)
	return selected_index


## groups the current selection under a new assembly node.
func _group_selection() -> void:
	if _world == null or _selection.is_empty():
		_set_status("select pieces to group first")
		return
	var group := Node3D.new()
	group.name = _unique_name("Group")
	group.set_meta("ws_group", true)
	_push_undo()
	_world.add_child(group)
	group.owner = _world
	for raw in _selection.duplicate():
		var node := raw as Node3D
		if node != null and is_instance_valid(node) and node != group:
			node.owner = null
			node.reparent(group, true)
			node.owner = _world
	_select(group)
	_mark_dirty()
	_refresh_explorer()
	_set_status("grouped " + str(group.name))


## true when a node is one of the editable kit pieces.
func _is_kit_piece_node(node: Node) -> bool:
	return node is KitBlock or node is KitProp or node is KitTerrain \
		or node is KitPoint or node is KitParticles or node is KitDecal \
		or node is KitLadder or node is KitVehicle or node is KitSkyActor \
		or node is KitBehavior or node is KitFX or node is KitUIElement \
		or node is KitSequence or node is KitNPC or node is KitAudio \
		or node is KitSpawner or node is KitHealth or node is KitSensor \
		or node is KitPickup or node is KitCamera or node is KitFlow \
		or node is KitProjectile or node is KitShooter or node is KitHazard \
		or node is KitTeleport or node is KitPlatform or node is KitDoor \
		or node is KitDialog or node is KitWeapon or node is KitHeal \
		or node is KitCheckpoint or node is KitBreakable \
		or node is KitPlayerHealth or node is KitSky


## true when a node is a designer group rather than a kit piece with its own
## internal model children.
func _is_group_node(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_meta("ws_group"):
		return true
	return node.get_script() == null and str(node.name).begins_with("Group")


## dissolves the selected group back into the world.
func _ungroup_selection() -> void:
	if _selected == null or _world == null:
		return
	if not _is_group_node(_selected):
		_set_status("select a group to ungroup")
		return
	if _selected.get_child_count() == 0:
		_set_status("selected group is empty")
		return
	_push_undo()
	var group := _selected
	for child in group.get_children():
		if child is Node3D:
			(child as Node3D).owner = null
			(child as Node3D).reparent(_world, true)
			(child as Node3D).owner = _world
	group.queue_free()
	_selected = null
	_selection.clear()
	_adopt_editor_sky_environment()
	_update_selection_ui()
	_refresh_explorer()
	_mark_dirty()
	_set_status("ungrouped")


func _refresh_prefab_list() -> void:
	if _prefab_opt == null:
		return
	_prefab_opt.clear()
	_prefab_paths.clear()
	_prefab_opt.add_item("none")
	_prefab_paths.append("")
	var dir := DirAccess.open("res://data/prefabs")
	if dir == null:
		return
	for raw in dir.get_files():
		var file_name := str(raw)
		if file_name.ends_with(".tscn") or file_name.ends_with(".scn"):
			_prefab_paths.append("res://data/prefabs/" + file_name)
			_prefab_opt.add_item(file_name.get_basename())


func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for child in node.get_children():
		_set_owner_recursive(child, owner_node)


func _save_selection_prefab() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece to save as a prefab")
		return
	var dir_abs := ProjectSettings.globalize_path("res://data/prefabs")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var base := _prefab_name_edit.text.strip_edges().validate_filename() \
		if _prefab_name_edit != null else ""
	if base.is_empty():
		base = "prefab"
	var path := "res://data/prefabs/" + base + ".tscn"
	var copy: Node3D = null
	if _selection.size() > 1:
		copy = Node3D.new()
		copy.name = base
		for raw_node in _selection:
			var source := raw_node as Node3D
			if source == null or not is_instance_valid(source):
				continue
			var child := source.duplicate() as Node3D
			if child == null:
				continue
			child.name = str(source.name)
			child.transform = source.transform
			copy.add_child(child)
			_set_owner_recursive(child, copy)
		if copy.get_child_count() == 0:
			copy.free()
			_set_status("nothing to save as a prefab")
			return
	else:
		copy = _selected.duplicate() as Node3D
	if copy == null:
		_set_status("could not duplicate the selection")
		return
	if copy.get_parent() == null:
		for child in copy.get_children():
			_set_owner_recursive(child, copy)
	var packed := PackedScene.new()
	if packed.pack(copy) != OK:
		copy.free()
		_set_status("could not pack the prefab")
		return
	copy.free()
	if ResourceSaver.save(packed, path) != OK:
		_set_status("could not save the prefab")
		return
	_refresh_prefab_list()
	for i in _prefab_paths.size():
		if str(_prefab_paths[i]) == path:
			_prefab_opt.select(i)
	_set_status("saved prefab " + base)


func _stamp_prefab() -> void:
	if _world == null or _prefab_opt == null:
		return
	var index := _prefab_opt.selected
	if index <= 0 or index >= _prefab_paths.size():
		_set_status("pick a prefab first")
		return
	var packed := load(str(_prefab_paths[index])) as PackedScene
	if packed == null:
		_set_status("could not load that prefab")
		return
	var piece := packed.instantiate() as Node3D
	if piece == null:
		return
	_push_undo()
	_world.add_child(piece)
	_set_owner_recursive(piece, _world)
	piece.position = _last_pick
	_select(piece)
	_mark_dirty()
	_refresh_explorer()
	_set_status("stamped " + str(piece.name))


func _toggle_selected_visibility() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	var source: Array = _selection if not _selection.is_empty() else [_selected]
	var target := not _selected.visible
	_push_undo()
	var changed := 0
	for raw_node in source:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node):
			continue
		node.visible = target
		changed += 1
	_mark_dirty()
	_refresh_explorer()
	_set_status(("hid %d pieces" if not target else "showed %d pieces")
		% changed)


func _toggle_selected_lock() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	var source: Array = _selection if not _selection.is_empty() else [_selected]
	var locked := not bool(_selected.get_meta("ws_locked", false))
	_push_undo()
	var changed := 0
	for raw_node in source:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node):
			continue
		node.set_meta("ws_locked", locked)
		changed += 1
	_mark_dirty()
	_refresh_explorer()
	_update_selection_ui()
	if changed == 1:
		_set_status("locked" if locked else "unlocked")
	else:
		_set_status("%s %d pieces" % ["locked" if locked else "unlocked",
			changed])


func _on_explorer_selected(index: int) -> void:
	if index < 0 or index >= _explorer_nodes.size():
		return
	var piece := _explorer_nodes[index] as Node3D
	if piece != null and is_instance_valid(piece):
		_select(piece)


## the scene tab: open, create and save scenes, edit the section root, and
## choose the grid step used by the keyboard nudge.
func _build_scene_group(col: VBoxContainer) -> void:
	_cloud_name_edit = _labeled_field_row(col, "map name", _cloud_name, 0.0)
	_cloud_name_edit.text_changed.connect(_on_cloud_name_changed)
	col.add_child(_button("home", _go_home))
	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override("separation", 2)
	col.add_child(file_row)
	var open_button := _button("open...")
	open_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_button.pressed.connect(_open_scene_dialog)
	file_row.add_child(open_button)
	var new_button := _button("new")
	new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_button.pressed.connect(_new_scene)
	file_row.add_child(new_button)
	var save_as_button := _button("save as...")
	save_as_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_as_button.pressed.connect(_open_save_as_dialog)
	file_row.add_child(save_as_button)

	col.add_child(_button("reload from disk", _reload_scene))
	col.add_child(_button("refresh cache", _refresh_asset_cache))
	col.add_child(_button("play here", _play_here))
	_scene_id_edit = _labeled_field_row(col, "section", "", 0.0)
	_scene_name_edit = _labeled_field_row(col, "name", "", 0.0)
	_scene_objective_edit = _labeled_field_row(col, "objective", "", 0.0)
	col.add_child(_button("apply metadata", _apply_scene_meta))
	col.add_child(_note_label("metadata lives on the section root"))

	var snap_row := HBoxContainer.new()
	snap_row.add_theme_constant_override("separation", 2)
	snap_row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	col.add_child(snap_row)
	snap_row.add_child(_row_label("snap"))
	_snap_step_edit = _add_field(snap_row, "%.2f" % _snap_step, FIELD_STEP)
	_snap_step_edit.text_submitted.connect(_on_snap_step_submitted)
	_snap_step_edit.focus_exited.connect(_commit_snap_step)
	_snap_btn = _button("on")
	_snap_btn.toggle_mode = true
	_snap_btn.button_pressed = true
	_snap_btn.custom_minimum_size = Vector2(30.0, BUTTON_HEIGHT)
	_snap_btn.pressed.connect(_on_snap_toggled)
	snap_row.add_child(_snap_btn)
	col.add_child(_note_label("snap applies to nudges and arrow steps"))


## a row with a name and an editable value field; returns the text box.
func _labeled_field_row(col: VBoxContainer, label: String, text: String,
		step: float, commits: bool = true) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	var edit := _add_field(row, text, step)
	row.add_child(_row_label(label))
	row.move_child(row.get_child(row.get_child_count() - 1), 0)
	col.add_child(row)
	edit.set_meta("ws_row", row)
	# while the piece tab is being built, every field commits on Enter, exactly
	# like the position and rotation fields, so typing a value and pressing
	# Return applies it instead of leaving the designer hunting for the apply
	# button. tool fields built outside that window keep their own behaviour,
	# and a field with its own Enter handler (the piece name) opts out.
	if commits and _piece_fields_commit:
		edit.text_submitted.connect(func(_text: String) -> void:
			_apply_transform())
	return edit


## a row with a name and a small on/off toggle button; returns the button.


## returns the labelled row container for a field or toggle button.
func _row_of(control: Control) -> Control:
	if control != null and control.has_meta("ws_row"):
		return control.get_meta("ws_row") as Control
	if control == null:
		return null
	var parent := control.get_parent()
	return parent as Control

func _labeled_toggle_row(col: VBoxContainer, label: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(label))
	var button := _button("off")
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggled.connect(_on_toggle_text.bind(button))
	# a piece toggle applies the moment it is flipped, so the designer never has
	# to reach for the apply button; the fill code uses set_pressed_no_signal,
	# so filling the panel never trips this.
	if _piece_fields_commit:
		button.toggled.connect(func(_pressed: bool) -> void:
			_apply_transform())
	row.add_child(button)
	col.add_child(row)
	button.set_meta("ws_row", row)
	return button


## keeps a toggle button's caption in step with its state.
func _on_toggle_text(pressed: bool, button: Button) -> void:
	button.text = "on" if pressed else "off"


## adds a labelled point property field to the piece tab.
func _add_point_row(col: VBoxContainer, property_name: String, label: String,
		text: String, step: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	var edit := _add_field(row, text, step)
	row.add_child(_row_label(label))
	row.move_child(row.get_child(row.get_child_count() - 1), 0)
	row.visible = false
	col.add_child(row)
	_point_fields[property_name] = edit
	_point_rows[property_name] = row
	_piece_point_rows.append(row)


## closing the panel window hides it; Tab in the main view brings it back.
func _on_editor_window_closed() -> void:
	if _editor_window != null:
		_editor_window.hide()
	_set_status("panel hidden, Tab shows it again")


## switches the panel to one tab.
func _on_group_tab(group_name: String) -> void:
	_active_group = group_name
	for name in _group_rows.keys():
		(_group_rows[name] as Control).visible = str(name) == group_name
	var tab: Button = _group_tabs.get(group_name)
	if tab != null:
		tab.button_pressed = true
	if group_name == "script":
		_refresh_script_targets()


## a small panel label in the studio's white.
func _label(text: String, font_size: int = PANEL_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## the fixed-width name column at the start of a row.
func _row_label(text: String) -> Label:
	var label := _label(text, PANEL_FONT)
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


## a small grey note inside a tab.
func _note_label(text: String) -> Label:
	var label := _label(text, STAT_FONT)
	label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.84))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0.0, 0.0)
	return label


## a row with a name column and one control that fills the rest.
func _labeled_row(text: String, content: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	row.add_child(_row_label(text))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	return row


## a small panel button, wired to a callback when one is given.
func _button(text: String, callback: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", PANEL_FONT)
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


## a row of two equal panel buttons, added to a tab column.
func _button_pair(col: VBoxContainer, first_text: String, first_callback: Callable,
		second_text: String, second_callback: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	col.add_child(row)
	var first := _button(first_text, first_callback)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(first)
	var second := _button(second_text, second_callback)
	second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(second)
	return row


## a dropdown in the studio's button style.
func _make_option(items: Array) -> OptionButton:
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", PANEL_FONT)
	for item in items:
		option.add_item(str(item))
	# a piece dropdown applies the moment the designer picks a new entry; the
	# fill code sets .selected, which does not emit, so filling never trips it.
	if _piece_fields_commit:
		option.item_selected.connect(func(_index: int) -> void:
			_apply_transform())
	return option


## adds one of the studio's inset value fields to a container and returns its
## text box. the field shows the kit's up and down arrows; clicking them steps
## the number by `step`. a step of zero leaves the arrows inert.
func _add_field(parent: Control, text: String, step: float) -> LineEdit:
	var field := PanelContainer.new()
	field.theme_type_variation = "StudioField"
	field.custom_minimum_size = Vector2(0.0, FIELD_HEIGHT)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	field.tooltip_text = "type a value, or click the arrows" if step > 0.0 \
		else "type a value"
	parent.add_child(field)

	var edit := LineEdit.new()
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.caret_blink = true
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	edit.editable = true
	edit.text = text
	edit.add_theme_font_size_override("font_size", PANEL_FONT)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("font_selected_color", Color.BLACK)
	edit.add_theme_color_override("selection_color", Color(1.0, 1.0, 1.0, 0.35))
	edit.add_theme_color_override("caret_color", Color.WHITE)
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("read_only", StyleBoxEmpty.new())
	edit.add_theme_constant_override("minimum_character_width", 0)
	edit.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	field.add_child(edit)
	field.gui_input.connect(_on_field_gui_input.bind(edit, step, field))
	return edit


## steps a numeric field when its arrow strip is clicked or the wheel turns.
func _on_field_gui_input(event: InputEvent, edit: LineEdit, step: float,
		field: Control) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or step <= 0.0:
		return
	var direction := 0.0
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		direction = 1.0
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		direction = -1.0
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if button.position.x < field.size.x - ARROW_ZONE_WIDTH:
			return
		direction = 1.0 if button.position.y < field.size.y * 0.5 else -1.0
	else:
		return
	var value := _parse_edit(edit, 0.0) + step * direction
	edit.text = "%.2f" % value
	field.accept_event()


## three value fields stored under `<prefix>_x`, `<prefix>_y`, `<prefix>_z`.
func _make_triple(store: Dictionary, prefix: String, value: float,
		step: float = FIELD_STEP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for axis in ["x", "y", "z"]:
		var edit := _add_field(row, "%.2f" % value, step)
		store["%s_%s" % [prefix, axis]] = edit
		# a piece vector field commits on Enter like the other piece fields. the
		# transform pos/rot/size triples are left to their own commit loop, so
		# they are skipped here to avoid connecting them twice.
		if _piece_fields_commit and prefix != "pos" \
				and prefix != "rot" and prefix != "size":
			edit.text_submitted.connect(func(_text: String) -> void:
				_apply_transform())
	return row


## writes a vector into three value fields stored under a prefix.
func _set_triple(store: Dictionary, prefix: String, value: Vector3) -> void:
	var axes := ["x", "y", "z"]
	for i in 3:
		var edit: LineEdit = store.get("%s_%s" % [prefix, axes[i]]) as LineEdit
		if edit != null:
			edit.text = "%.2f" % value[i]


## reads a vector out of three value fields stored under a prefix.
func _parse_triple(store: Dictionary, prefix: String, fallback: Vector3) -> Vector3:
	return Vector3(
		_parse_edit(store.get(prefix + "_x") as LineEdit, fallback.x),
		_parse_edit(store.get(prefix + "_y") as LineEdit, fallback.y),
		_parse_edit(store.get(prefix + "_z") as LineEdit, fallback.z))


## three value fields in a list, with the given starting numbers.
func _make_list_triple(store: Array, defaults: Array,
		step: float = FIELD_STEP) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 3:
		store.append(_add_field(row, "%.2f" % float(defaults[i]), step))
	return row


## reads a number out of a text field, or the fallback when it is not one.
func _parse_edit(edit: LineEdit, fallback: float) -> float:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if not text.is_valid_float():
		return fallback
	return float(text)


## reads a number out of a list text field, or the fallback.
func _parse_list_edit(store: Array, index: int, fallback: float) -> float:
	if index < 0 or index >= store.size():
		return fallback
	return _parse_edit(store[index] as LineEdit, fallback)


## shows the selected piece's name and transform in the readout and panel, and
## refreshes the room counts and the scene name.
func _update_selection_ui() -> void:
	if _piece_label == null:
		return
	var has_selection := _selected != null and is_instance_valid(_selected)
	var selected_name := "none"
	if has_selection:
		selected_name = str(_selected.name)
	if _piece_name_row != null:
		_piece_name_row.visible = has_selection and _selected != _world
	if _piece_name_edit != null and not _piece_name_edit.has_focus():
		_piece_name_edit.text = selected_name if has_selection and _selected != _world else ""
	if _selected_label != null:
		if _selection.size() > 1:
			_selected_label.text = "selected: %d pieces" % _selection.size()
		else:
			_selected_label.text = "selected: %s" % selected_name
	if _piece_label != null:
		if _selection.size() > 1:
			_piece_label.text = "%d selected (%s)" % [_selection.size(), selected_name]
		else:
			_piece_label.text = selected_name
	if _scene_label != null:
		_scene_label.text = _scene_path.get_file() + (" *" if _dirty else "")
	if _hud_title != null:
		_hud_title.text = _scene_path.get_file()
	if _hud_stats != null:
		var blocks := 0
		var props := 0
		var points := 0
		if _world != null:
			for child in _world.get_children():
				if child is KitBlock:
					blocks += 1
				elif child is KitProp:
					props += 1
				elif child is KitPoint:
					points += 1
		_hud_stats.text = "%d blocks  %d models  %d points" % [blocks, props, points]
	var pos := Vector3.ZERO
	var size := Vector3.ZERO
	var rot := Vector3.ZERO
	if has_selection:
		pos = _selected.global_position
		rot = _selected.rotation_degrees
		if _selected is KitBlock:
			var block: KitBlock = _selected as KitBlock
			size = block.size
		elif _selected is KitProp:
			var prop: KitProp = _selected as KitProp
			size = prop.collision_size
		elif _selected is KitTerrain:
			size = (_selected as KitTerrain).size
		elif _selected is KitLadder:
			size = (_selected as KitLadder).size
		elif _selected is KitVehicle:
			size = (_selected as KitVehicle).size
		elif _selected is KitDecal:
			var decal_size := (_selected as KitDecal).size
			size = Vector3(decal_size.x, decal_size.y, 0.0)
	var axes := ["x", "y", "z"]
	for i in 3:
		var axis: String = axes[i]
		var pos_edit: LineEdit = _transform_edits.get("pos_" + axis)
		var size_edit: LineEdit = _transform_edits.get("size_" + axis)
		var rot_edit: LineEdit = _rot_edits.get("rot_" + axis)
		if pos_edit != null:
			pos_edit.text = ("%.2f" % pos[i]) if has_selection else ""
		if size_edit != null:
			size_edit.text = ("%.2f" % size[i]) if has_selection else ""
		if rot_edit != null:
			rot_edit.text = ("%.2f" % rot[i]) if has_selection else ""

	var is_block := has_selection and _selected is KitBlock
	var is_prop := has_selection and _selected is KitProp
	var is_point := has_selection and _selected is KitPoint
	var is_particles := has_selection and _selected is KitParticles
	var is_terrain := has_selection and _selected is KitTerrain
	var is_ladder := has_selection and _selected is KitLadder
	var is_vehicle := has_selection and _selected is KitVehicle
	var is_decal := has_selection and _selected is KitDecal
	var is_sky := has_selection and _selected is KitSky
	var is_actor := has_selection and _selected is KitSkyActor
	var is_behavior := has_selection and _selected is KitBehavior
	var is_fx := has_selection and _selected is KitFX
	var is_ui_element := has_selection and _selected is KitUIElement
	var is_sequence := has_selection and _selected is KitSequence
	var is_npc := has_selection and _selected is KitNPC
	var is_audio := has_selection and _selected is KitAudio
	var is_spawner := has_selection and _selected is KitSpawner
	var is_health := has_selection and _selected is KitHealth
	var is_sensor := has_selection and _selected is KitSensor
	var is_pickup := has_selection and _selected is KitPickup
	var is_camera := has_selection and _selected is KitCamera
	var is_flow := has_selection and _selected is KitFlow
	var is_projectile := has_selection and _selected is KitProjectile
	var is_shooter := has_selection and _selected is KitShooter
	var is_hazard := has_selection and _selected is KitHazard
	var is_teleport := has_selection and _selected is KitTeleport
	var is_platform := has_selection and _selected is KitPlatform
	var is_door := has_selection and _selected is KitDoor
	var is_dialog := has_selection and _selected is KitDialog
	var is_weapon := has_selection and _selected is KitWeapon
	var is_heal := has_selection and _selected is KitHeal
	var is_checkpoint := has_selection and _selected is KitCheckpoint
	var is_breakable := has_selection and _selected is KitBreakable
	var is_player_health := has_selection and _selected is KitPlayerHealth
	var is_triggerable := has_selection and (_selected is KitPoint \
		or _selected is KitParticles or _selected is KitVehicle \
		or _selected is KitSkyActor)
	var is_recolorable := has_selection and (_selected is KitBlock \
		or _selected is KitProp or _selected is KitTerrain \
		or _selected is KitDecal or _selected is KitParticles \
		or _selected is KitVehicle or _selected is KitSkyActor)
	for row in _piece_block_rows:
		(row as Control).visible = is_block
	for row in _piece_prop_rows:
		(row as Control).visible = is_prop
	for row in _piece_point_common_rows:
		(row as Control).visible = is_point
	for row in _piece_point_rows:
		(row as Control).visible = false
	for row in _piece_texture_rows:
		(row as Control).visible = is_block or is_prop or is_terrain or is_decal
	for row in _piece_particle_rows:
		(row as Control).visible = is_particles
	for row in _piece_ladder_rows:
		(row as Control).visible = is_ladder
	for row in _piece_vehicle_rows:
		(row as Control).visible = is_vehicle
	for row in _piece_decal_rows:
		(row as Control).visible = is_decal
	for row in _piece_sky_rows:
		(row as Control).visible = is_sky
	for row in _piece_actor_rows:
		(row as Control).visible = is_actor
	for row in _piece_behavior_rows:
		(row as Control).visible = is_behavior
	for row in _piece_fx_rows:
		(row as Control).visible = is_fx
	for row in _piece_ui_rows:
		(row as Control).visible = is_ui_element
	for row in _piece_sequence_rows:
		(row as Control).visible = is_sequence
	for row in _piece_npc_rows:
		(row as Control).visible = is_npc
	for row in _piece_audio_rows:
		(row as Control).visible = is_audio
	for row in _piece_spawner_rows:
		(row as Control).visible = is_spawner
	for row in _piece_health_rows:
		(row as Control).visible = is_health
	for row in _piece_sensor_rows:
		(row as Control).visible = is_sensor
	for row in _piece_pickup_rows:
		(row as Control).visible = is_pickup
	for row in _piece_camera_rows:
		(row as Control).visible = is_camera
	for row in _piece_flow_rows:
		(row as Control).visible = is_flow
	for row in _piece_projectile_rows:
		(row as Control).visible = is_projectile
	for row in _piece_shooter_rows:
		(row as Control).visible = is_shooter
	for row in _piece_hazard_rows:
		(row as Control).visible = is_hazard
	for row in _piece_teleport_rows:
		(row as Control).visible = is_teleport
	for row in _piece_platform_rows:
		(row as Control).visible = is_platform
	for row in _piece_door_rows:
		(row as Control).visible = is_door
	for row in _piece_dialog_rows:
		(row as Control).visible = is_dialog
	for row in _piece_weapon_rows:
		(row as Control).visible = is_weapon
	for row in _piece_heal_rows:
		(row as Control).visible = is_heal
	for row in _piece_checkpoint_rows:
		(row as Control).visible = is_checkpoint
	for row in _piece_breakable_rows:
		(row as Control).visible = is_breakable
	for row in _piece_player_health_rows:
		(row as Control).visible = is_player_health
	for row in _piece_trigger_rows:
		(row as Control).visible = is_triggerable
	for row in _piece_recolor_rows:
		(row as Control).visible = is_recolorable
	if _piece_recolor_edit != null:
		_piece_recolor_edit.text = _current_recolor().to_html(false)
	if is_triggerable:
		_piece_trigger_target_edit.text = str(_selected.get("trigger_target"))
		_piece_trigger_value_edit.text = str(_selected.get("trigger_value"))
		var action := str(_selected.get("trigger_action"))
		_piece_trigger_action_opt.selected = maxi(TRIGGER_ACTIONS.find(action), 0)

	if is_actor:
		var actor: KitSkyActor = _selected as KitSkyActor
		_piece_actor_model_edit.text = actor.model_path
		_piece_actor_mscale_edit.text = "%.2f" % actor.model_scale
		_set_triple(_piece_actor_mrot_edits, "mrot", actor.model_rotation_degrees)
		_piece_actor_travel_edit.text = "%.2f" % actor.travel
		_piece_actor_duration_edit.text = "%.2f" % actor.travel_duration
		_piece_actor_interval_edit.text = "%.2f" % actor.interval
		_piece_actor_arc_edit.text = "%.2f" % actor.arc_height
		_piece_actor_play_btn.set_pressed_no_signal(actor.playing)
		_piece_actor_play_btn.text = "on" if actor.playing else "off"
		_piece_actor_color_edit.text = actor.color.to_html(false)
		_piece_actor_swing_btn.set_pressed_no_signal(actor.swing_enabled)
		_piece_actor_swing_btn.text = "on" if actor.swing_enabled else "off"
		_piece_actor_swing_height_edit.text = "%.2f" % actor.swing_height
		_piece_actor_swing_width_edit.text = "%.2f" % actor.swing_width
		_piece_actor_swing_speed_edit.text = "%.2f" % actor.swing_speed
		_piece_actor_sound_edit.text = actor.sound_path
		_piece_actor_volume_edit.text = "%.1f" % actor.sound_volume_db
		_piece_actor_pitch_edit.text = "%.2f" % actor.sound_pitch
		_piece_actor_loop_btn.set_pressed_no_signal(actor.sound_loop)
		_piece_actor_loop_btn.text = "on" if actor.sound_loop else "off"
		_piece_actor_ab_btn.set_pressed_no_signal(actor.afterburner_enabled)
		_piece_actor_ab_btn.text = "on" if actor.afterburner_enabled else "off"
		_piece_actor_ab_tex_edit.text = actor.afterburner_texture_path
		_piece_actor_ab_color_edit.text = actor.afterburner_color.to_html(false)
		_piece_actor_ab_amount_edit.text = str(actor.afterburner_amount)
		_piece_actor_ab_life_edit.text = "%.2f" % actor.afterburner_lifetime
		_piece_actor_ab_speed_edit.text = "%.2f" % actor.afterburner_speed
		_piece_actor_ab_size_edit.text = "%.2f" % actor.afterburner_size
		_piece_actor_ab_spread_edit.text = "%.2f" % actor.afterburner_spread
		_piece_actor_ab_radius_edit.text = "%.2f" % actor.afterburner_radius
		_set_triple(_piece_actor_ab_offset_edits, "aboff", actor.afterburner_offset)
		_set_triple(_piece_actor_ab_gravity_edits, "abgrav", actor.afterburner_gravity)
		_piece_actor_kind_opt.selected = clampi(int(actor.kind), 0,
			KitSkyActor.KIND_NAMES.size() - 1)
		_piece_actor_orbit_radius_edit.text = "%.2f" % actor.orbit_radius
		_piece_actor_orbit_height_edit.text = "%.2f" % actor.orbit_height
		_piece_actor_orbit_speed_edit.text = "%.2f" % actor.orbit_speed
		_piece_actor_fire_mode_opt.selected = clampi(int(actor.fire_mode), 0,
			KitSkyActor.FIRE_MODE_NAMES.size() - 1)
		_piece_actor_rof_edit.text = "%.2f" % actor.rate_of_fire
		_piece_actor_burst_edit.text = str(actor.burst_count)
		_piece_actor_burst_pause_edit.text = "%.2f" % actor.burst_pause
		_piece_actor_gun_range_edit.text = "%.2f" % actor.gunfire_range
		_piece_actor_tracer_speed_edit.text = "%.2f" % actor.tracer_speed
		_piece_actor_tracer_length_edit.text = "%.2f" % actor.tracer_length
		_piece_actor_tracer_width_edit.text = "%.3f" % actor.tracer_width
		_piece_actor_tracer_spread_edit.text = "%.2f" % actor.tracer_spread
		_piece_actor_tracer_color_edit.text = actor.tracer_color.to_html(false)
		_piece_actor_tracer_tex_edit.text = actor.tracer_texture_path
		_piece_actor_muzzle_btn.set_pressed_no_signal(actor.muzzle_flash_enabled)
		_piece_actor_muzzle_btn.text = "on" if actor.muzzle_flash_enabled else "off"
		_piece_actor_blast_tex_edit.text = actor.blast_texture_path
		_piece_actor_blast_color_edit.text = actor.blast_color.to_html(false)
		_piece_actor_blast_amount_edit.text = str(actor.blast_amount)
		_piece_actor_blast_life_edit.text = "%.2f" % actor.blast_lifetime
		_piece_actor_blast_speed_edit.text = "%.2f" % actor.blast_speed
		_piece_actor_blast_size_edit.text = "%.2f" % actor.blast_size
		_piece_actor_blast_spread_edit.text = "%.2f" % actor.blast_spread
		_piece_actor_blast_radius_edit.text = "%.2f" % actor.blast_radius
		_set_triple(_piece_actor_blast_gravity_edits, "bgrav", actor.blast_gravity)
	elif is_behavior:
		var behavior: KitBehavior = _selected as KitBehavior
		_piece_behavior_enabled_btn.set_pressed_no_signal(behavior.enabled)
		_piece_behavior_enabled_btn.text = "on" if behavior.enabled else "off"
		_piece_behavior_event_opt.selected = clampi(int(behavior.event), 0,
			KitBehavior.EVENT_NAMES.size() - 1)
		_piece_behavior_interval_edit.text = "%.2f" % behavior.interval
		_piece_behavior_signal_in_edit.text = behavior.signal_in
		_piece_behavior_signal_out_edit.text = behavior.signal_out
		_piece_behavior_action_opt.selected = clampi(int(behavior.action), 0,
			KitBehavior.ACTION_NAMES.size() - 1)
		_piece_behavior_target_edit.text = behavior.target
		_set_triple(_piece_behavior_move_edits, "bmove", behavior.move_to)
		_piece_behavior_speed_edit.text = "%.2f" % behavior.speed
		_piece_behavior_touch_edit.text = "%.2f" % behavior.touch_size
		_piece_behavior_cond_var_edit.text = behavior.condition_var
		_piece_behavior_cond_op_opt.selected = clampi(int(behavior.condition_op), 0,
			KitBehavior.OP_NAMES.size() - 1)
		_piece_behavior_cond_value_edit.text = behavior.condition_value
		_piece_behavior_set_var_edit.text = behavior.set_var_name
		_piece_behavior_set_value_edit.text = behavior.set_var_value
		_piece_behavior_save_file_edit.text = behavior.save_file
	elif is_fx:
		_fill_fx_fields(_selected as KitFX)
	elif is_ui_element:
		_fill_ui_element_fields(_selected as KitUIElement)
	elif is_sequence:
		_fill_sequence_fields(_selected as KitSequence)
	elif is_npc:
		_fill_npc_fields(_selected as KitNPC)
	elif is_audio:
		_fill_audio_fields(_selected as KitAudio)
	elif is_spawner:
		_fill_spawner_fields(_selected as KitSpawner)
	elif is_health:
		_fill_health_fields(_selected as KitHealth)
	elif is_sensor:
		_fill_sensor_fields(_selected as KitSensor)
	elif is_pickup:
		_fill_pickup_fields(_selected as KitPickup)
	elif is_camera:
		_fill_camera_fields(_selected as KitCamera)
	elif is_flow:
		_fill_flow_fields(_selected as KitFlow)
	elif is_projectile:
		_fill_projectile_fields(_selected as KitProjectile)
	elif is_shooter:
		_fill_shooter_fields(_selected as KitShooter)
	elif is_hazard:
		_fill_hazard_fields(_selected as KitHazard)
	elif is_teleport:
		_fill_teleport_fields(_selected as KitTeleport)
	elif is_platform:
		_fill_platform_fields(_selected as KitPlatform)
	elif is_door:
		_fill_door_fields(_selected as KitDoor)
	elif is_dialog:
		_fill_dialog_fields(_selected as KitDialog)
	elif is_weapon:
		_fill_weapon_fields(_selected as KitWeapon)
	elif is_heal:
		_fill_heal_fields(_selected as KitHeal)
	elif is_checkpoint:
		_fill_checkpoint_fields(_selected as KitCheckpoint)
	elif is_breakable:
		_fill_breakable_fields(_selected as KitBreakable)
	elif is_player_health:
		_fill_player_health_fields(_selected as KitPlayerHealth)
	elif is_block:
		var block: KitBlock = _selected as KitBlock
		_piece_shape_opt.selected = int(block.shape)
		_piece_palette_opt.selected = int(block.palette)
		_piece_ramp_edit.text = "%.2f" % block.ramp_rise
		_piece_steps_edit.text = str(block.steps)
		_piece_mat_enable_btn.set_pressed_no_signal(block.custom_material)
		_piece_mat_enable_btn.text = "on" if block.custom_material else "off"
		_piece_mat_color_edit.text = block.material_color.to_html(false)
		_piece_mat_rough_edit.text = "%.2f" % block.material_roughness
		_piece_mat_metal_edit.text = "%.2f" % block.material_metallic
		_piece_mat_emit_edit.text = block.material_emission.to_html(false)
		_piece_mat_emit_energy_edit.text = "%.2f" % block.material_emission_energy
		_piece_uvsx_edit.text = "%.2f" % block.material_uv_scale.x
		_piece_uvsy_edit.text = "%.2f" % block.material_uv_scale.y
		_piece_uvox_edit.text = "%.2f" % block.material_uv_offset.x
		_piece_uvoy_edit.text = "%.2f" % block.material_uv_offset.y
		_piece_uvrot_edit.text = "%.2f" % block.material_uv_rotation
		_piece_triplanar_btn.set_pressed_no_signal(block.material_triplanar)
		_piece_triplanar_btn.text = "on" if block.material_triplanar else "off"
		_piece_solid_btn.set_pressed_no_signal(block.solid)
		_piece_solid_btn.text = "on" if block.solid else "off"
		_piece_tile_edit.text = "%.2f" % block.texture_tiling
		_piece_tint_edit.text = block.texture_tint.to_html(false)
		_piece_resolution_edit.text = str(block.texture_resolution)
	elif is_prop:
		var prop: KitProp = _selected as KitProp
		_piece_scale_edit.text = "%.2f" % prop.model_scale.x
		_piece_visible_btn.set_pressed_no_signal(prop.visible_model)
		_piece_visible_btn.text = "on" if prop.visible_model else "off"
		_piece_solid_btn.set_pressed_no_signal(prop.solid)
		_piece_solid_btn.text = "on" if prop.solid else "off"
		_piece_rigid_btn.set_pressed_no_signal(prop.rigid)
		_piece_rigid_btn.text = "on" if prop.rigid else "off"
		_piece_mass_edit.text = "%.2f" % prop.mass
		_piece_tile_edit.text = "%.2f" % prop.texture_tiling
		_piece_tint_edit.text = prop.texture_tint.to_html(false)
		_piece_resolution_edit.text = str(prop.texture_resolution)
	elif is_terrain:
		var terrain: KitTerrain = _selected as KitTerrain
		_piece_tile_edit.text = "%.2f" % terrain.texture_tiling
		_piece_tint_edit.text = terrain.texture_tint.to_html(false)
		_piece_resolution_edit.text = str(terrain.texture_resolution)
	elif is_ladder:
		var ladder: KitLadder = _selected as KitLadder
		_piece_climb_edit.text = "%.2f" % ladder.climb_speed
		_piece_ladder_scale_edit.text = "%.2f" % ladder.model_scale.x
	elif is_vehicle:
		var vehicle: KitVehicle = _selected as KitVehicle
		_piece_vehicle_speed_edit.text = "%.2f" % vehicle.drive_speed
		_piece_vehicle_travel_edit.text = "%.2f" % vehicle.travel_distance
		_piece_vehicle_scale_edit.text = "%.2f" % vehicle.model_scale.x
	elif is_decal:
		var decal: KitDecal = _selected as KitDecal
		_piece_tile_edit.text = "%.2f" % decal.texture_tiling
		_piece_tint_edit.text = decal.texture_tint.to_html(false)
		_piece_resolution_edit.text = str(decal.texture_resolution)
		_piece_decal_opacity_edit.text = "%.2f" % decal.opacity
	elif is_sky:
		var sky: KitSky = _selected as KitSky
		if _sky_mode_opt != null:
			_sky_mode_opt.select(clampi(int(sky.mode), 0, 2))
		if _skybox_opt != null and not _skybox_paths.is_empty():
			var sky_index := _skybox_paths.find(sky.skybox_path)
			_skybox_opt.select(sky_index if sky_index >= 0 else 0)
		_piece_sky_top_edit.text = sky.sky_top_color.to_html(false)
		_piece_sky_horizon_edit.text = sky.sky_horizon_color.to_html(false)
		_piece_sky_ground_edit.text = sky.ground_bottom_color.to_html(false)
		_piece_sky_energy_edit.text = "%.2f" % sky.sky_energy
		_piece_sky_ambient_edit.text = "%.2f" % sky.ambient_energy
		_piece_sky_fog_edit.text = "%.3f" % sky.fog_density
	elif is_particles:
		var particles: KitParticles = _selected as KitParticles
		_piece_effect_opt.selected = int(particles.effect)
		_piece_amount_edit.text = str(particles.amount)
		_piece_life_edit.text = "%.2f" % particles.lifetime
		_piece_speed_edit.text = "%.2f" % particles.speed
		_piece_psize_edit.text = "%.2f" % particles.size
		_piece_radius_edit.text = "%.2f" % particles.emission_radius
		_piece_color_edit.text = particles.color.to_html(false)
		(_piece_gravity_edits[0] as LineEdit).text = "%.2f" % particles.gravity.x
		(_piece_gravity_edits[1] as LineEdit).text = "%.2f" % particles.gravity.y
		(_piece_gravity_edits[2] as LineEdit).text = "%.2f" % particles.gravity.z
		_piece_emit_btn.set_pressed_no_signal(particles.emitting)
		_piece_emit_btn.text = "on" if particles.emitting else "off"
		_piece_particle_texture_edit.text = particles.texture_path
		_piece_particle_texres_edit.text = str(particles.texture_resolution)
	elif is_point:
		var point: KitPoint = _selected as KitPoint
		_piece_kind_opt.selected = int(point.kind)
		_piece_id_edit.text = point.point_id
		_piece_section_edit.text = point.section_id
		_piece_note_edit.text = point.note
		_fill_point_fields(point)
		_sync_point_rows(int(point.kind))
		if int(point.kind) == int(KitPoint.Kind.CUSTOM):
			_rebuild_custom_property_rows(point.custom_data, point)
		else:
			_clear_custom_property_rows()
	else:
		_piece_id_edit.text = ""
		_piece_section_edit.text = ""
		_piece_note_edit.text = ""
	_refresh_script_targets()


## fills the selected point's kind-specific fields from the node.
func _fill_point_fields(point: KitPoint) -> void:
	for raw_name in _point_fields.keys():
		var property_name := str(raw_name)
		var edit: LineEdit = _point_fields[raw_name] as LineEdit
		if edit == null:
			continue
		var value: Variant = point.get(property_name)
		if typeof(value) == TYPE_INT:
			edit.text = str(int(value))
		elif typeof(value) == TYPE_FLOAT:
			edit.text = "%.2f" % float(value)
		else:
			edit.text = str(value)


## shows only the point rows that belong to the given kind.
func _sync_point_rows(kind: int) -> void:
	var allowed: Array = POINT_KIND_PROPERTIES.get(kind, [])
	for raw_name in _point_rows.keys():
		var row: Control = _point_rows[raw_name] as Control
		if row != null:
			row.visible = allowed.has(str(raw_name))
	var is_custom := kind == int(KitPoint.Kind.CUSTOM)
	if _piece_custom_note != null:
		_piece_custom_note.visible = is_custom
	if _piece_custom_box != null:
		_piece_custom_box.visible = is_custom
	if _piece_custom_add_row != null:
		_piece_custom_add_row.visible = is_custom


## shows or hides the whole custom entity block at once.
func _set_custom_ui_visible(on: bool) -> void:
	if _piece_custom_note != null:
		_piece_custom_note.visible = on
	if _piece_custom_box != null:
		_piece_custom_box.visible = on
	if _piece_custom_add_row != null:
		_piece_custom_add_row.visible = on


## reacts to the point kind dropdown. the moment "custom" is chosen the editor
## is shown and refilled from the selected point's preserved properties, so
## switching to another kind and back never loses what was typed.
func _on_point_kind_chosen(index: int) -> void:
	var is_custom := index == int(KitPoint.Kind.CUSTOM)
	_set_custom_ui_visible(is_custom)
	if is_custom:
		if _selected is KitPoint:
			_rebuild_custom_property_rows((_selected as KitPoint).custom_data,
				_selected)
	else:
		_clear_custom_property_rows()


## fills the selected effect's module fields from the node.
func _fill_fx_fields(fx: KitFX) -> void:
	_piece_fx_target_edit.text = fx.target_name
	_piece_fx_shape_opt.selected = clampi(int(fx.shape), 0,
		KitFX.SHAPE_NAMES.size() - 1)
	_set_triple(_piece_fx_shape_size_edits, "fxsize", fx.shape_size)
	_piece_fx_shape_color_edit.text = fx.shape_color.to_html(false)
	_set_fx_toggle(_piece_fx_glow_btn, fx.glow_enabled)
	_piece_fx_glow_color_edit.text = fx.glow_color.to_html(false)
	_piece_fx_glow_energy_edit.text = "%.2f" % fx.glow_energy
	_set_fx_toggle(_piece_fx_glow_pulse_btn, fx.glow_pulse)
	_piece_fx_glow_pulse_speed_edit.text = "%.2f" % fx.glow_pulse_speed
	_piece_fx_glow_pulse_min_edit.text = "%.2f" % fx.glow_pulse_min
	_piece_fx_glow_pulse_max_edit.text = "%.2f" % fx.glow_pulse_max
	_set_fx_toggle(_piece_fx_tint_btn, fx.tint_enabled)
	_piece_fx_tint_color_edit.text = fx.tint_color.to_html(false)
	_set_fx_toggle(_piece_fx_fade_btn, fx.fade_enabled)
	_piece_fx_fade_alpha_edit.text = "%.2f" % fx.fade_alpha
	_set_fx_toggle(_piece_fx_fade_pulse_btn, fx.fade_pulse)
	_piece_fx_fade_pulse_speed_edit.text = "%.2f" % fx.fade_pulse_speed
	_piece_fx_fade_pulse_min_edit.text = "%.2f" % fx.fade_pulse_min
	_piece_fx_fade_pulse_max_edit.text = "%.2f" % fx.fade_pulse_max
	_set_fx_toggle(_piece_fx_bob_btn, fx.bob_enabled)
	_piece_fx_bob_height_edit.text = "%.2f" % fx.bob_height
	_piece_fx_bob_width_edit.text = "%.2f" % fx.bob_width
	_piece_fx_bob_speed_edit.text = "%.2f" % fx.bob_speed
	_piece_fx_bob_phase_edit.text = "%.2f" % fx.bob_phase
	_set_fx_toggle(_piece_fx_spin_btn, fx.spin_enabled)
	_piece_fx_spin_speed_edit.text = "%.2f" % fx.spin_speed
	_piece_fx_spin_axis_opt.selected = clampi(int(fx.spin_axis), 0,
		KitFX.SPIN_AXIS_NAMES.size() - 1)
	_set_fx_toggle(_piece_fx_scale_btn, fx.scale_pulse_enabled)
	_piece_fx_scale_amount_edit.text = "%.2f" % fx.scale_pulse_amount
	_piece_fx_scale_speed_edit.text = "%.2f" % fx.scale_pulse_speed


## sets a module toggle's state and caption without re-firing its signal.
func _set_fx_toggle(button: Button, on: bool) -> void:
	if button == null:
		return
	button.set_pressed_no_signal(on)
	button.text = "on" if on else "off"


## fills the selected health node's fields from the node.
func _fill_health_fields(health: KitHealth) -> void:
	_piece_health_max_edit.text = "%.0f" % health.max_health
	_piece_health_current_edit.text = "%.0f" % health.health
	_piece_health_damage_signal_edit.text = health.damage_signal
	_piece_health_damage_amount_edit.text = "%.2f" % health.damage_amount
	_piece_health_hit_signal_edit.text = health.on_hit_signal
	_piece_health_death_signal_edit.text = health.on_death_signal
	_piece_health_destroy_btn.set_pressed_no_signal(health.destroy_on_death)
	_piece_health_destroy_btn.text = "on" if health.destroy_on_death else "off"
	_piece_health_drop_edit.text = health.drop_on_death
	_piece_health_flash_btn.set_pressed_no_signal(health.flash_on_hit)
	_piece_health_flash_btn.text = "on" if health.flash_on_hit else "off"
	_piece_health_flash_time_edit.text = "%.2f" % health.flash_time
	_piece_health_flash_color_edit.text = health.flash_color.to_html(false)


## fills the selected sensor's fields from the node.
func _fill_sensor_fields(sensor: KitSensor) -> void:
	_piece_sensor_enter_edit.text = sensor.signal_enter
	_piece_sensor_exit_edit.text = sensor.signal_exit
	_piece_sensor_group_edit.text = sensor.only_group
	_piece_sensor_once_btn.set_pressed_no_signal(sensor.once)
	_piece_sensor_once_btn.text = "on" if sensor.once else "off"
	_piece_sensor_size_edit.text = "%.2f" % sensor.size


## fills the selected pickup's fields from the node.
func _fill_pickup_fields(pickup: KitPickup) -> void:
	_piece_pickup_var_edit.text = pickup.give_var
	_piece_pickup_amount_edit.text = "%.2f" % pickup.give_amount
	_piece_pickup_mode_opt.selected = clampi(pickup.give_mode, 0,
		KitPickup.MODE_NAMES.size() - 1)
	_piece_pickup_signal_edit.text = pickup.collect_signal
	_piece_pickup_sound_edit.text = pickup.sound_path
	_piece_pickup_respawn_btn.set_pressed_no_signal(pickup.respawn)
	_piece_pickup_respawn_btn.text = "on" if pickup.respawn else "off"
	_piece_pickup_respawn_time_edit.text = "%.2f" % pickup.respawn_time
	_piece_pickup_size_edit.text = "%.2f" % pickup.size
	_piece_pickup_group_edit.text = pickup.only_group
	_piece_pickup_color_edit.text = pickup.color.to_html(false)


## fills the selected camera's fields from the node.
func _fill_camera_fields(camera: KitCamera) -> void:
	_piece_camera_mode_opt.selected = clampi(int(camera.mode), 0,
		KitCamera.MODE_NAMES.size() - 1)
	_piece_camera_target_edit.text = camera.target_name
	_piece_camera_distance_edit.text = "%.2f" % camera.follow_distance
	_piece_camera_height_edit.text = "%.2f" % camera.follow_height
	_piece_camera_smooth_edit.text = "%.2f" % camera.follow_smooth
	_piece_camera_radius_edit.text = "%.2f" % camera.orbit_radius
	_piece_camera_orbit_height_edit.text = "%.2f" % camera.orbit_height
	_piece_camera_speed_edit.text = "%.2f" % camera.orbit_speed
	_piece_camera_fov_edit.text = "%.0f" % camera.fov
	_piece_camera_cut_edit.text = camera.cut_signal
	_piece_camera_start_btn.set_pressed_no_signal(camera.active_on_start)
	_piece_camera_start_btn.text = "on" if camera.active_on_start else "off"


## fills the selected flow director's fields from the node.
func _fill_flow_fields(flow: KitFlow) -> void:
	_piece_flow_start_edit.text = flow.start_phase
	_piece_flow_transitions.text = flow.transitions
	_piece_flow_auto_btn.set_pressed_no_signal(flow.auto_start)
	_piece_flow_auto_btn.text = "on" if flow.auto_start else "off"


## fills the selected projectile's fields from the node.
func _fill_projectile_fields(shot: KitProjectile) -> void:
	_piece_projectile_speed_edit.text = "%.2f" % shot.speed
	_set_triple(_piece_projectile_dir_edits, "projdir", shot.direction)
	_piece_projectile_gravity_edit.text = "%.2f" % shot.gravity_scale
	_piece_projectile_lifetime_edit.text = "%.2f" % shot.lifetime
	_piece_projectile_damage_edit.text = "%.2f" % shot.damage
	_piece_projectile_group_edit.text = shot.hit_group
	_piece_projectile_pierce_btn.set_pressed_no_signal(shot.piercing)
	_piece_projectile_pierce_btn.text = "on" if shot.piercing else "off"
	_piece_projectile_impact_signal_edit.text = shot.impact_signal
	_piece_projectile_impact_sound_edit.text = shot.impact_sound
	_piece_projectile_launch_edit.text = shot.launch_signal
	_piece_projectile_auto_btn.set_pressed_no_signal(shot.auto_launch)
	_piece_projectile_auto_btn.text = "on" if shot.auto_launch else "off"
	_piece_projectile_arm_edit.text = "%.2f" % shot.arm_delay
	_piece_projectile_size_edit.text = "%.2f" % shot.size
	_piece_projectile_color_edit.text = shot.color.to_html(false)


## fills the selected shooter's fields from the node.
func _fill_shooter_fields(shooter: KitShooter) -> void:
	_piece_shooter_prefab_edit.text = shooter.projectile_path
	_piece_shooter_trigger_opt.selected = clampi(int(shooter.trigger), 0,
		KitShooter.TRIGGER_NAMES.size() - 1)
	_piece_shooter_signal_edit.text = shooter.signal_in
	_piece_shooter_count_edit.text = str(shooter.count)
	_piece_shooter_interval_edit.text = "%.2f" % shooter.interval
	_piece_shooter_target_edit.text = shooter.target_name
	_set_triple(_piece_shooter_muzzle_edits, "muzzle", shooter.muzzle_offset)


## fills the selected hazard's fields from the node.
func _fill_hazard_fields(hazard: KitHazard) -> void:
	_piece_hazard_damage_edit.text = "%.2f" % hazard.damage
	_piece_hazard_interval_edit.text = "%.2f" % hazard.interval
	_piece_hazard_group_edit.text = hazard.only_group
	_piece_hazard_signal_edit.text = hazard.damage_signal
	_piece_hazard_size_edit.text = "%.2f" % hazard.size
	_piece_hazard_color_edit.text = hazard.color.to_html(false)


## fills the selected teleport's fields from the node.
func _fill_teleport_fields(warp: KitTeleport) -> void:
	_piece_teleport_dest_edit.text = warp.destination_name
	_set_triple(_piece_teleport_offset_edits, "tpoffset", warp.offset)
	_piece_teleport_group_edit.text = warp.only_group
	_piece_teleport_signal_edit.text = warp.teleport_signal
	_piece_teleport_cooldown_edit.text = "%.2f" % warp.cooldown
	_piece_teleport_size_edit.text = "%.2f" % warp.size
	_piece_teleport_color_edit.text = warp.color.to_html(false)


## fills the selected platform's fields from the node.
func _fill_platform_fields(platform: KitPlatform) -> void:
	_set_triple(_piece_platform_a_edits, "platfa", platform.point_a)
	_set_triple(_piece_platform_b_edits, "platfb", platform.point_b)
	_piece_platform_speed_edit.text = "%.2f" % platform.speed
	_piece_platform_pause_edit.text = "%.2f" % platform.pause_time
	_set_triple(_piece_platform_size_edits, "plats", platform.platform_size)
	_piece_platform_color_edit.text = platform.color.to_html(false)


## fills the selected door's fields from the node.
func _fill_door_fields(door: KitDoor) -> void:
	_set_triple(_piece_door_offset_edits, "dooroff", door.open_offset)
	_piece_door_speed_edit.text = "%.2f" % door.speed
	_piece_door_autoclose_edit.text = "%.2f" % door.auto_close_time
	_piece_door_startopen_btn.set_pressed_no_signal(door.starts_open)
	_piece_door_startopen_btn.text = "on" if door.starts_open else "off"
	_piece_door_open_signal_edit.text = door.open_signal
	_piece_door_close_signal_edit.text = door.close_signal
	_piece_door_toggle_signal_edit.text = door.toggle_signal
	_piece_door_opened_signal_edit.text = door.opened_signal
	_piece_door_closed_signal_edit.text = door.closed_signal
	_set_triple(_piece_door_size_edits, "doors", door.door_size)
	_piece_door_color_edit.text = door.color.to_html(false)


## fills the selected dialog's fields from the node.
func _fill_dialog_fields(dialog: KitDialog) -> void:
	_piece_dialog_lines.text = dialog.lines_text
	_piece_dialog_start_edit.text = dialog.start_signal
	_piece_dialog_advance_edit.text = dialog.advance_signal
	_piece_dialog_end_edit.text = dialog.end_signal
	_piece_dialog_auto_edit.text = "%.2f" % dialog.auto_advance
	_piece_dialog_font_edit.text = str(dialog.font_size)
	_piece_dialog_text_color_edit.text = dialog.text_color.to_html(false)
	_piece_dialog_speaker_color_edit.text = dialog.speaker_color.to_html(false)


## fills the selected weapon's fields from the node.
func _fill_weapon_fields(weapon: KitWeapon) -> void:
	_piece_weapon_prefab_edit.text = weapon.projectile_path
	_piece_weapon_rate_edit.text = "%.2f" % weapon.fire_rate
	_piece_weapon_target_edit.text = weapon.target_name
	_set_triple(_piece_weapon_muzzle_edits, "muzzle", weapon.muzzle_offset)
	_piece_weapon_signal_edit.text = weapon.fire_signal
	_piece_weapon_sound_edit.text = weapon.fire_sound


## fills the selected heal zone's fields from the node.
func _fill_heal_fields(zone: KitHeal) -> void:
	_piece_heal_amount_edit.text = "%.2f" % zone.heal_amount
	_piece_heal_interval_edit.text = "%.2f" % zone.interval
	_piece_heal_group_edit.text = zone.only_group
	_piece_heal_signal_edit.text = zone.heal_signal
	_piece_heal_size_edit.text = "%.2f" % zone.size
	_piece_heal_color_edit.text = zone.color.to_html(false)


## fills the selected checkpoint's fields from the node.
func _fill_checkpoint_fields(checkpoint: KitCheckpoint) -> void:
	_piece_checkpoint_size_edit.text = "%.2f" % checkpoint.size
	_piece_checkpoint_group_edit.text = checkpoint.only_group
	_set_triple(_piece_checkpoint_offset_edits, "cpoffset", checkpoint.respawn_offset)
	_piece_checkpoint_death_edit.text = checkpoint.death_signal
	_piece_checkpoint_respawn_edit.text = checkpoint.respawn_signal
	_piece_checkpoint_signal_edit.text = checkpoint.checkpoint_signal
	_piece_checkpoint_color_edit.text = checkpoint.color.to_html(false)
	_piece_checkpoint_active_color_edit.text = checkpoint.active_color.to_html(false)


## fills the selected breakable's fields from the node.
func _fill_breakable_fields(breakable: KitBreakable) -> void:
	_piece_breakable_health_edit.text = "%.0f" % breakable.max_health
	_set_triple(_piece_breakable_size_edits, "brksize", breakable.size)
	_piece_breakable_color_edit.text = breakable.color.to_html(false)
	_piece_breakable_signal_edit.text = breakable.break_signal
	_piece_breakable_drop_edit.text = breakable.drop_on_break


## fills the selected player health piece's fields from the node.
func _fill_player_health_fields(piece: KitPlayerHealth) -> void:
	_piece_player_health_max_edit.text = "%.0f" % piece.max_health
	_piece_player_health_target_edit.text = piece.target_name
	_piece_player_health_hurt_edit.text = piece.hurt_signal
	_piece_player_health_death_edit.text = piece.death_signal
	_piece_player_health_respawn_edit.text = piece.respawn_signal


## fills the selected spawner's fields from the node.
func _fill_spawner_fields(spawner: KitSpawner) -> void:
	_piece_spawner_prefab_edit.text = spawner.prefab_path
	_piece_spawner_trigger_opt.selected = clampi(int(spawner.trigger), 0,
		KitSpawner.TRIGGER_NAMES.size() - 1)
	_piece_spawner_signal_edit.text = spawner.signal_in
	_piece_spawner_touch_edit.text = "%.2f" % spawner.touch_size
	_piece_spawner_count_edit.text = str(spawner.count)
	_piece_spawner_interval_edit.text = "%.2f" % spawner.interval
	_piece_spawner_spread_edit.text = "%.2f" % spawner.spread_radius
	_piece_spawner_height_edit.text = "%.2f" % spawner.height_offset


## fills the selected audio node's fields from the node.
func _fill_audio_fields(audio: KitAudio) -> void:
	_piece_audio_kind_opt.selected = clampi(int(audio.kind), 0,
		KitAudio.KIND_NAMES.size() - 1)
	_piece_audio_stream_edit.text = audio.stream_path
	_piece_audio_volume_edit.text = "%.1f" % audio.volume_db
	_piece_audio_pitch_edit.text = "%.2f" % audio.pitch
	_piece_audio_loop_btn.set_pressed_no_signal(audio.loop)
	_piece_audio_loop_btn.text = "on" if audio.loop else "off"
	_piece_audio_autoplay_btn.set_pressed_no_signal(audio.autoplay)
	_piece_audio_autoplay_btn.text = "on" if audio.autoplay else "off"
	_piece_audio_signal_edit.text = audio.trigger_signal
	_piece_audio_distance_edit.text = "%.2f" % audio.max_distance


## fills the selected NPC's fields from the node.
func _fill_npc_fields(npc: KitNPC) -> void:
	_piece_npc_mode_opt.selected = clampi(int(npc.mode), 0,
		KitNPC.MODE_NAMES.size() - 1)
	_piece_npc_speed_edit.text = "%.2f" % npc.speed
	_piece_npc_face_btn.set_pressed_no_signal(npc.rotate_to_face)
	_piece_npc_face_btn.text = "on" if npc.rotate_to_face else "off"
	_set_triple(_piece_npc_patrol_from_edits, "npca", npc.patrol_from)
	_set_triple(_piece_npc_patrol_to_edits, "npcb", npc.patrol_to)
	_piece_npc_pause_edit.text = "%.2f" % npc.patrol_pause
	_piece_npc_target_edit.text = npc.target_name
	_piece_npc_range_edit.text = "%.2f" % npc.chase_range
	_piece_npc_model_edit.text = npc.model_path
	_piece_npc_color_edit.text = npc.body_color.to_html(false)
	_set_triple(_piece_npc_size_edits, "npcs", npc.body_size)


## fills the selected sequence's fields from the node.
func _fill_sequence_fields(sequence: KitSequence) -> void:
	_piece_sequence_timeline.text = sequence.timeline
	_piece_sequence_trigger_opt.selected = clampi(int(sequence.trigger), 0,
		KitSequence.TRIGGER_NAMES.size() - 1)
	_piece_sequence_signal_edit.text = sequence.signal_in
	_piece_sequence_touch_edit.text = "%.2f" % sequence.touch_size
	_piece_sequence_loop_btn.set_pressed_no_signal(sequence.loop)
	_piece_sequence_loop_btn.text = "on" if sequence.loop else "off"


## fills the selected UI element's fields from the node.
func _fill_ui_element_fields(element: KitUIElement) -> void:
	_piece_ui_kind_opt.selected = clampi(int(element.kind), 0,
		KitUIElement.KIND_NAMES.size() - 1)
	_piece_ui_text_edit.text = element.text
	_piece_ui_follow_var_edit.text = element.follow_var
	_piece_ui_texture_edit.text = element.texture_path
	_piece_ui_rect_x_edit.text = "%.2f" % element.rect_x
	_piece_ui_rect_y_edit.text = "%.2f" % element.rect_y
	_piece_ui_rect_w_edit.text = "%.2f" % element.rect_w
	_piece_ui_rect_h_edit.text = "%.2f" % element.rect_h
	_piece_ui_color_edit.text = element.color.to_html(false)
	_piece_ui_font_size_edit.text = str(element.font_size)
	_piece_ui_align_opt.selected = clampi(int(element.align), 0,
		KitUIElement.ALIGN_NAMES.size() - 1)
	_piece_ui_signal_edit.text = element.signal_out
	_piece_ui_visible_btn.set_pressed_no_signal(element.visible_on_start)
	_piece_ui_visible_btn.text = "on" if element.visible_on_start else "off"
	_piece_ui_show_var_edit.text = element.show_when_var


## appends one empty key/value row to the custom entity editor.
func _on_add_custom_property() -> void:
	_make_custom_property_row("", "")


## builds one key/value row: a name field, a value field and a remove button.
func _make_custom_property_row(key: String, value: String) -> void:
	if _piece_custom_box == null:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	# each _add_field call parents its own studio field into the row already.
	var key_edit := _add_field(row, key, 0.0)
	var value_edit := _add_field(row, value, 0.0)
	var remove := _button("x")
	remove.tooltip_text = "remove this property"
	remove.pressed.connect(_on_remove_custom_property.bind(row))
	row.add_child(remove)
	_piece_custom_box.add_child(row)
	_piece_custom_entries.append({"row": row, "key": key_edit, "value": value_edit})


## drops one property row out of the custom entity editor.
func _on_remove_custom_property(row: Control) -> void:
	for index in range(_piece_custom_entries.size() - 1, -1, -1):
		var entry: Dictionary = _piece_custom_entries[index]
		if entry.get("row") == row:
			_piece_custom_entries.remove_at(index)
			break
	if is_instance_valid(row):
		row.queue_free()


## empties the custom property editor and forgets which point it mirrored.
func _clear_custom_property_rows() -> void:
	for entry in _piece_custom_entries:
		var row := (entry as Dictionary).get("row") as Control
		if row != null and is_instance_valid(row):
			row.queue_free()
	_piece_custom_entries.clear()
	_custom_rows_owner = null


## fills the custom property editor from a dictionary of properties and marks
## it as mirroring [param owner], so apply knows the rows belong to it.
func _rebuild_custom_property_rows(data: Dictionary, owner: Node = null) -> void:
	_clear_custom_property_rows()
	for raw_key in data.keys():
		var key := str(raw_key)
		var value: Variant = data[raw_key]
		_make_custom_property_row(key, _custom_value_to_text(value))
	_custom_rows_owner = owner


## renders one stored property value as editor text.
func _custom_value_to_text(value: Variant) -> String:
	if value is bool:
		return "true" if value else "false"
	if value is int:
		return str(value)
	if value is float:
		return "%.4f" % value
	return str(value)


## reads the custom property rows back into a dictionary. a value that is a
## whole number, a decimal, or true/false is stored with that type; anything
## else is stored as text.
func _collect_custom_data() -> Dictionary:
	var data := {}
	for entry in _piece_custom_entries:
		var dict := entry as Dictionary
		var key_edit := dict.get("key") as LineEdit
		var value_edit := dict.get("value") as LineEdit
		if key_edit == null or value_edit == null:
			continue
		var key := key_edit.text.strip_edges()
		if key.is_empty():
			continue
		data[key] = _parse_custom_value(value_edit.text)
	return data


## turns one typed value of text into the value a property stores.
func _parse_custom_value(raw: String) -> Variant:
	var text := raw.strip_edges()
	var lowered := text.to_lower()
	if lowered == "true":
		return true
	if lowered == "false":
		return false
	if text.is_valid_int():
		return int(text)
	if text.is_valid_float():
		return float(text)
	return text


## puts a message in the panel status line.
func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.tooltip_text = message


## selects a piece, or clears the selection when given null.
func _select(node: Node3D) -> void:
	if node != null and not is_instance_valid(node):
		node = null
	_selection.clear()
	if node != null:
		_selection.append(node)
	_selected = node
	if node is KitSky:
		_adopt_editor_sky_environment()
	if _gizmo != null:
		_gizmo.visible = node != null
	_update_selection_ui()
	_refresh_point_markers()
	_refresh_explorer()
	_update_gizmo()


## toggles one piece in the current selection (Ctrl/Shift-click).
func _additive_pick(node: Node3D) -> void:
	if node == null or not is_instance_valid(node) or node == _world:
		return
	var picked: Array = _selection.duplicate()
	if picked.has(node):
		picked.erase(node)
	else:
		picked.append(node)
	_set_selection(picked)
	if _selection.is_empty():
		_set_status("nothing selected")
	elif _selection.size() == 1:
		_set_status("selected " + str(_selected.name))
	else:
		_set_status("selected %d pieces" % _selection.size())


## selects a picked piece, either replacing or extending the selection.
func _choose_picked(node: Node3D, additive: bool) -> void:
	if additive:
		_additive_pick(node)
		return
	_select(node)
	_set_status("selected " + str(node.name))


## replaces the selection with a list of pieces.
func _set_selection(nodes: Array) -> void:
	_selection.clear()
	for raw_node in nodes:
		var node := raw_node as Node3D
		if node != null and is_instance_valid(node):
			_selection.append(node)
	if _selection.is_empty():
		_selected = null
	else:
		_selected = _selection[_selection.size() - 1] as Node3D
	if _selected is KitSky:
		_adopt_editor_sky_environment()
	if _gizmo != null:
		_gizmo.visible = _selected != null
	_update_selection_ui()
	_refresh_point_markers()
	_refresh_explorer()
	_update_gizmo()


## converts a point in the 3D view's pixels to the main UI's units.
func _viewport_to_container(point: Vector2) -> Vector2:
	if _viewport_container == null or _subviewport == null:
		return point
	var owner_size := _viewport_container.size
	var viewport_size := Vector2(_subviewport.size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return point
	return Vector2(point.x * owner_size.x / viewport_size.x,
		point.y * owner_size.y / viewport_size.y)


## draws the marquee rectangle on screen from the two view corners.
func _update_marquee_rect() -> void:
	if _marquee_rect == null:
		return
	var a := _viewport_to_container(_marquee_start)
	var b := _viewport_to_container(_marquee_current)
	var top_left := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var bottom_right := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	_marquee_rect.position = top_left
	_marquee_rect.size = bottom_right - top_left
	_marquee_rect.visible = true


## collects the pieces a marquee can pick, descending into designer groups.
func _collect_marquee_pieces(parent: Node, found: Array) -> void:
	for child in parent.get_children():
		if not (child is Node3D) or child == _world:
			continue
		var piece := child as Node3D
		if _is_kit_piece_node(piece):
			found.append(piece)
		elif _is_group_node(piece):
			var before := found.size()
			_collect_marquee_pieces(piece, found)
			if found.size() == before:
				found.append(piece)
		else:
			found.append(piece)


## selects every piece whose centre lies inside the marquee rectangle.
func _finish_marquee(additive: bool = false) -> void:
	if _world == null or _camera == null:
		return
	var a := _viewport_to_container(_marquee_start)
	var b := _viewport_to_container(_marquee_current)
	var rect := Rect2(
		Vector2(minf(a.x, b.x), minf(a.y, b.y)),
		Vector2(absf(b.x - a.x), absf(b.y - a.y)))
	var candidates: Array = []
	_collect_marquee_pieces(_world, candidates)
	var picked: Array = []
	for raw_piece in candidates:
		var piece := raw_piece as Node3D
		if piece == null or not is_instance_valid(piece):
			continue
		if not piece.is_visible_in_tree():
			continue
		if _camera.is_position_behind(piece.global_position):
			continue
		var screen := _viewport_to_container(
			_camera.unproject_position(piece.global_position))
		if rect.has_point(screen):
			picked.append(piece)
	if additive:
		var combined: Array = _selection.duplicate()
		for raw_piece in picked:
			if not combined.has(raw_piece):
				combined.append(raw_piece)
		picked = combined
	_set_selection(picked)
	if _selection.is_empty():
		_set_status("nothing selected")
	else:
		_set_status("selected %d pieces" % _selection.size())


## keeps the highlight box and the transform gizmo around the selected piece.
func _update_gizmo() -> void:
	_update_transform_gizmo()
	if _gizmo == null:
		return
	if _selected == null or not is_instance_valid(_selected):
		_gizmo.visible = false
		return
	_gizmo.visible = true
	var size := Vector3(0.5, 0.5, 0.5)
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		size = block.size
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		size = prop.collision_size.max(Vector3(0.5, 0.5, 0.5))
	elif _selected is KitTerrain:
		size = (_selected as KitTerrain).size
	elif _selected is KitLadder:
		size = (_selected as KitLadder).size
	elif _selected is KitVehicle:
		size = (_selected as KitVehicle).size
	elif _selected is KitDecal:
		var decal_size := (_selected as KitDecal).size
		size = Vector3(decal_size.x, decal_size.y, 0.2)
	elif _selected is KitParticles:
		size = Vector3(0.6, 0.6, 0.6)
	_gizmo.global_transform = Transform3D(
		_selected.global_transform.basis.orthonormalized().scaled(size * 1.04),
		_selected.global_position)


## places the transform gizmo on the selected piece and sizes it so it stays
## readable from any camera distance.
func _update_transform_gizmo() -> void:
	if _transform_gizmo == null:
		return
	if _selected == null or not is_instance_valid(_selected):
		_transform_gizmo.visible = false
		return
	var pos := _selected.global_position
	_gizmo_scale = clampf(_camera.global_position.distance_to(pos) * 0.06,
		0.35, 2.5)
	_transform_gizmo.visible = true
	_transform_gizmo.global_position = pos
	_transform_gizmo.scale = Vector3.ONE * _gizmo_scale


## the world axis of one gizmo handle.
func _gizmo_axis_vector(axis_index: int) -> Vector3:
	match axis_index:
		0:
			return Vector3.RIGHT
		1:
			return Vector3.UP
		2:
			return Vector3.BACK
	return Vector3.RIGHT


## two perpendicular vectors that span the rotation ring of an axis.
func _ring_plane(axis_index: int) -> Array:
	match axis_index:
		0:
			return [Vector3.UP, Vector3.BACK]
		1:
			return [Vector3.RIGHT, Vector3.BACK]
		2:
			return [Vector3.RIGHT, Vector3.UP]
	return [Vector3.RIGHT, Vector3.BACK]


## the shortest distance from a point to a segment in screen space.
func _screen_segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var length_sq := ab.length_squared()
	if length_sq <= 0.0001:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
	return point.distance_to(a + ab * t)


## finds which gizmo handle sits under a screen point, if any.
func _gizmo_hit(screen_pos: Vector2) -> Dictionary:
	if _transform_gizmo == null or not _transform_gizmo.visible:
		return {}
	if _selected == null or not is_instance_valid(_selected) or _camera == null:
		return {}
	var center := _selected.global_position
	if _camera.is_position_behind(center):
		return {}
	var center_px := _camera.unproject_position(center)
	if center_px.distance_to(screen_pos) <= 9.0:
		return {"mode": "scale", "axis": 0}
	var best_distance := 7.0
	var best: Dictionary = {}
	for axis_index in 3:
		var axis := _gizmo_axis_vector(axis_index)
		var start_px := _camera.unproject_position(
			center + axis * 0.15 * _gizmo_scale)
		var end_px := _camera.unproject_position(
			center + axis * 1.05 * _gizmo_scale)
		var distance := _screen_segment_distance(screen_pos, start_px, end_px)
		if distance < best_distance:
			best_distance = distance
			best = {"mode": "move", "axis": axis_index}
	for axis_index in 3:
		var plane: Array = _ring_plane(axis_index)
		var u := plane[0] as Vector3
		var v := plane[1] as Vector3
		var nearest := 1000.0
		for sample in 40:
			var angle := TAU * float(sample) / 40.0
			var point := center + (u * cos(angle) + v * sin(angle)) \
				* 1.12 * _gizmo_scale
			if _camera.is_position_behind(point):
				continue
			var px := _camera.unproject_position(point)
			nearest = minf(nearest, px.distance_to(screen_pos))
		if nearest < 6.0 and nearest < best_distance:
			best_distance = nearest
			best = {"mode": "rotate", "axis": axis_index}
	return best


## starts dragging one gizmo handle at a screen point.
func _begin_gizmo_drag(screen_pos: Vector2, hit: Dictionary) -> void:
	if _selected == null or not is_instance_valid(_selected):
		return
	if bool(_selected.get_meta("ws_locked", false)):
		_set_status("that piece is locked")
		return
	_gizmo_dragging = true
	_gizmo_mode = str(hit.get("mode", "move"))
	_gizmo_axis = int(hit.get("axis", 0))
	_drag_last_mouse = screen_pos
	_drag_start_position = _selected.global_position
	_drag_start_basis = _selected.global_transform.basis
	_drag_start_scale = _selected.scale
	_drag_angle = 0.0
	_drag_scale_factor = 1.0
	_drag_start_transforms.clear()
	for raw_node in _selection:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if bool(node.get_meta("ws_locked", false)):
			continue
		_drag_start_transforms.append({
			"node": node,
			"position": node.global_position,
			"global": node.global_transform,
			"scale": node.scale,
		})
	if _drag_start_transforms.is_empty():
		_gizmo_dragging = false
		return
	if _gizmo_mode == "move":
		var axis := _gizmo_axis_vector(_gizmo_axis)
		var a := _camera.unproject_position(_drag_start_position)
		var b := _camera.unproject_position(_drag_start_position + axis)
		var direction := b - a
		if direction.length_squared() > 0.001:
			_drag_axis_screen = direction.normalized()
			_drag_pixels_per_unit = maxf(direction.length(), 0.001)
		else:
			_drag_axis_screen = Vector2(1.0, 0.0)
			_drag_pixels_per_unit = 10.0
	_push_undo()


## moves, rotates or scales the selection as the mouse drags a handle.
func _drag_gizmo(screen_pos: Vector2) -> void:
	if not _gizmo_dragging or _selected == null \
			or not is_instance_valid(_selected):
		return
	var delta := screen_pos - _drag_last_mouse
	_drag_last_mouse = screen_pos
	if _gizmo_mode == "move":
		var amount := delta.dot(_drag_axis_screen) / _drag_pixels_per_unit
		var target := _drag_start_position + _gizmo_axis_vector(_gizmo_axis) * amount
		if _snap_enabled:
			target = target.snapped(Vector3.ONE * maxf(_snap_step, 0.01))
		var offset := target - _drag_start_position
		for raw_entry in _drag_start_transforms:
			var entry: Dictionary = raw_entry
			var node := entry.get("node") as Node3D
			if node == null or not is_instance_valid(node):
				continue
			node.global_position = (entry.get("position") as Vector3) + offset
	elif _gizmo_mode == "rotate":
		_drag_angle += (delta.x - delta.y * 0.5) * 0.012
		var axis := _gizmo_axis_vector(_gizmo_axis)
		var pivot := _drag_start_position
		var rotation := Basis(axis, _drag_angle)
		for raw_entry in _drag_start_transforms:
			var entry: Dictionary = raw_entry
			var node := entry.get("node") as Node3D
			if node == null or not is_instance_valid(node):
				continue
			var start_global: Transform3D = entry.get("global") as Transform3D
			var position: Vector3 = entry.get("position") as Vector3
			node.global_transform = Transform3D(
				rotation * start_global.basis,
				pivot + rotation * (position - pivot))
	elif _gizmo_mode == "scale":
		_drag_scale_factor = maxf(0.05,
			_drag_scale_factor + (delta.x - delta.y) * 0.01)
		for raw_entry in _drag_start_transforms:
			var entry: Dictionary = raw_entry
			var node := entry.get("node") as Node3D
			if node == null or not is_instance_valid(node):
				continue
			node.scale = (entry.get("scale") as Vector3) * _drag_scale_factor
	_mark_dirty()
	_update_selection_ui()
	_update_gizmo()
	_refresh_point_markers()


## finishes a gizmo drag.
func _end_gizmo_drag() -> void:
	if not _gizmo_dragging:
		return
	_gizmo_dragging = false
	_set_status("transform " + _gizmo_mode)
	_gizmo_mode = ""
	_update_selection_ui()


## marks the scene as changed since the last save.
func _mark_dirty() -> void:
	_dirty = true
	if _scene_label != null:
		_scene_label.text = _scene_path.get_file() + " *"
	if _cloud_timer != null:
		_cloud_timer.start()


## the name under which the map autosaves into the cloud folder.
func _cloud_map_name() -> String:
	var map_name := ""
	if _cloud_name_edit != null and not _cloud_name_edit.text.strip_edges().is_empty():
		map_name = _cloud_name_edit.text.strip_edges().validate_filename()
	elif not _cloud_name.is_empty():
		map_name = _cloud_name.validate_filename()
	if map_name.is_empty():
		map_name = "untitled"
	return map_name


## picks a default cloud map name that does not overwrite an existing one.
func _next_cloud_name() -> String:
	var base := "untitled"
	if not FileAccess.file_exists(CLOUD_DIR.path_join(base + ".tscn")):
		return base
	var index := 2
	while FileAccess.file_exists(CLOUD_DIR.path_join("%s %d.tscn" % [base, index])):
		index += 1
	return "%s %d" % [base, index]


func _on_cloud_name_changed(_text: String) -> void:
	if _world == null:
		return
	_mark_dirty()


## removes the previous cloud copy after a successful save under another path.
func _drop_old_cloud_copy(old_path: String, new_path: String) -> void:
	if old_path.is_empty() or old_path == new_path:
		return
	if not old_path.begins_with(CLOUD_DIR):
		return
	var abs_old := ProjectSettings.globalize_path(old_path)
	if FileAccess.file_exists(abs_old):
		DirAccess.remove_absolute(abs_old)


func _on_cloud_timer_timeout() -> void:
	_autosave_cloud()


## writes the edited map into user://windshear_cloud_maps under the map name.
func _autosave_cloud(force: bool = false) -> bool:
	if _world == null or not is_instance_valid(_world):
		return false
	if not force and not _dirty:
		return false
	var map_name := _cloud_map_name()
	var path := CLOUD_DIR.path_join(map_name + ".tscn")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CLOUD_DIR))
	var packed := PackedScene.new()
	if packed.pack(_world) != OK:
		return false
	var old_cloud := _cloud_saved_path
	if old_cloud.is_empty() and _scene_path.begins_with(CLOUD_DIR):
		old_cloud = _scene_path
	if ResourceSaver.save(packed, path) != OK:
		_set_status("could not autosave " + map_name)
		return false
	_drop_old_cloud_copy(old_cloud, path)
	_cloud_saved_path = path
	_cloud_name = map_name
	_scene_path = path
	_dirty = false
	if _cloud_timer != null:
		_cloud_timer.stop()
	_update_selection_ui()
	_set_status("autosaved " + map_name)
	return true


func _exit_tree() -> void:
	if _dirty:
		_autosave_cloud()


func _go_home() -> void:
	_autosave_cloud()
	StudioWidgets.skip_next_splash()
	get_tree().change_scene_to_file("res://studio/map_home.tscn")


## the step a nudge moves by, in metres.
func _snap_amount() -> float:
	if _snap_enabled:
		return maxf(_snap_step, 0.01)
	return FIELD_STEP


## records the current world on the undo stack. call before a mutation.
func _push_undo() -> void:
	var entry := _snapshot_entry()
	if entry.is_empty():
		return
	_undo_stack.append(entry)
	while _undo_stack.size() > UNDO_LIMIT:
		_undo_stack.pop_front()
	_redo_stack.clear()


## the current world and selection as an undo entry.
func _snapshot_entry() -> Dictionary:
	if _world == null or not is_instance_valid(_world):
		return {}
	var packed := PackedScene.new()
	if packed.pack(_world) != OK:
		return {}
	var selected_path := ""
	if _selected != null and is_instance_valid(_selected) \
			and _world.is_ancestor_of(_selected):
		selected_path = str(_world.get_path_to(_selected))
	return {"scene": packed, "selected": selected_path}


## undoes the last edit, if there is one.
func _undo() -> void:
	if _undo_stack.is_empty():
		_set_status("nothing to undo")
		return
	var current := _snapshot_entry()
	var entry: Dictionary = _undo_stack.pop_back()
	if not current.is_empty():
		_redo_stack.append(current)
		while _redo_stack.size() > UNDO_LIMIT:
			_redo_stack.pop_front()
	if _restore_entry(entry):
		_mark_dirty()
		_set_status("undo")
	else:
		_undo_stack.append(entry)
		_set_status("could not undo")


## redoes the last undone edit, if there is one.
func _redo() -> void:
	if _redo_stack.is_empty():
		_set_status("nothing to redo")
		return
	var current := _snapshot_entry()
	var entry: Dictionary = _redo_stack.pop_back()
	if not current.is_empty():
		_undo_stack.append(current)
		while _undo_stack.size() > UNDO_LIMIT:
			_undo_stack.pop_front()
	if _restore_entry(entry):
		_mark_dirty()
		_set_status("redo")
	else:
		_redo_stack.append(entry)
		_set_status("could not redo")


## puts a snapshot back on screen and restores its selection.
func _restore_entry(entry: Dictionary) -> bool:
	var packed: PackedScene = entry.get("scene") as PackedScene
	if packed == null:
		return false
	var replacement := packed.instantiate() as Node3D
	if replacement == null:
		return false
	if _world != null:
		if _world.get_parent() != null:
			_world.get_parent().remove_child(_world)
		_world.queue_free()
		_world = null
	_selected = null
	_world = replacement
	_subviewport.add_child(_world)
	_adopt_editor_sky_environment()
	var selected_path := str(entry.get("selected", ""))
	var restored: Node3D = null
	if not selected_path.is_empty():
		restored = _world.get_node_or_null(selected_path) as Node3D
	_select(restored)
	_sync_scene_meta()
	_sync_script_editor()
	return true


## moves every unlocked selected piece by one grid step along a world axis.
func _nudge(direction: Vector3) -> void:
	if _selected == null or not is_instance_valid(_selected):
		return
	var source: Array = _selection if not _selection.is_empty() else [_selected]
	var targets: Array = []
	for raw_node in source:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if bool(node.get_meta("ws_locked", false)):
			continue
		targets.append(node)
	if targets.is_empty():
		_set_status("that piece is locked")
		return
	var anchor := targets[0] as Node3D
	if targets.has(_selected):
		anchor = _selected
	var moved := anchor.global_position + direction * _snap_amount()
	if _snap_enabled:
		var step := Vector3.ONE * maxf(_snap_step, 0.01)
		moved = moved.snapped(step)
	var delta := moved - anchor.global_position
	_push_undo()
	for raw_node in targets:
		var node := raw_node as Node3D
		if node == anchor:
			node.global_position = moved
		else:
			node.global_position += delta
	_mark_dirty()
	_update_selection_ui()
	_update_gizmo()
	_refresh_point_markers()
	if targets.size() == 1:
		_set_status("moved " + str(anchor.name) + " to " + str(moved))
	else:
		_set_status("moved %d pieces" % targets.size())


## puts the editor camera in front of the selected piece.
func _focus_selected() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	_focus_point(_selected.global_position, _piece_radius(_selected))
	_set_status("focused " + str(_selected.name))


## the rough radius of a piece, for framing the camera.
func _piece_radius(piece: Node3D) -> float:
	if piece is KitBlock:
		return (piece as KitBlock).size.length() * 0.5
	if piece is KitProp:
		return (piece as KitProp).collision_size.length() * 0.5
	if piece is KitTerrain:
		return (piece as KitTerrain).size.length() * 0.5
	if piece is KitDecal:
		return (piece as KitDecal).size.length() * 0.5
	if piece is KitLadder:
		return (piece as KitLadder).size.length() * 0.5
	if piece is KitVehicle:
		return (piece as KitVehicle).size.length() * 0.5
	return 1.0


## points the current camera direction at a sphere around a target.
func _focus_point(target: Vector3, radius: float) -> void:
	if _camera == null:
		return
	var forward := -_camera.global_transform.basis.z
	var distance := clampf(radius * 2.5, 3.0, 120.0)
	_camera.global_position = target - forward * distance


## selects every top-level piece in the room.
func _select_all_pieces() -> void:
	if _world == null:
		return
	var picked: Array = []
	for child in _world.get_children():
		if child is Node3D:
			picked.append(child)
	_set_selection(picked)
	if picked.is_empty():
		_set_status("the room is empty")
	else:
		_set_status("selected all %d pieces" % picked.size())


## frames every piece in the room.
func _frame_all() -> void:
	if _world == null or _camera == null:
		return
	var has_any := false
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	for child in _world.get_children():
		if not (child is Node3D):
			continue
		var piece := child as Node3D
		var center := piece.global_position
		var half := Vector3.ZERO
		if piece is KitBlock:
			half = (piece as KitBlock).size * 0.5
		elif piece is KitProp:
			half = (piece as KitProp).collision_size * 0.5
		elif piece is KitTerrain:
			half = (piece as KitTerrain).size * 0.5
		elif piece is KitDecal:
			var decal_half := (piece as KitDecal).size * 0.5
			half = Vector3(decal_half.x, decal_half.y, 0.1)
		elif piece is KitLadder:
			half = (piece as KitLadder).size * 0.5
		elif piece is KitVehicle:
			half = (piece as KitVehicle).size * 0.5
		var piece_low := center - half
		var piece_high := center + half
		if not has_any:
			has_any = true
			low = piece_low
			high = piece_high
		else:
			low = Vector3(minf(low.x, piece_low.x), minf(low.y, piece_low.y),
				minf(low.z, piece_low.z))
			high = Vector3(maxf(high.x, piece_high.x), maxf(high.y, piece_high.y),
				maxf(high.z, piece_high.z))
	if not has_any:
		_set_status("the room is empty")
		return
	var center := (low + high) * 0.5
	_focus_point(center, (high - low).length() * 0.5)
	_set_status("framed the room")


## a fresh node name inside the edited scene.
func _unique_name(prefix: String) -> String:
	if _world == null:
		return prefix
	_counter += 1
	var candidate := "%s_%03d" % [prefix, _counter]
	while _world.get_node_or_null(candidate) != null:
		_counter += 1
		candidate = "%s_%03d" % [prefix, _counter]
	return candidate


## copies a file into a project folder and returns its res:// path.
func _copy_into_dir(source: String, target_dir: String) -> String:
	return _copy_relative(source, target_dir, source.get_file())


## turns a relative path from a model file into one that stays inside the
## target folder. a path that tries to climb out is flattened to its file name.
func _safe_relative(rel: String) -> String:
	var clean := rel.replace("\\", "/")
	if clean.is_absolute_path() or clean.contains(":"):
		return clean.get_file()
	clean = clean.simplify_path()
	while clean.begins_with("../"):
		clean = clean.substr(3)
	if clean == "." or clean == ".." or clean.is_empty():
		return ""
	if clean.begins_with("/"):
		return clean.get_file()
	return clean


## copies a source file to `target_dir/rel`, making the folders along the way.
##
## returns the res:// path of the copy, or an empty string when the copy fails.
func _copy_relative(source: String, target_dir: String, rel: String) -> String:
	var clean := _safe_relative(rel)
	if clean.is_empty():
		return ""
	var target := target_dir.path_join(clean)
	var abs_source := ProjectSettings.globalize_path(source)
	var abs_target := ProjectSettings.globalize_path(target)
	if abs_source == abs_target:
		return target
	if not FileAccess.file_exists(abs_source):
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
	if FileAccess.file_exists(abs_target):
		DirAccess.remove_absolute(abs_target)
	var err := DirAccess.copy_absolute(abs_source, abs_target)
	if err != OK:
		return ""
	return target


## writes the current transform and piece property fields onto the selected
## piece.
func _current_recolor() -> Color:
	if _selected == null:
		return Color.WHITE
	if _selected is KitBlock:
		var block := _selected as KitBlock
		return block.material_color if block.custom_material else block.texture_tint
	if _selected is KitProp:
		return (_selected as KitProp).texture_tint
	if _selected is KitTerrain:
		return (_selected as KitTerrain).texture_tint
	if _selected is KitDecal:
		return (_selected as KitDecal).texture_tint
	if _selected is KitParticles:
		return (_selected as KitParticles).color
	if _selected is KitVehicle:
		return (_selected as KitVehicle).color
	if _selected is KitSkyActor:
		return (_selected as KitSkyActor).color
	return Color.WHITE


## true when a piece has a tint or material colour the recolor field edits.
func _can_recolor(piece: Node3D) -> bool:
	return piece is KitBlock or piece is KitProp or piece is KitTerrain \
		or piece is KitDecal or piece is KitParticles or piece is KitVehicle \
		or piece is KitSkyActor


## writes one colour onto any recolorable piece.
func _apply_recolor_to(piece: Node3D, color: Color) -> void:
	if piece == null or not is_instance_valid(piece):
		return
	if piece is KitBlock:
		var block := piece as KitBlock
		block.texture_tint = color
		if block.custom_material:
			block.material_color = color
	elif piece is KitProp:
		(piece as KitProp).texture_tint = color
	elif piece is KitTerrain:
		(piece as KitTerrain).texture_tint = color
	elif piece is KitDecal:
		(piece as KitDecal).texture_tint = color
	elif piece is KitParticles:
		(piece as KitParticles).color = color
	elif piece is KitVehicle:
		(piece as KitVehicle).color = color
	elif piece is KitSkyActor:
		(piece as KitSkyActor).color = color


func _apply_recolor(color: Color) -> void:
	if _selected != null:
		_apply_recolor_to(_selected, color)


## the editable size of a piece, or zero when it has no size fields.
func _piece_size(piece: Node3D) -> Vector3:
	if piece == null or not is_instance_valid(piece):
		return Vector3.ZERO
	if piece is KitBlock:
		return (piece as KitBlock).size
	if piece is KitProp:
		return (piece as KitProp).collision_size
	if piece is KitTerrain:
		return (piece as KitTerrain).size
	if piece is KitLadder:
		return (piece as KitLadder).size
	if piece is KitVehicle:
		return (piece as KitVehicle).size
	if piece is KitDecal:
		var decal_size := (piece as KitDecal).size
		return Vector3(decal_size.x, decal_size.y, 0.0)
	return Vector3.ZERO


## multiplies a piece's size fields by a scale ratio, keeping valid minimums.
func _scale_piece_size(piece: Node3D, ratio: Vector3) -> void:
	if piece == null or not is_instance_valid(piece):
		return
	if ratio.is_equal_approx(Vector3.ONE):
		return
	if piece is KitBlock:
		var block := piece as KitBlock
		block.size = Vector3(
			maxf(block.size.x * ratio.x, 0.05),
			maxf(block.size.y * ratio.y, 0.05),
			maxf(block.size.z * ratio.z, 0.05))
	elif piece is KitProp:
		var prop := piece as KitProp
		prop.collision_size = Vector3(
			maxf(prop.collision_size.x * ratio.x, 0.05),
			maxf(prop.collision_size.y * ratio.y, 0.05),
			maxf(prop.collision_size.z * ratio.z, 0.05))
	elif piece is KitTerrain:
		var terrain := piece as KitTerrain
		terrain.size = Vector3(
			maxf(terrain.size.x * ratio.x, 0.5),
			maxf(terrain.size.y * ratio.y, 0.1),
			maxf(terrain.size.z * ratio.z, 0.5))
	elif piece is KitLadder:
		var ladder := piece as KitLadder
		ladder.size = Vector3(
			maxf(ladder.size.x * ratio.x, 0.2),
			maxf(ladder.size.y * ratio.y, 0.5),
			maxf(ladder.size.z * ratio.z, 0.05))
	elif piece is KitVehicle:
		var vehicle := piece as KitVehicle
		vehicle.size = Vector3(
			maxf(vehicle.size.x * ratio.x, 0.2),
			maxf(vehicle.size.y * ratio.y, 0.2),
			maxf(vehicle.size.z * ratio.z, 0.2))
	elif piece is KitDecal:
		var decal := piece as KitDecal
		decal.size = Vector2(
			maxf(decal.size.x * ratio.x, 0.05),
			maxf(decal.size.y * ratio.y, 0.05))


## carries one piece's position, rotation and size edit to the rest of a
## multi-selection around the active piece's old pivot.
func _apply_multi_transform(old_pivot: Vector3, new_pivot: Vector3,
		delta_rot: Basis, old_size: Vector3, new_size: Vector3) -> void:
	if _world == null or _selection.size() <= 1:
		return
	var ratio := Vector3.ONE
	for axis in 3:
		if absf(old_size[axis]) > 0.0001:
			ratio[axis] = new_size[axis] / old_size[axis]
	for raw_node in _selection:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node) or node == _selected:
			continue
		if bool(node.get_meta("ws_locked", false)):
			continue
		if not _world.is_ancestor_of(node):
			continue
		var old_global := node.global_transform
		var offset := old_global.origin - old_pivot
		node.global_transform = Transform3D(
			delta_rot * old_global.basis,
			new_pivot + delta_rot * offset)
		_scale_piece_size(node, ratio)


func _apply_transform() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	if bool(_selected.get_meta("ws_locked", false)):
		_set_status("that piece is locked")
		return
	var old_pivot := _selected.global_position
	var old_rotation := _selected.rotation_degrees
	var old_size := _piece_size(_selected)
	var current_color := _current_recolor()
	var generic_color := _parse_color_edit(_piece_recolor_edit, current_color)
	var recolor_changed := not generic_color.is_equal_approx(current_color)
	_push_undo()
	var pos := Vector3(
		_parse_edit(_transform_edits.get("pos_x") as LineEdit, 0.0),
		_parse_edit(_transform_edits.get("pos_y") as LineEdit, 0.0),
		_parse_edit(_transform_edits.get("pos_z") as LineEdit, 0.0))
	var target_rotation := Vector3(
		_parse_edit(_rot_edits.get("rot_x") as LineEdit, 0.0),
		_parse_edit(_rot_edits.get("rot_y") as LineEdit, 0.0),
		_parse_edit(_rot_edits.get("rot_z") as LineEdit, 0.0))
	_selected.global_position = pos
	_selected.rotation_degrees = target_rotation
	if _selected is KitPoint or _selected is KitParticles \
			or _selected is KitVehicle or _selected is KitSkyActor:
		_selected.set("trigger_target", _piece_trigger_target_edit.text.strip_edges())
		_selected.set("trigger_action", TRIGGER_ACTIONS[
			clampi(_piece_trigger_action_opt.selected, 0, TRIGGER_ACTIONS.size() - 1)])
		_selected.set("trigger_value", _piece_trigger_value_edit.text.strip_edges())
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		block.set("shape", _piece_shape_opt.selected)
		block.set("palette", _piece_palette_opt.selected)
		block.ramp_rise = maxf(_parse_edit(_piece_ramp_edit, 0.0), 0.0)
		block.steps = clampi(int(round(_parse_edit(_piece_steps_edit, 6.0))), 2, 48)
		block.custom_material = _piece_mat_enable_btn.button_pressed
		block.material_color = _parse_color_edit(_piece_mat_color_edit, block.material_color)
		block.material_roughness = _parse_edit(_piece_mat_rough_edit, 0.75)
		block.material_metallic = _parse_edit(_piece_mat_metal_edit, 0.0)
		block.material_emission = _parse_color_edit(_piece_mat_emit_edit,
			block.material_emission)
		block.material_emission_energy = _parse_edit(_piece_mat_emit_energy_edit, 1.0)
		block.material_uv_scale = Vector2(
			_parse_edit(_piece_uvsx_edit, 1.0), _parse_edit(_piece_uvsy_edit, 1.0))
		block.material_uv_offset = Vector2(
			_parse_edit(_piece_uvox_edit, 0.0), _parse_edit(_piece_uvoy_edit, 0.0))
		block.material_uv_rotation = _parse_edit(_piece_uvrot_edit, 0.0)
		block.material_triplanar = _piece_triplanar_btn.button_pressed
		block.solid = _piece_solid_btn.button_pressed
		block.texture_tiling = maxf(_parse_edit(_piece_tile_edit, 0.5), 0.01)
		block.texture_tint = _parse_color_edit(_piece_tint_edit, block.texture_tint)
		block.texture_resolution = clampi(
			int(round(_parse_edit(_piece_resolution_edit, 0.0))), 0, 4096)
		block.size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 1.0), 0.05))
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		prop.model_scale = Vector3.ONE * maxf(
			_parse_edit(_piece_scale_edit, 1.0), 0.01)
		prop.visible_model = _piece_visible_btn.button_pressed
		prop.solid = _piece_solid_btn.button_pressed
		prop.rigid = _piece_rigid_btn.button_pressed
		prop.mass = maxf(_parse_edit(_piece_mass_edit, 5.0), 0.01)
		prop.texture_tiling = maxf(_parse_edit(_piece_tile_edit, 0.5), 0.01)
		prop.texture_tint = _parse_color_edit(_piece_tint_edit, prop.texture_tint)
		prop.texture_resolution = clampi(
			int(round(_parse_edit(_piece_resolution_edit, 0.0))), 0, 4096)
		prop.collision_size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 1.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 1.0), 0.05))
	elif _selected is KitTerrain:
		var terrain: KitTerrain = _selected as KitTerrain
		terrain.texture_tiling = maxf(_parse_edit(_piece_tile_edit, 0.5), 0.01)
		terrain.texture_tint = _parse_color_edit(_piece_tint_edit, terrain.texture_tint)
		terrain.texture_resolution = clampi(
			int(round(_parse_edit(_piece_resolution_edit, 0.0))), 0, 4096)
		terrain.size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 16.0), 0.5),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 4.0), 0.1),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 16.0), 0.5))
	elif _selected is KitDecal:
		var decal: KitDecal = _selected as KitDecal
		decal.size = Vector2(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 2.0), 0.05),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 2.0), 0.05))
		decal.texture_tiling = maxf(_parse_edit(_piece_tile_edit, 1.0), 0.01)
		decal.texture_tint = _parse_color_edit(_piece_tint_edit, decal.texture_tint)
		decal.texture_resolution = clampi(
			int(round(_parse_edit(_piece_resolution_edit, 0.0))), 0, 4096)
		decal.opacity = clampf(_parse_edit(_piece_decal_opacity_edit, 1.0), 0.0, 1.0)
	elif _selected is KitSkyActor:
		var actor: KitSkyActor = _selected as KitSkyActor
		actor.begin_edit()
		actor.kind = clampi(_piece_actor_kind_opt.selected, 0,
			KitSkyActor.Kind.size() - 1)
		actor.travel = _parse_edit(_piece_actor_travel_edit, 90.0)
		actor.travel_duration = _parse_edit(_piece_actor_duration_edit, 4.5)
		actor.interval = _parse_edit(_piece_actor_interval_edit, 3.0)
		actor.arc_height = _parse_edit(_piece_actor_arc_edit, 0.0)
		actor.playing = _piece_actor_play_btn.button_pressed
		actor.color = _parse_color_edit(_piece_actor_color_edit, actor.color)
		actor.swing_enabled = _piece_actor_swing_btn.button_pressed
		actor.swing_height = _parse_edit(_piece_actor_swing_height_edit, 2.0)
		actor.swing_width = _parse_edit(_piece_actor_swing_width_edit, 1.0)
		actor.swing_speed = _parse_edit(_piece_actor_swing_speed_edit, 1.5)
		actor.sound_path = _piece_actor_sound_edit.text.strip_edges()
		actor.sound_volume_db = _parse_edit(_piece_actor_volume_edit, -8.0)
		actor.sound_pitch = _parse_edit(_piece_actor_pitch_edit, 1.0)
		actor.sound_loop = _piece_actor_loop_btn.button_pressed
		actor.afterburner_enabled = _piece_actor_ab_btn.button_pressed
		actor.afterburner_texture_path = _piece_actor_ab_tex_edit.text.strip_edges()
		actor.afterburner_color = _parse_color_edit(
			_piece_actor_ab_color_edit, actor.afterburner_color)
		actor.afterburner_amount = int(round(
			_parse_edit(_piece_actor_ab_amount_edit, 48.0)))
		actor.afterburner_lifetime = _parse_edit(_piece_actor_ab_life_edit, 0.55)
		actor.afterburner_speed = _parse_edit(_piece_actor_ab_speed_edit, 8.0)
		actor.afterburner_size = _parse_edit(_piece_actor_ab_size_edit, 0.55)
		actor.afterburner_spread = _parse_edit(_piece_actor_ab_spread_edit, 12.0)
		actor.afterburner_radius = _parse_edit(_piece_actor_ab_radius_edit, 0.12)
		actor.afterburner_offset = _parse_triple(_piece_actor_ab_offset_edits,
			"aboff", actor.afterburner_offset)
		actor.afterburner_gravity = _parse_triple(_piece_actor_ab_gravity_edits,
			"abgrav", actor.afterburner_gravity)
		actor.model_scale = _parse_edit(_piece_actor_mscale_edit, 1.0)
		actor.model_rotation_degrees = _parse_triple(_piece_actor_mrot_edits,
			"mrot", actor.model_rotation_degrees)
		actor.model_path = _piece_actor_model_edit.text.strip_edges()
		actor.orbit_radius = _parse_edit(_piece_actor_orbit_radius_edit, 18.0)
		actor.orbit_height = _parse_edit(_piece_actor_orbit_height_edit, 0.0)
		actor.orbit_speed = _parse_edit(_piece_actor_orbit_speed_edit, 45.0)
		actor.fire_mode = clampi(_piece_actor_fire_mode_opt.selected, 0,
			KitSkyActor.FireMode.size() - 1)
		actor.rate_of_fire = _parse_edit(_piece_actor_rof_edit, 8.0)
		actor.burst_count = int(round(_parse_edit(_piece_actor_burst_edit, 6.0)))
		actor.burst_pause = _parse_edit(_piece_actor_burst_pause_edit, 2.0)
		actor.gunfire_range = _parse_edit(_piece_actor_gun_range_edit, 90.0)
		actor.tracer_speed = _parse_edit(_piece_actor_tracer_speed_edit, 60.0)
		actor.tracer_length = _parse_edit(_piece_actor_tracer_length_edit, 3.0)
		actor.tracer_width = _parse_edit(_piece_actor_tracer_width_edit, 0.08)
		actor.tracer_spread = _parse_edit(_piece_actor_tracer_spread_edit, 2.0)
		actor.tracer_color = _parse_color_edit(_piece_actor_tracer_color_edit,
			actor.tracer_color)
		actor.tracer_texture_path = _piece_actor_tracer_tex_edit.text.strip_edges()
		actor.muzzle_flash_enabled = _piece_actor_muzzle_btn.button_pressed
		actor.blast_texture_path = _piece_actor_blast_tex_edit.text.strip_edges()
		actor.blast_color = _parse_color_edit(_piece_actor_blast_color_edit,
			actor.blast_color)
		actor.blast_amount = int(round(_parse_edit(_piece_actor_blast_amount_edit, 42.0)))
		actor.blast_lifetime = _parse_edit(_piece_actor_blast_life_edit, 0.9)
		actor.blast_speed = _parse_edit(_piece_actor_blast_speed_edit, 6.0)
		actor.blast_size = _parse_edit(_piece_actor_blast_size_edit, 1.4)
		actor.blast_spread = _parse_edit(_piece_actor_blast_spread_edit, 180.0)
		actor.blast_radius = _parse_edit(_piece_actor_blast_radius_edit, 0.25)
		actor.blast_gravity = _parse_triple(_piece_actor_blast_gravity_edits,
			"bgrav", actor.blast_gravity)
		actor.end_edit()
	elif _selected is KitSky:
		var sky: KitSky = _selected as KitSky
		if _sky_mode_opt != null:
			sky.set("mode", _sky_mode_opt.selected)
		sky.sky_top_color = _parse_color_edit(_piece_sky_top_edit, sky.sky_top_color)
		sky.sky_horizon_color = _parse_color_edit(_piece_sky_horizon_edit,
			sky.sky_horizon_color)
		sky.ground_bottom_color = _parse_color_edit(_piece_sky_ground_edit,
			sky.ground_bottom_color)
		sky.sky_energy = maxf(_parse_edit(_piece_sky_energy_edit, 1.0), 0.0)
		sky.ambient_energy = maxf(_parse_edit(_piece_sky_ambient_edit, 0.35), 0.0)
		sky.fog_density = maxf(_parse_edit(_piece_sky_fog_edit, 0.0), 0.0)
	elif _selected is KitLadder:
		var ladder: KitLadder = _selected as KitLadder
		ladder.climb_speed = maxf(_parse_edit(_piece_climb_edit, 4.0), 0.5)
		ladder.model_scale = Vector3.ONE * maxf(
			_parse_edit(_piece_ladder_scale_edit, 1.0), 0.01)
		ladder.size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 1.2), 0.2),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 4.0), 0.5),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 0.3), 0.05))
	elif _selected is KitVehicle:
		var vehicle: KitVehicle = _selected as KitVehicle
		vehicle.drive_speed = maxf(
			_parse_edit(_piece_vehicle_speed_edit, 4.0), 0.0)
		vehicle.travel_distance = maxf(
			_parse_edit(_piece_vehicle_travel_edit, 6.0), 0.0)
		vehicle.model_scale = Vector3.ONE * maxf(
			_parse_edit(_piece_vehicle_scale_edit, 1.0), 0.01)
		vehicle.size = Vector3(
			maxf(_parse_edit(_transform_edits.get("size_x") as LineEdit, 2.0), 0.2),
			maxf(_parse_edit(_transform_edits.get("size_y") as LineEdit, 1.0), 0.2),
			maxf(_parse_edit(_transform_edits.get("size_z") as LineEdit, 4.0), 0.2))
	elif _selected is KitParticles:
		var particles: KitParticles = _selected as KitParticles
		particles.set("effect", _piece_effect_opt.selected)
		particles.amount = maxi(int(round(_parse_edit(_piece_amount_edit, 24.0))), 1)
		particles.lifetime = maxf(_parse_edit(_piece_life_edit, 1.4), 0.05)
		particles.speed = maxf(_parse_edit(_piece_speed_edit, 0.6), 0.0)
		particles.size = maxf(_parse_edit(_piece_psize_edit, 0.12), 0.005)
		particles.emission_radius = maxf(_parse_edit(_piece_radius_edit, 0.3), 0.0)
		particles.color = _parse_color_edit(_piece_color_edit, particles.color)
		particles.gravity = Vector3(
			_parse_edit(_piece_gravity_edits[0] as LineEdit, 0.0),
			_parse_edit(_piece_gravity_edits[1] as LineEdit, -0.4),
			_parse_edit(_piece_gravity_edits[2] as LineEdit, 0.0))
		particles.emitting = _piece_emit_btn.button_pressed
		particles.texture_resolution = clampi(
			int(round(_parse_edit(_piece_particle_texres_edit, 0.0))), 0, 4096)
		particles.texture_path = _piece_particle_texture_edit.text.strip_edges()
	elif _selected is KitPoint:
		var point: KitPoint = _selected as KitPoint
		point.set("kind", _piece_kind_opt.selected)
		point.point_id = _piece_id_edit.text.strip_edges()
		point.section_id = _piece_section_edit.text.strip_edges()
		point.note = _piece_note_edit.text
		var allowed: Array = POINT_KIND_PROPERTIES.get(_piece_kind_opt.selected, [])
		for raw_name in allowed:
			_apply_point_field(point, str(raw_name))
		if int(point.kind) == int(KitPoint.Kind.CUSTOM):
			# only read the rows when they mirror this point; otherwise refill
			# them from the bag the point already carries, so flipping away to
			# another kind and back never wipes what was typed.
			if _custom_rows_owner != point:
				_rebuild_custom_property_rows(point.custom_data, point)
			point.custom_data = _collect_custom_data()
	elif _selected is KitBehavior:
		var behavior: KitBehavior = _selected as KitBehavior
		behavior.enabled = _piece_behavior_enabled_btn.button_pressed
		behavior.event = clampi(_piece_behavior_event_opt.selected, 0,
			KitBehavior.Event.size() - 1)
		behavior.interval = _parse_edit(_piece_behavior_interval_edit, 2.0)
		behavior.signal_in = _piece_behavior_signal_in_edit.text.strip_edges()
		behavior.signal_out = _piece_behavior_signal_out_edit.text.strip_edges()
		behavior.action = clampi(_piece_behavior_action_opt.selected, 0,
			KitBehavior.Action.size() - 1)
		behavior.target = _piece_behavior_target_edit.text.strip_edges()
		behavior.move_to = _parse_triple(_piece_behavior_move_edits, "bmove",
			behavior.move_to)
		behavior.speed = _parse_edit(_piece_behavior_speed_edit, 1.0)
		behavior.touch_size = _parse_edit(_piece_behavior_touch_edit, 2.0)
		behavior.condition_var = _piece_behavior_cond_var_edit.text.strip_edges()
		behavior.condition_op = clampi(_piece_behavior_cond_op_opt.selected, 0,
			KitBehavior.Op.size() - 1)
		behavior.condition_value = _piece_behavior_cond_value_edit.text.strip_edges()
		behavior.set_var_name = _piece_behavior_set_var_edit.text.strip_edges()
		behavior.set_var_value = _piece_behavior_set_value_edit.text.strip_edges()
		behavior.save_file = _piece_behavior_save_file_edit.text.strip_edges()
	elif _selected is KitFX:
		var fx: KitFX = _selected as KitFX
		fx.target_name = _piece_fx_target_edit.text.strip_edges()
		fx.shape = clampi(_piece_fx_shape_opt.selected, 0, KitFX.Shape.size() - 1)
		fx.shape_size = _parse_triple(_piece_fx_shape_size_edits, "fxsize",
			fx.shape_size)
		fx.shape_color = _parse_color_edit(_piece_fx_shape_color_edit, fx.shape_color)
		fx.glow_enabled = _piece_fx_glow_btn.button_pressed
		fx.glow_color = _parse_color_edit(_piece_fx_glow_color_edit, fx.glow_color)
		fx.glow_energy = _parse_edit(_piece_fx_glow_energy_edit, 1.0)
		fx.glow_pulse = _piece_fx_glow_pulse_btn.button_pressed
		fx.glow_pulse_speed = _parse_edit(_piece_fx_glow_pulse_speed_edit, 1.0)
		fx.glow_pulse_min = _parse_edit(_piece_fx_glow_pulse_min_edit, 0.4)
		fx.glow_pulse_max = _parse_edit(_piece_fx_glow_pulse_max_edit, 1.0)
		fx.tint_enabled = _piece_fx_tint_btn.button_pressed
		fx.tint_color = _parse_color_edit(_piece_fx_tint_color_edit, fx.tint_color)
		fx.fade_enabled = _piece_fx_fade_btn.button_pressed
		fx.fade_alpha = _parse_edit(_piece_fx_fade_alpha_edit, 1.0)
		fx.fade_pulse = _piece_fx_fade_pulse_btn.button_pressed
		fx.fade_pulse_speed = _parse_edit(_piece_fx_fade_pulse_speed_edit, 1.0)
		fx.fade_pulse_min = _parse_edit(_piece_fx_fade_pulse_min_edit, 0.3)
		fx.fade_pulse_max = _parse_edit(_piece_fx_fade_pulse_max_edit, 1.0)
		fx.bob_enabled = _piece_fx_bob_btn.button_pressed
		fx.bob_height = _parse_edit(_piece_fx_bob_height_edit, 1.0)
		fx.bob_width = _parse_edit(_piece_fx_bob_width_edit, 0.5)
		fx.bob_speed = _parse_edit(_piece_fx_bob_speed_edit, 1.5)
		fx.bob_phase = _parse_edit(_piece_fx_bob_phase_edit, 0.0)
		fx.spin_enabled = _piece_fx_spin_btn.button_pressed
		fx.spin_speed = _parse_edit(_piece_fx_spin_speed_edit, 45.0)
		fx.spin_axis = clampi(_piece_fx_spin_axis_opt.selected, 0,
			KitFX.SpinAxis.size() - 1)
		fx.scale_pulse_enabled = _piece_fx_scale_btn.button_pressed
		fx.scale_pulse_amount = _parse_edit(_piece_fx_scale_amount_edit, 0.15)
		fx.scale_pulse_speed = _parse_edit(_piece_fx_scale_speed_edit, 2.0)
	elif _selected is KitUIElement:
		var ui: KitUIElement = _selected as KitUIElement
		ui.kind = clampi(_piece_ui_kind_opt.selected, 0, KitUIElement.Kind.size() - 1)
		ui.text = _piece_ui_text_edit.text
		ui.follow_var = _piece_ui_follow_var_edit.text.strip_edges()
		ui.texture_path = _piece_ui_texture_edit.text.strip_edges()
		ui.rect_x = clampf(_parse_edit(_piece_ui_rect_x_edit, 0.05), 0.0, 1.0)
		ui.rect_y = clampf(_parse_edit(_piece_ui_rect_y_edit, 0.05), 0.0, 1.0)
		ui.rect_w = clampf(_parse_edit(_piece_ui_rect_w_edit, 0.3), 0.01, 1.0)
		ui.rect_h = clampf(_parse_edit(_piece_ui_rect_h_edit, 0.08), 0.01, 1.0)
		ui.color = _parse_color_edit(_piece_ui_color_edit, ui.color)
		ui.font_size = clampi(int(round(_parse_edit(_piece_ui_font_size_edit, 12.0))), 4, 96)
		ui.align = clampi(_piece_ui_align_opt.selected, 0, KitUIElement.Align.size() - 1)
		ui.signal_out = _piece_ui_signal_edit.text.strip_edges()
		ui.visible_on_start = _piece_ui_visible_btn.button_pressed
		ui.show_when_var = _piece_ui_show_var_edit.text.strip_edges()
	elif _selected is KitSequence:
		var sequence: KitSequence = _selected as KitSequence
		sequence.timeline = _piece_sequence_timeline.text
		sequence.trigger = clampi(_piece_sequence_trigger_opt.selected, 0,
			KitSequence.Trigger.size() - 1)
		sequence.signal_in = _piece_sequence_signal_edit.text.strip_edges()
		sequence.touch_size = _parse_edit(_piece_sequence_touch_edit, 2.0)
		sequence.loop = _piece_sequence_loop_btn.button_pressed
	elif _selected is KitNPC:
		var npc: KitNPC = _selected as KitNPC
		npc.mode = clampi(_piece_npc_mode_opt.selected, 0, KitNPC.Mode.size() - 1)
		npc.speed = _parse_edit(_piece_npc_speed_edit, 3.0)
		npc.rotate_to_face = _piece_npc_face_btn.button_pressed
		npc.patrol_from = _parse_triple(_piece_npc_patrol_from_edits, "npca",
			npc.patrol_from)
		npc.patrol_to = _parse_triple(_piece_npc_patrol_to_edits, "npcb",
			npc.patrol_to)
		npc.patrol_pause = _parse_edit(_piece_npc_pause_edit, 0.0)
		npc.target_name = _piece_npc_target_edit.text.strip_edges()
		npc.chase_range = _parse_edit(_piece_npc_range_edit, 20.0)
		npc.model_path = _piece_npc_model_edit.text.strip_edges()
		npc.body_color = _parse_color_edit(_piece_npc_color_edit, npc.body_color)
		npc.body_size = _parse_triple(_piece_npc_size_edits, "npcs", npc.body_size)
	elif _selected is KitAudio:
		var audio: KitAudio = _selected as KitAudio
		audio.kind = clampi(_piece_audio_kind_opt.selected, 0,
			KitAudio.Kind.size() - 1)
		audio.stream_path = _piece_audio_stream_edit.text.strip_edges()
		audio.volume_db = _parse_edit(_piece_audio_volume_edit, 0.0)
		audio.pitch = _parse_edit(_piece_audio_pitch_edit, 1.0)
		audio.loop = _piece_audio_loop_btn.button_pressed
		audio.autoplay = _piece_audio_autoplay_btn.button_pressed
		audio.trigger_signal = _piece_audio_signal_edit.text.strip_edges()
		audio.max_distance = _parse_edit(_piece_audio_distance_edit, 60.0)
	elif _selected is KitSpawner:
		var spawner: KitSpawner = _selected as KitSpawner
		spawner.prefab_path = _piece_spawner_prefab_edit.text.strip_edges()
		spawner.trigger = clampi(_piece_spawner_trigger_opt.selected, 0,
			KitSpawner.Trigger.size() - 1)
		spawner.signal_in = _piece_spawner_signal_edit.text.strip_edges()
		spawner.touch_size = _parse_edit(_piece_spawner_touch_edit, 2.0)
		spawner.count = int(round(_parse_edit(_piece_spawner_count_edit, 1.0)))
		spawner.interval = _parse_edit(_piece_spawner_interval_edit, 0.0)
		spawner.spread_radius = _parse_edit(_piece_spawner_spread_edit, 0.0)
		spawner.height_offset = _parse_edit(_piece_spawner_height_edit, 0.0)
	elif _selected is KitHealth:
		var health: KitHealth = _selected as KitHealth
		health.max_health = maxf(_parse_edit(_piece_health_max_edit, 100.0), 1.0)
		health.health = clampf(_parse_edit(_piece_health_current_edit, 100.0),
			0.0, health.max_health)
		health.damage_signal = _piece_health_damage_signal_edit.text.strip_edges()
		health.damage_amount = maxf(_parse_edit(_piece_health_damage_amount_edit, 10.0), 0.0)
		health.on_hit_signal = _piece_health_hit_signal_edit.text.strip_edges()
		health.on_death_signal = _piece_health_death_signal_edit.text.strip_edges()
		health.destroy_on_death = _piece_health_destroy_btn.button_pressed
		health.drop_on_death = _piece_health_drop_edit.text.strip_edges()
		health.flash_on_hit = _piece_health_flash_btn.button_pressed
		health.flash_time = maxf(_parse_edit(_piece_health_flash_time_edit, 0.12), 0.0)
		health.flash_color = _parse_color_edit(_piece_health_flash_color_edit,
			health.flash_color)
	elif _selected is KitSensor:
		var sensor: KitSensor = _selected as KitSensor
		sensor.signal_enter = _piece_sensor_enter_edit.text.strip_edges()
		sensor.signal_exit = _piece_sensor_exit_edit.text.strip_edges()
		sensor.only_group = _piece_sensor_group_edit.text.strip_edges()
		sensor.once = _piece_sensor_once_btn.button_pressed
		sensor.size = maxf(_parse_edit(_piece_sensor_size_edit, 2.0), 0.1)
	elif _selected is KitPickup:
		var pickup: KitPickup = _selected as KitPickup
		pickup.give_var = _piece_pickup_var_edit.text.strip_edges()
		pickup.give_amount = _parse_edit(_piece_pickup_amount_edit, 1.0)
		pickup.give_mode = clampi(_piece_pickup_mode_opt.selected, 0,
			KitPickup.MODE_NAMES.size() - 1)
		pickup.collect_signal = _piece_pickup_signal_edit.text.strip_edges()
		pickup.sound_path = _piece_pickup_sound_edit.text.strip_edges()
		pickup.respawn = _piece_pickup_respawn_btn.button_pressed
		pickup.respawn_time = maxf(
			_parse_edit(_piece_pickup_respawn_time_edit, 5.0), 0.1)
		pickup.size = maxf(_parse_edit(_piece_pickup_size_edit, 1.0), 0.1)
		pickup.only_group = _piece_pickup_group_edit.text.strip_edges()
		pickup.color = _parse_color_edit(_piece_pickup_color_edit, pickup.color)
	elif _selected is KitCamera:
		var camera: KitCamera = _selected as KitCamera
		camera.mode = clampi(_piece_camera_mode_opt.selected, 0,
			KitCamera.Mode.size() - 1)
		camera.target_name = _piece_camera_target_edit.text.strip_edges()
		camera.follow_distance = maxf(
			_parse_edit(_piece_camera_distance_edit, 6.0), 0.0)
		camera.follow_height = _parse_edit(_piece_camera_height_edit, 3.0)
		camera.follow_smooth = maxf(
			_parse_edit(_piece_camera_smooth_edit, 8.0), 0.0)
		camera.orbit_radius = maxf(
			_parse_edit(_piece_camera_radius_edit, 8.0), 0.0)
		camera.orbit_height = _parse_edit(_piece_camera_orbit_height_edit, 4.0)
		camera.orbit_speed = _parse_edit(_piece_camera_speed_edit, 20.0)
		camera.fov = clampf(_parse_edit(_piece_camera_fov_edit, 75.0), 10.0, 140.0)
		camera.cut_signal = _piece_camera_cut_edit.text.strip_edges()
		camera.active_on_start = _piece_camera_start_btn.button_pressed
	elif _selected is KitFlow:
		var flow: KitFlow = _selected as KitFlow
		flow.start_phase = _piece_flow_start_edit.text.strip_edges()
		flow.transitions = _piece_flow_transitions.text
		flow.auto_start = _piece_flow_auto_btn.button_pressed
	elif _selected is KitProjectile:
		var shot: KitProjectile = _selected as KitProjectile
		shot.speed = maxf(_parse_edit(_piece_projectile_speed_edit, 20.0), 0.0)
		shot.direction = _parse_triple(_piece_projectile_dir_edits, "projdir",
			shot.direction)
		shot.gravity_scale = maxf(
			_parse_edit(_piece_projectile_gravity_edit, 0.0), 0.0)
		shot.lifetime = maxf(_parse_edit(_piece_projectile_lifetime_edit, 5.0), 0.0)
		shot.damage = maxf(_parse_edit(_piece_projectile_damage_edit, 10.0), 0.0)
		shot.hit_group = _piece_projectile_group_edit.text.strip_edges()
		shot.piercing = _piece_projectile_pierce_btn.button_pressed
		shot.impact_signal = _piece_projectile_impact_signal_edit.text.strip_edges()
		shot.impact_sound = _piece_projectile_impact_sound_edit.text.strip_edges()
		shot.launch_signal = _piece_projectile_launch_edit.text.strip_edges()
		shot.auto_launch = _piece_projectile_auto_btn.button_pressed
		shot.arm_delay = maxf(
			_parse_edit(_piece_projectile_arm_edit, 0.05), 0.0)
		shot.size = maxf(_parse_edit(_piece_projectile_size_edit, 0.25), 0.05)
		shot.color = _parse_color_edit(_piece_projectile_color_edit, shot.color)
	elif _selected is KitShooter:
		var shooter: KitShooter = _selected as KitShooter
		shooter.projectile_path = _piece_shooter_prefab_edit.text.strip_edges()
		shooter.trigger = clampi(_piece_shooter_trigger_opt.selected, 0,
			KitShooter.Trigger.size() - 1)
		shooter.signal_in = _piece_shooter_signal_edit.text.strip_edges()
		shooter.count = int(round(_parse_edit(_piece_shooter_count_edit, 1.0)))
		shooter.interval = maxf(
			_parse_edit(_piece_shooter_interval_edit, 0.0), 0.0)
		shooter.target_name = _piece_shooter_target_edit.text.strip_edges()
		shooter.muzzle_offset = _parse_triple(_piece_shooter_muzzle_edits,
			"muzzle", shooter.muzzle_offset)
	elif _selected is KitHazard:
		var hazard: KitHazard = _selected as KitHazard
		hazard.damage = maxf(_parse_edit(_piece_hazard_damage_edit, 10.0), 0.0)
		hazard.interval = maxf(_parse_edit(_piece_hazard_interval_edit, 0.5), 0.0)
		hazard.only_group = _piece_hazard_group_edit.text.strip_edges()
		hazard.damage_signal = _piece_hazard_signal_edit.text.strip_edges()
		hazard.size = maxf(_parse_edit(_piece_hazard_size_edit, 2.0), 0.1)
		hazard.color = _parse_color_edit(_piece_hazard_color_edit, hazard.color)
	elif _selected is KitTeleport:
		var warp: KitTeleport = _selected as KitTeleport
		warp.destination_name = _piece_teleport_dest_edit.text.strip_edges()
		warp.offset = _parse_triple(_piece_teleport_offset_edits, "tpoffset",
			warp.offset)
		warp.only_group = _piece_teleport_group_edit.text.strip_edges()
		warp.teleport_signal = _piece_teleport_signal_edit.text.strip_edges()
		warp.cooldown = maxf(
			_parse_edit(_piece_teleport_cooldown_edit, 0.5), 0.0)
		warp.size = maxf(_parse_edit(_piece_teleport_size_edit, 1.5), 0.1)
		warp.color = _parse_color_edit(_piece_teleport_color_edit, warp.color)
	elif _selected is KitPlatform:
		var platform: KitPlatform = _selected as KitPlatform
		platform.point_a = _parse_triple(_piece_platform_a_edits, "platfa",
			platform.point_a)
		platform.point_b = _parse_triple(_piece_platform_b_edits, "platfb",
			platform.point_b)
		platform.speed = maxf(_parse_edit(_piece_platform_speed_edit, 4.0), 0.0)
		platform.pause_time = maxf(
			_parse_edit(_piece_platform_pause_edit, 1.0), 0.0)
		platform.platform_size = _parse_triple(_piece_platform_size_edits,
			"plats", platform.platform_size)
		platform.color = _parse_color_edit(_piece_platform_color_edit,
			platform.color)
	elif _selected is KitDoor:
		var door: KitDoor = _selected as KitDoor
		door.open_offset = _parse_triple(_piece_door_offset_edits, "dooroff",
			door.open_offset)
		door.speed = maxf(_parse_edit(_piece_door_speed_edit, 3.0), 0.0)
		door.auto_close_time = maxf(
			_parse_edit(_piece_door_autoclose_edit, 0.0), 0.0)
		door.starts_open = _piece_door_startopen_btn.button_pressed
		door.open_signal = _piece_door_open_signal_edit.text.strip_edges()
		door.close_signal = _piece_door_close_signal_edit.text.strip_edges()
		door.toggle_signal = _piece_door_toggle_signal_edit.text.strip_edges()
		door.opened_signal = _piece_door_opened_signal_edit.text.strip_edges()
		door.closed_signal = _piece_door_closed_signal_edit.text.strip_edges()
		door.door_size = _parse_triple(_piece_door_size_edits, "doors",
			door.door_size)
		door.color = _parse_color_edit(_piece_door_color_edit, door.color)
	elif _selected is KitDialog:
		var dialog: KitDialog = _selected as KitDialog
		dialog.lines_text = _piece_dialog_lines.text
		dialog.start_signal = _piece_dialog_start_edit.text.strip_edges()
		dialog.advance_signal = _piece_dialog_advance_edit.text.strip_edges()
		dialog.end_signal = _piece_dialog_end_edit.text.strip_edges()
		dialog.auto_advance = maxf(
			_parse_edit(_piece_dialog_auto_edit, 0.0), 0.0)
		dialog.font_size = clampi(
			int(round(_parse_edit(_piece_dialog_font_edit, 20.0))), 8, 64)
		dialog.text_color = _parse_color_edit(_piece_dialog_text_color_edit,
			dialog.text_color)
		dialog.speaker_color = _parse_color_edit(_piece_dialog_speaker_color_edit,
			dialog.speaker_color)
	elif _selected is KitWeapon:
		var weapon: KitWeapon = _selected as KitWeapon
		weapon.projectile_path = _piece_weapon_prefab_edit.text.strip_edges()
		weapon.fire_rate = maxf(
			_parse_edit(_piece_weapon_rate_edit, 3.0), 0.0)
		weapon.target_name = _piece_weapon_target_edit.text.strip_edges()
		weapon.muzzle_offset = _parse_triple(_piece_weapon_muzzle_edits,
			"muzzle", weapon.muzzle_offset)
		weapon.fire_signal = _piece_weapon_signal_edit.text.strip_edges()
		weapon.fire_sound = _piece_weapon_sound_edit.text.strip_edges()
	elif _selected is KitHeal:
		var heal: KitHeal = _selected as KitHeal
		heal.heal_amount = maxf(_parse_edit(_piece_heal_amount_edit, 10.0), 0.0)
		heal.interval = maxf(_parse_edit(_piece_heal_interval_edit, 1.0), 0.0)
		heal.only_group = _piece_heal_group_edit.text.strip_edges()
		heal.heal_signal = _piece_heal_signal_edit.text.strip_edges()
		heal.size = maxf(_parse_edit(_piece_heal_size_edit, 2.0), 0.1)
		heal.color = _parse_color_edit(_piece_heal_color_edit, heal.color)
	elif _selected is KitCheckpoint:
		var checkpoint: KitCheckpoint = _selected as KitCheckpoint
		checkpoint.size = maxf(_parse_edit(_piece_checkpoint_size_edit, 2.0), 0.1)
		checkpoint.only_group = _piece_checkpoint_group_edit.text.strip_edges()
		checkpoint.respawn_offset = _parse_triple(_piece_checkpoint_offset_edits,
			"cpoffset", checkpoint.respawn_offset)
		checkpoint.death_signal = _piece_checkpoint_death_edit.text.strip_edges()
		checkpoint.respawn_signal = _piece_checkpoint_respawn_edit.text.strip_edges()
		checkpoint.checkpoint_signal = _piece_checkpoint_signal_edit.text.strip_edges()
		checkpoint.color = _parse_color_edit(_piece_checkpoint_color_edit,
			checkpoint.color)
		checkpoint.active_color = _parse_color_edit(_piece_checkpoint_active_color_edit,
			checkpoint.active_color)
	elif _selected is KitBreakable:
		var breakable: KitBreakable = _selected as KitBreakable
		breakable.max_health = maxf(
			_parse_edit(_piece_breakable_health_edit, 30.0), 1.0)
		breakable.size = _parse_triple(_piece_breakable_size_edits, "brksize",
			breakable.size)
		breakable.color = _parse_color_edit(_piece_breakable_color_edit,
			breakable.color)
		breakable.break_signal = _piece_breakable_signal_edit.text.strip_edges()
		breakable.drop_on_break = _piece_breakable_drop_edit.text.strip_edges()
	elif _selected is KitPlayerHealth:
		var piece: KitPlayerHealth = _selected as KitPlayerHealth
		piece.max_health = maxf(
			_parse_edit(_piece_player_health_max_edit, 100.0), 1.0)
		piece.target_name = _piece_player_health_target_edit.text.strip_edges()
		piece.hurt_signal = _piece_player_health_hurt_edit.text.strip_edges()
		piece.death_signal = _piece_player_health_death_edit.text.strip_edges()
		piece.respawn_signal = _piece_player_health_respawn_edit.text.strip_edges()
	if _selection.size() > 1:
		var delta_rotation := Basis.from_euler(
			target_rotation * (PI / 180.0)) \
			* Basis.from_euler(old_rotation * (PI / 180.0)).inverse()
		_apply_multi_transform(old_pivot, pos, delta_rotation,
			old_size, _piece_size(_selected))
	if recolor_changed:
		for raw_node in _selection:
			var recolor_node := raw_node as Node3D
			if recolor_node == null or not is_instance_valid(recolor_node):
				continue
			if bool(recolor_node.get_meta("ws_locked", false)):
				continue
			if _can_recolor(recolor_node):
				_apply_recolor_to(recolor_node, generic_color)
	if _selected is KitSky:
		_adopt_editor_sky_environment()
	_mark_dirty()
	_update_selection_ui()
	_refresh_point_markers()
	_set_status("applied transform")


## renames the selected piece, keeping the name unique among its siblings.
func _apply_piece_name() -> void:
	if _selected == null or not is_instance_valid(_selected) or _selected == _world:
		_set_status("select a piece first")
		return
	if _piece_name_edit == null:
		return
	var requested := _piece_name_edit.text.strip_edges().validate_node_name()
	if requested.is_empty():
		_piece_name_edit.text = str(_selected.name)
		_set_status("enter a piece name")
		return
	if requested == str(_selected.name):
		return
	if bool(_selected.get_meta("ws_locked", false)):
		_piece_name_edit.text = str(_selected.name)
		_set_status("that piece is locked")
		return
	var parent := _selected.get_parent()
	var final_name := requested
	if parent != null:
		var suffix := 2
		while parent.has_node(NodePath(final_name)) \
				and parent.get_node(NodePath(final_name)) != _selected:
			final_name = "%s_%d" % [requested, suffix]
			suffix += 1
	_push_undo()
	_selected.name = final_name
	_piece_name_edit.text = final_name
	_mark_dirty()
	_refresh_explorer()
	_refresh_point_markers()
	_update_selection_ui()
	_set_status("renamed to " + final_name)


## reads a hex colour out of a text field, or returns the fallback.
func _parse_color_edit(edit: LineEdit, fallback: Color) -> Color:
	if edit == null:
		return fallback
	var text := edit.text.strip_edges()
	if text.is_empty():
		return fallback
	if not text.begins_with("#"):
		text = "#" + text
	if not Color.html_is_valid(text):
		# the entry is not a colour, so put the field back on the current one.
		# silently keeping the old value reads as a broken setting; snapping the
		# field back shows the designer the entry was not accepted.
		edit.text = fallback.to_html(false)
		return fallback
	return Color.html(text)


## writes one point property field onto the point, keeping its type.
func _apply_point_field(point: KitPoint, property_name: String) -> void:
	var edit: LineEdit = _point_fields.get(property_name) as LineEdit
	if edit == null:
		return
	var text := edit.text.strip_edges()
	var old: Variant = point.get(property_name)
	if typeof(old) == TYPE_INT:
		if text.is_valid_float():
			point.set(property_name, int(round(float(text))))
	elif typeof(old) == TYPE_FLOAT:
		if text.is_valid_float():
			point.set(property_name, float(text))
	else:
		point.set(property_name, text)


## deletes the selected piece from the edited scene.
func _delete_selected() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	if _selected == _world:
		return
	var targets: Array = []
	var source: Array = _selection if not _selection.is_empty() else [_selected]
	for raw_node in source:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node) or node == _world:
			continue
		if bool(node.get_meta("ws_locked", false)):
			continue
		targets.append(node)
	if targets.is_empty():
		_set_status("that piece is locked")
		return
	_push_undo()
	var removed := 0
	for raw_node in targets:
		var node := raw_node as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var parent := node.get_parent()
		if parent != null:
			parent.remove_child(node)
		node.queue_free()
		removed += 1
	_set_selection([])
	_adopt_editor_sky_environment()
	_mark_dirty()
	_set_status("deleted" if removed == 1 else "deleted %d pieces" % removed)


## duplicates every unlocked piece in a multi-selection, keeping each copy
## under the same parent and offsetting the copies together.
func _duplicate_selection_group() -> void:
	if _world == null:
		return
	var offset := _snap_amount()
	var prepared: Array = []
	for raw_node in _selection:
		var source := raw_node as Node3D
		if source == null or not is_instance_valid(source) or source == _world:
			continue
		if bool(source.get_meta("ws_locked", false)):
			continue
		var copy := source.duplicate() as Node3D
		if copy == null:
			continue
		copy.name = _unique_name(str(source.name).get_slice("_", 0))
		copy.transform = source.transform
		copy.position.x += offset
		var parent_node := source.get_parent()
		if parent_node == null \
				or (parent_node != _world and not _world.is_ancestor_of(parent_node)):
			parent_node = _world
		prepared.append({"copy": copy, "parent": parent_node})
	if prepared.is_empty():
		_set_status("nothing to duplicate")
		return
	_push_undo()
	var copies: Array = []
	for raw_entry in prepared:
		var entry: Dictionary = raw_entry
		var copy := entry.get("copy") as Node3D
		var parent_node := entry.get("parent") as Node
		if copy == null or parent_node == null:
			continue
		parent_node.add_child(copy)
		_set_owner_recursive(copy, _world)
		copies.append(copy)
	_adopt_editor_sky_environment()
	_set_selection(copies)
	_mark_dirty()
	_set_status("duplicated %d pieces" % copies.size())


## duplicates the selected piece, its transform and every property it carries.
func _duplicate_selected() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	if _world == null:
		return
	if _selection.size() > 1:
		_duplicate_selection_group()
		return
	var copy: Node3D = null
	if _selected is KitBlock:
		var block: KitBlock = _selected as KitBlock
		var new_block := KitBlock.new()
		new_block.name = _unique_name("Block")
		new_block.set("shape", int(block.shape))
		new_block.set("palette", int(block.palette))
		new_block.size = block.size
		new_block.ramp_rise = block.ramp_rise
		new_block.steps = block.steps
		new_block.custom_material = block.custom_material
		new_block.material_color = block.material_color
		new_block.material_roughness = block.material_roughness
		new_block.material_metallic = block.material_metallic
		new_block.material_emission = block.material_emission
		new_block.material_emission_energy = block.material_emission_energy
		new_block.material_uv_scale = block.material_uv_scale
		new_block.material_uv_offset = block.material_uv_offset
		new_block.material_uv_rotation = block.material_uv_rotation
		new_block.material_triplanar = block.material_triplanar
		new_block.texture_path = block.texture_path
		new_block.texture_tiling = block.texture_tiling
		new_block.texture_tint = block.texture_tint
		new_block.texture_resolution = block.texture_resolution
		new_block.solid = block.solid
		copy = new_block
	elif _selected is KitProp:
		var prop: KitProp = _selected as KitProp
		var new_prop := KitProp.new()
		new_prop.name = _unique_name("Model")
		new_prop.model_path = prop.model_path
		new_prop.model_scale = prop.model_scale
		new_prop.solid = prop.solid
		new_prop.collision_size = prop.collision_size
		new_prop.visible_model = prop.visible_model
		new_prop.texture_path = prop.texture_path
		new_prop.texture_tiling = prop.texture_tiling
		new_prop.texture_tint = prop.texture_tint
		new_prop.texture_resolution = prop.texture_resolution
		new_prop.rigid = prop.rigid
		new_prop.mass = prop.mass
		new_prop.friction = prop.friction
		new_prop.bounce = prop.bounce
		copy = new_prop
	elif _selected is KitPoint:
		var point: KitPoint = _selected as KitPoint
		var new_point := KitPoint.new()
		new_point.name = _unique_name("Point")
		_copy_point_fields(point, new_point)
		copy = new_point
	elif _selected is KitParticles:
		var particles: KitParticles = _selected as KitParticles
		var new_particles := KitParticles.new()
		new_particles.name = _unique_name("Particles")
		new_particles.set("effect", int(particles.effect))
		new_particles.amount = particles.amount
		new_particles.lifetime = particles.lifetime
		new_particles.speed = particles.speed
		new_particles.size = particles.size
		new_particles.emission_radius = particles.emission_radius
		new_particles.color = particles.color
		new_particles.texture_path = particles.texture_path
		new_particles.texture_resolution = particles.texture_resolution
		new_particles.emitting = particles.emitting
		new_particles.gravity = particles.gravity
		new_particles.trigger_target = particles.trigger_target
		new_particles.trigger_action = particles.trigger_action
		new_particles.trigger_value = particles.trigger_value
		copy = new_particles
	elif _selected is KitTerrain:
		var terrain: KitTerrain = _selected as KitTerrain
		var new_terrain := KitTerrain.new()
		new_terrain.name = _unique_name("Terrain")
		new_terrain.resolution = terrain.resolution
		new_terrain.size = terrain.size
		new_terrain.heights = terrain.heights.duplicate()
		new_terrain.palette = terrain.palette
		new_terrain.texture_path = terrain.texture_path
		new_terrain.texture_tiling = terrain.texture_tiling
		new_terrain.texture_tint = terrain.texture_tint
		new_terrain.texture_resolution = terrain.texture_resolution
		new_terrain.solid = terrain.solid
		copy = new_terrain
	elif _selected is KitSkyActor:
		var actor: KitSkyActor = _selected as KitSkyActor
		var new_actor := KitSkyActor.new()
		new_actor.name = _unique_name("SkyActor")
		new_actor.begin_edit()
		new_actor.apply_dict(actor.to_dict())
		new_actor.end_edit()
		copy = new_actor
	elif _selected is KitBehavior:
		var behavior: KitBehavior = _selected as KitBehavior
		var new_behavior := KitBehavior.new()
		new_behavior.name = _unique_name("Behavior")
		new_behavior.enabled = behavior.enabled
		new_behavior.event = behavior.event
		new_behavior.interval = behavior.interval
		new_behavior.signal_in = behavior.signal_in
		new_behavior.signal_out = behavior.signal_out
		new_behavior.action = behavior.action
		new_behavior.target = behavior.target
		new_behavior.move_to = behavior.move_to
		new_behavior.speed = behavior.speed
		new_behavior.touch_size = behavior.touch_size
		new_behavior.condition_var = behavior.condition_var
		new_behavior.condition_op = behavior.condition_op
		new_behavior.condition_value = behavior.condition_value
		new_behavior.set_var_name = behavior.set_var_name
		new_behavior.set_var_value = behavior.set_var_value
		new_behavior.save_file = behavior.save_file
		copy = new_behavior
	elif _selected is KitFX:
		var fx: KitFX = _selected as KitFX
		var new_fx := KitFX.new()
		new_fx.name = _unique_name("Effect")
		new_fx.target_name = fx.target_name
		new_fx.shape = fx.shape
		new_fx.shape_size = fx.shape_size
		new_fx.shape_color = fx.shape_color
		new_fx.glow_enabled = fx.glow_enabled
		new_fx.glow_color = fx.glow_color
		new_fx.glow_energy = fx.glow_energy
		new_fx.glow_pulse = fx.glow_pulse
		new_fx.glow_pulse_speed = fx.glow_pulse_speed
		new_fx.glow_pulse_min = fx.glow_pulse_min
		new_fx.glow_pulse_max = fx.glow_pulse_max
		new_fx.tint_enabled = fx.tint_enabled
		new_fx.tint_color = fx.tint_color
		new_fx.fade_enabled = fx.fade_enabled
		new_fx.fade_alpha = fx.fade_alpha
		new_fx.fade_pulse = fx.fade_pulse
		new_fx.fade_pulse_speed = fx.fade_pulse_speed
		new_fx.fade_pulse_min = fx.fade_pulse_min
		new_fx.fade_pulse_max = fx.fade_pulse_max
		new_fx.bob_enabled = fx.bob_enabled
		new_fx.bob_height = fx.bob_height
		new_fx.bob_width = fx.bob_width
		new_fx.bob_speed = fx.bob_speed
		new_fx.bob_phase = fx.bob_phase
		new_fx.spin_enabled = fx.spin_enabled
		new_fx.spin_speed = fx.spin_speed
		new_fx.spin_axis = fx.spin_axis
		new_fx.scale_pulse_enabled = fx.scale_pulse_enabled
		new_fx.scale_pulse_amount = fx.scale_pulse_amount
		new_fx.scale_pulse_speed = fx.scale_pulse_speed
		copy = new_fx
	elif _selected is KitUIElement:
		var ui: KitUIElement = _selected as KitUIElement
		var new_ui := KitUIElement.new()
		new_ui.name = _unique_name("UIElement")
		new_ui.kind = ui.kind
		new_ui.text = ui.text
		new_ui.follow_var = ui.follow_var
		new_ui.texture_path = ui.texture_path
		new_ui.rect_x = ui.rect_x
		new_ui.rect_y = ui.rect_y
		new_ui.rect_w = ui.rect_w
		new_ui.rect_h = ui.rect_h
		new_ui.color = ui.color
		new_ui.font_size = ui.font_size
		new_ui.align = ui.align
		new_ui.signal_out = ui.signal_out
		new_ui.visible_on_start = ui.visible_on_start
		new_ui.show_when_var = ui.show_when_var
		copy = new_ui
	elif _selected is KitSequence:
		var sequence: KitSequence = _selected as KitSequence
		var new_sequence := KitSequence.new()
		new_sequence.name = _unique_name("Sequence")
		new_sequence.timeline = sequence.timeline
		new_sequence.trigger = sequence.trigger
		new_sequence.signal_in = sequence.signal_in
		new_sequence.touch_size = sequence.touch_size
		new_sequence.loop = sequence.loop
		copy = new_sequence
	elif _selected is KitNPC:
		var npc: KitNPC = _selected as KitNPC
		var new_npc := KitNPC.new()
		new_npc.name = _unique_name("NPC")
		new_npc.mode = npc.mode
		new_npc.speed = npc.speed
		new_npc.rotate_to_face = npc.rotate_to_face
		new_npc.patrol_from = npc.patrol_from
		new_npc.patrol_to = npc.patrol_to
		new_npc.patrol_pause = npc.patrol_pause
		new_npc.target_name = npc.target_name
		new_npc.chase_range = npc.chase_range
		new_npc.model_path = npc.model_path
		new_npc.body_color = npc.body_color
		new_npc.body_size = npc.body_size
		copy = new_npc
	elif _selected is KitAudio:
		var audio: KitAudio = _selected as KitAudio
		var new_audio := KitAudio.new()
		new_audio.name = _unique_name("Audio")
		new_audio.kind = audio.kind
		new_audio.stream_path = audio.stream_path
		new_audio.volume_db = audio.volume_db
		new_audio.pitch = audio.pitch
		new_audio.loop = audio.loop
		new_audio.autoplay = audio.autoplay
		new_audio.trigger_signal = audio.trigger_signal
		new_audio.max_distance = audio.max_distance
		copy = new_audio
	elif _selected is KitSpawner:
		var spawner: KitSpawner = _selected as KitSpawner
		var new_spawner := KitSpawner.new()
		new_spawner.name = _unique_name("Spawner")
		new_spawner.prefab_path = spawner.prefab_path
		new_spawner.trigger = spawner.trigger
		new_spawner.signal_in = spawner.signal_in
		new_spawner.touch_size = spawner.touch_size
		new_spawner.count = spawner.count
		new_spawner.interval = spawner.interval
		new_spawner.spread_radius = spawner.spread_radius
		new_spawner.height_offset = spawner.height_offset
		copy = new_spawner
	elif _selected is KitHealth:
		var health: KitHealth = _selected as KitHealth
		var new_health := KitHealth.new()
		new_health.name = _unique_name("Health")
		new_health.max_health = health.max_health
		new_health.health = health.health
		new_health.damage_signal = health.damage_signal
		new_health.damage_amount = health.damage_amount
		new_health.on_hit_signal = health.on_hit_signal
		new_health.on_death_signal = health.on_death_signal
		new_health.destroy_on_death = health.destroy_on_death
		new_health.drop_on_death = health.drop_on_death
		new_health.flash_on_hit = health.flash_on_hit
		new_health.flash_time = health.flash_time
		new_health.flash_color = health.flash_color
		copy = new_health
	elif _selected is KitSensor:
		var sensor: KitSensor = _selected as KitSensor
		var new_sensor := KitSensor.new()
		new_sensor.name = _unique_name("Sensor")
		new_sensor.signal_enter = sensor.signal_enter
		new_sensor.signal_exit = sensor.signal_exit
		new_sensor.only_group = sensor.only_group
		new_sensor.once = sensor.once
		new_sensor.size = sensor.size
		copy = new_sensor
	elif _selected is KitPickup:
		var pickup: KitPickup = _selected as KitPickup
		var new_pickup := KitPickup.new()
		new_pickup.name = _unique_name("Pickup")
		new_pickup.give_var = pickup.give_var
		new_pickup.give_amount = pickup.give_amount
		new_pickup.give_mode = pickup.give_mode
		new_pickup.collect_signal = pickup.collect_signal
		new_pickup.sound_path = pickup.sound_path
		new_pickup.respawn = pickup.respawn
		new_pickup.respawn_time = pickup.respawn_time
		new_pickup.size = pickup.size
		new_pickup.only_group = pickup.only_group
		new_pickup.color = pickup.color
		copy = new_pickup
	elif _selected is KitCamera:
		var camera: KitCamera = _selected as KitCamera
		var new_camera := KitCamera.new()
		new_camera.name = _unique_name("Camera")
		new_camera.mode = camera.mode
		new_camera.target_name = camera.target_name
		new_camera.follow_distance = camera.follow_distance
		new_camera.follow_height = camera.follow_height
		new_camera.follow_smooth = camera.follow_smooth
		new_camera.orbit_radius = camera.orbit_radius
		new_camera.orbit_height = camera.orbit_height
		new_camera.orbit_speed = camera.orbit_speed
		new_camera.fov = camera.fov
		new_camera.cut_signal = camera.cut_signal
		new_camera.active_on_start = camera.active_on_start
		copy = new_camera
	elif _selected is KitFlow:
		var flow: KitFlow = _selected as KitFlow
		var new_flow := KitFlow.new()
		new_flow.name = _unique_name("Flow")
		new_flow.start_phase = flow.start_phase
		new_flow.transitions = flow.transitions
		new_flow.auto_start = flow.auto_start
		copy = new_flow
	elif _selected is KitProjectile:
		var shot: KitProjectile = _selected as KitProjectile
		var new_shot := KitProjectile.new()
		new_shot.name = _unique_name("Projectile")
		new_shot.speed = shot.speed
		new_shot.direction = shot.direction
		new_shot.gravity_scale = shot.gravity_scale
		new_shot.lifetime = shot.lifetime
		new_shot.damage = shot.damage
		new_shot.hit_group = shot.hit_group
		new_shot.piercing = shot.piercing
		new_shot.impact_signal = shot.impact_signal
		new_shot.impact_sound = shot.impact_sound
		new_shot.launch_signal = shot.launch_signal
		new_shot.auto_launch = shot.auto_launch
		new_shot.arm_delay = shot.arm_delay
		new_shot.size = shot.size
		new_shot.color = shot.color
		copy = new_shot
	elif _selected is KitShooter:
		var shooter: KitShooter = _selected as KitShooter
		var new_shooter := KitShooter.new()
		new_shooter.name = _unique_name("Shooter")
		new_shooter.projectile_path = shooter.projectile_path
		new_shooter.trigger = shooter.trigger
		new_shooter.signal_in = shooter.signal_in
		new_shooter.count = shooter.count
		new_shooter.interval = shooter.interval
		new_shooter.target_name = shooter.target_name
		new_shooter.muzzle_offset = shooter.muzzle_offset
		copy = new_shooter
	elif _selected is KitHazard:
		var hazard: KitHazard = _selected as KitHazard
		var new_hazard := KitHazard.new()
		new_hazard.name = _unique_name("Hazard")
		new_hazard.damage = hazard.damage
		new_hazard.interval = hazard.interval
		new_hazard.only_group = hazard.only_group
		new_hazard.damage_signal = hazard.damage_signal
		new_hazard.size = hazard.size
		new_hazard.color = hazard.color
		copy = new_hazard
	elif _selected is KitTeleport:
		var warp: KitTeleport = _selected as KitTeleport
		var new_warp := KitTeleport.new()
		new_warp.name = _unique_name("Teleport")
		new_warp.destination_name = warp.destination_name
		new_warp.offset = warp.offset
		new_warp.only_group = warp.only_group
		new_warp.teleport_signal = warp.teleport_signal
		new_warp.cooldown = warp.cooldown
		new_warp.size = warp.size
		new_warp.color = warp.color
		copy = new_warp
	elif _selected is KitPlatform:
		var platform: KitPlatform = _selected as KitPlatform
		var new_platform := KitPlatform.new()
		new_platform.name = _unique_name("Platform")
		new_platform.point_a = platform.point_a
		new_platform.point_b = platform.point_b
		new_platform.speed = platform.speed
		new_platform.pause_time = platform.pause_time
		new_platform.platform_size = platform.platform_size
		new_platform.color = platform.color
		copy = new_platform
	elif _selected is KitDoor:
		var door: KitDoor = _selected as KitDoor
		var new_door := KitDoor.new()
		new_door.name = _unique_name("Door")
		new_door.open_offset = door.open_offset
		new_door.speed = door.speed
		new_door.auto_close_time = door.auto_close_time
		new_door.starts_open = door.starts_open
		new_door.open_signal = door.open_signal
		new_door.close_signal = door.close_signal
		new_door.toggle_signal = door.toggle_signal
		new_door.opened_signal = door.opened_signal
		new_door.closed_signal = door.closed_signal
		new_door.door_size = door.door_size
		new_door.color = door.color
		copy = new_door
	elif _selected is KitDialog:
		var dialog: KitDialog = _selected as KitDialog
		var new_dialog := KitDialog.new()
		new_dialog.name = _unique_name("Dialog")
		new_dialog.lines_text = dialog.lines_text
		new_dialog.start_signal = dialog.start_signal
		new_dialog.advance_signal = dialog.advance_signal
		new_dialog.end_signal = dialog.end_signal
		new_dialog.auto_advance = dialog.auto_advance
		new_dialog.font_size = dialog.font_size
		new_dialog.text_color = dialog.text_color
		new_dialog.speaker_color = dialog.speaker_color
		copy = new_dialog
	elif _selected is KitWeapon:
		var weapon: KitWeapon = _selected as KitWeapon
		var new_weapon := KitWeapon.new()
		new_weapon.name = _unique_name("Weapon")
		new_weapon.projectile_path = weapon.projectile_path
		new_weapon.fire_rate = weapon.fire_rate
		new_weapon.target_name = weapon.target_name
		new_weapon.muzzle_offset = weapon.muzzle_offset
		new_weapon.fire_signal = weapon.fire_signal
		new_weapon.fire_sound = weapon.fire_sound
		copy = new_weapon
	elif _selected is KitHeal:
		var heal: KitHeal = _selected as KitHeal
		var new_heal := KitHeal.new()
		new_heal.name = _unique_name("Heal")
		new_heal.heal_amount = heal.heal_amount
		new_heal.interval = heal.interval
		new_heal.only_group = heal.only_group
		new_heal.heal_signal = heal.heal_signal
		new_heal.size = heal.size
		new_heal.color = heal.color
		copy = new_heal
	elif _selected is KitCheckpoint:
		var checkpoint: KitCheckpoint = _selected as KitCheckpoint
		var new_checkpoint := KitCheckpoint.new()
		new_checkpoint.name = _unique_name("Checkpoint")
		new_checkpoint.size = checkpoint.size
		new_checkpoint.only_group = checkpoint.only_group
		new_checkpoint.respawn_offset = checkpoint.respawn_offset
		new_checkpoint.death_signal = checkpoint.death_signal
		new_checkpoint.respawn_signal = checkpoint.respawn_signal
		new_checkpoint.checkpoint_signal = checkpoint.checkpoint_signal
		new_checkpoint.color = checkpoint.color
		new_checkpoint.active_color = checkpoint.active_color
		copy = new_checkpoint
	elif _selected is KitBreakable:
		var breakable: KitBreakable = _selected as KitBreakable
		var new_breakable := KitBreakable.new()
		new_breakable.name = _unique_name("Breakable")
		new_breakable.max_health = breakable.max_health
		new_breakable.size = breakable.size
		new_breakable.color = breakable.color
		new_breakable.break_signal = breakable.break_signal
		new_breakable.drop_on_break = breakable.drop_on_break
		copy = new_breakable
	elif _selected is KitPlayerHealth:
		var piece: KitPlayerHealth = _selected as KitPlayerHealth
		var new_piece := KitPlayerHealth.new()
		new_piece.name = _unique_name("PlayerHealth")
		new_piece.max_health = piece.max_health
		new_piece.target_name = piece.target_name
		new_piece.hurt_signal = piece.hurt_signal
		new_piece.death_signal = piece.death_signal
		new_piece.respawn_signal = piece.respawn_signal
		copy = new_piece
	elif _selected is KitSky:
		var sky: KitSky = _selected as KitSky
		var new_sky := KitSky.new()
		new_sky.name = _unique_name("Sky")
		new_sky.supplies_environment = false
		new_sky.set("mode", int(sky.mode))
		new_sky.sky_top_color = sky.sky_top_color
		new_sky.sky_horizon_color = sky.sky_horizon_color
		new_sky.ground_bottom_color = sky.ground_bottom_color
		new_sky.ground_horizon_color = sky.ground_horizon_color
		new_sky.sky_energy = sky.sky_energy
		new_sky.ambient_energy = sky.ambient_energy
		new_sky.fog_density = sky.fog_density
		new_sky.texture_path = sky.texture_path
		new_sky.texture_resolution = sky.texture_resolution
		new_sky.skybox_path = sky.skybox_path
		copy = new_sky
	elif _selected is KitDecal:
		var decal: KitDecal = _selected as KitDecal
		var new_decal := KitDecal.new()
		new_decal.name = _unique_name("Decal")
		new_decal.size = decal.size
		new_decal.texture_path = decal.texture_path
		new_decal.texture_resolution = decal.texture_resolution
		new_decal.texture_tiling = decal.texture_tiling
		new_decal.texture_tint = decal.texture_tint
		new_decal.opacity = decal.opacity
		copy = new_decal
	elif _selected is KitLadder:
		var ladder: KitLadder = _selected as KitLadder
		var new_ladder := KitLadder.new()
		new_ladder.name = _unique_name("Ladder")
		new_ladder.size = ladder.size
		new_ladder.climb_speed = ladder.climb_speed
		new_ladder.color = ladder.color
		new_ladder.rung_spacing = ladder.rung_spacing
		new_ladder.texture_path = ladder.texture_path
		new_ladder.model_path = ladder.model_path
		new_ladder.model_scale = ladder.model_scale
		copy = new_ladder
	elif _selected is KitVehicle:
		var vehicle: KitVehicle = _selected as KitVehicle
		var new_vehicle := KitVehicle.new()
		new_vehicle.name = _unique_name("Vehicle")
		new_vehicle.size = vehicle.size
		new_vehicle.drive_speed = vehicle.drive_speed
		new_vehicle.travel_distance = vehicle.travel_distance
		new_vehicle.auto_drive = vehicle.auto_drive
		new_vehicle.solid = vehicle.solid
		new_vehicle.color = vehicle.color
		new_vehicle.model_path = vehicle.model_path
		new_vehicle.model_scale = vehicle.model_scale
		new_vehicle.trigger_target = vehicle.trigger_target
		new_vehicle.trigger_action = vehicle.trigger_action
		new_vehicle.trigger_value = vehicle.trigger_value
		copy = new_vehicle
	if copy == null:
		copy = _selected.duplicate() as Node3D
		if copy != null:
			copy.name = _unique_name(str(_selected.name).get_slice("_", 0))
	if copy == null:
		_set_status("this piece cannot be copied")
		return
	if copy is KitSky:
		(copy as KitSky).supplies_environment = false
	copy.transform = _selected.transform
	copy.position.x += _snap_amount()
	var parent_node := _selected.get_parent()
	if parent_node == null \
			or (parent_node != _world and not _world.is_ancestor_of(parent_node)):
		parent_node = _world
	_push_undo()
	parent_node.add_child(copy)
	_set_owner_recursive(copy, _world)
	_adopt_editor_sky_environment()
	_select(copy)
	_mark_dirty()
	_set_status("duplicated " + str(copy.name))


## copies every designer-authored property of one point onto another.
func _copy_point_fields(source: KitPoint, target: KitPoint) -> void:
	target.set("kind", int(source.kind))
	target.point_id = source.point_id
	target.section_id = source.section_id
	target.note = source.note
	target.start_checkpoint_id = source.start_checkpoint_id
	target.end_checkpoint_id = source.end_checkpoint_id
	target.split_marker_id = source.split_marker_id
	target.gate_state = source.gate_state
	target.cycle_period_frames = source.cycle_period_frames
	target.phase_offset_frames = source.phase_offset_frames
	target.gate_width = source.gate_width
	target.gate_height = source.gate_height
	target.wind_kind = source.wind_kind
	target.wind_strength_mps = source.wind_strength_mps
	target.wind_direction_degrees = source.wind_direction_degrees
	target.hazard_kind = source.hazard_kind
	target.hazard_damage_per_second = source.hazard_damage_per_second
	target.anchor_type = source.anchor_type
	target.custom_type = source.custom_type
	target.custom_data = source.custom_data.duplicate(true)
	target.trigger_target = source.trigger_target
	target.trigger_action = source.trigger_action
	target.trigger_value = source.trigger_value


## writes the scene tab's section metadata onto the world root.
func _apply_scene_meta() -> void:
	if _world == null:
		return
	var changed := false
	var wanted := {
		"section_id": _scene_id_edit.text.strip_edges(),
		"display_name": _scene_name_edit.text.strip_edges(),
		"objective": _scene_objective_edit.text.strip_edges(),
	}
	for property_name in wanted.keys():
		if not (str(property_name) in _world):
			continue
		var key := str(property_name)
		if str(_world.get(key)) != str(wanted[key]):
			changed = true
	if changed:
		_push_undo()
		for property_name in wanted.keys():
			if str(property_name) in _world:
				_world.set(str(property_name), str(wanted[property_name]))
		_mark_dirty()
		_update_selection_ui()
		_set_status("applied section metadata")
	else:
		_set_status("section metadata is unchanged")


## reads the section metadata off the world root into the scene tab.
func _sync_scene_meta() -> void:
	if _scene_id_edit == null:
		return
	var values := {"section_id": "", "display_name": "", "objective": ""}
	if _world != null:
		for property_name in values.keys():
			if str(property_name) in _world:
				values[property_name] = str(_world.get(str(property_name)))
	_scene_id_edit.text = str(values["section_id"])
	_scene_name_edit.text = str(values["display_name"])
	_scene_objective_edit.text = str(values["objective"])


## adds a kit block from the panel numbers.
func _add_block() -> void:
	if _world == null:
		return
	var block := KitBlock.new()
	block.name = _unique_name("Block")
	block.set("shape", _block_shape_opt.selected)
	block.set("palette", _block_palette_opt.selected)
	block.solid = _block_solid_btn.button_pressed
	block.size = Vector3(
		maxf(_parse_list_edit(_block_size_edits, 0, 4.0), 0.05),
		maxf(_parse_list_edit(_block_size_edits, 1, 0.5), 0.05),
		maxf(_parse_list_edit(_block_size_edits, 2, 4.0), 0.05))
	block.position = Vector3(
		_parse_list_edit(_block_pos_edits, 0, 0.0),
		_parse_list_edit(_block_pos_edits, 1, 2.0),
		_parse_list_edit(_block_pos_edits, 2, 0.0))
	_push_undo()
	_world.add_child(block)
	block.owner = _world
	_select(block)
	_mark_dirty()
	_set_status("added " + str(block.name))


func _stretch_selected_block(axis: int, direction: float) -> void:
	if _selected == null or not (_selected is KitBlock):
		_set_status("select a block to stretch")
		return
	if bool(_selected.get_meta("ws_locked", false)):
		_set_status("that piece is locked")
		return
	var block := _selected as KitBlock
	_push_undo()
	var step := 0.5
	var size := block.size
	var delta := direction * step
	size[axis] = maxf(size[axis] + delta, 0.05)
	var actual := size[axis] - block.size[axis]
	block.size = size
	block.position[axis] += actual * 0.5 * direction
	_mark_dirty()
	_update_selection_ui()
	_set_status("stretched block")


func _copy_material_from_selection() -> void:
	if _selected == null:
		_set_status("select a block or model first")
		return
	if not (_selected is KitBlock or _selected is KitProp):
		_set_status("select a block or model first")
		return
	_paint_texture = str(_selected.get("texture_path"))
	_paint_tint = _selected.get("texture_tint")
	_paint_tiling = float(_selected.get("texture_tiling"))
	_paint_resolution = int(_selected.get("texture_resolution"))
	if _selected is KitBlock:
		_paint_palette = int((_selected as KitBlock).palette)
	_set_status("material copied")


func _paste_material_to_selection() -> void:
	if _selected == null or not (_selected is KitBlock or _selected is KitProp):
		_set_status("select a block or model to paint")
		return
	if bool(_selected.get_meta("ws_locked", false)):
		_set_status("that piece is locked")
		return
	_push_undo()
	_selected.set("texture_path", _paint_texture)
	_selected.set("texture_tint", _paint_tint)
	_selected.set("texture_tiling", _paint_tiling)
	_selected.set("texture_resolution", _paint_resolution)
	if _selected is KitBlock:
		(_selected as KitBlock).set("palette", _paint_palette)
	_mark_dirty()
	_update_selection_ui()
	_set_status("material pasted")


func _csg_selected_blocks(operation: int) -> void:
	var blocks: Array = []
	for raw in _selection:
		if raw is KitBlock:
			blocks.append(raw)
	if blocks.size() < 2:
		_set_status("select two or more blocks for CSG")
		return
	for raw in blocks:
		if bool((raw as Node).get_meta("ws_locked", false)):
			_set_status("unlock the blocks before CSG")
			return
	var combiner := CSGCombiner3D.new()
	combiner.name = _unique_name("CSG")
	_push_undo()
	_world.add_child(combiner)
	combiner.position = Vector3.ZERO
	for i in blocks.size():
		var block := blocks[i] as KitBlock
		var box := CSGBox3D.new()
		box.size = block.size
		box.position = block.global_position
		box.rotation = block.global_rotation
		if operation == 0:
			box.operation = CSGShape3D.OPERATION_UNION
		elif operation == 1:
			box.operation = CSGShape3D.OPERATION_UNION if i == 0 \
				else CSGShape3D.OPERATION_SUBTRACTION
		else:
			box.operation = CSGShape3D.OPERATION_UNION if i == 0 \
				else CSGShape3D.OPERATION_INTERSECTION
		combiner.add_child(box)
		box.owner = _world
	for block in blocks:
		(block as Node).queue_free()
	combiner.set_meta("ws_generated", true)
	_select(combiner)
	_mark_dirty()
	_set_status("CSG " + ["union", "subtract", "intersect"][clampi(operation, 0, 2)])


## adds a skybox/environment to the room.
func _add_sky() -> void:
	if _world == null:
		return
	var sky := KitSky.new()
	sky.name = _unique_name("Sky")
	sky.supplies_environment = false
	if _sky_mode_opt != null:
		sky.set("mode", _sky_mode_opt.selected)
	_push_undo()
	_world.add_child(sky)
	sky.owner = _world
	_adopt_editor_sky_environment()
	_select(sky)
	_mark_dirty()
	_set_status("added " + str(sky.name))


## opens the sky image importer.
func _open_sky_image_dialog() -> void:
	_open_dialog("sky_image", "skybox from image",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; sky images"]))


## shows every saved skybox resource in the library dropdown.
func _refresh_skybox_list() -> void:
	if _skybox_opt == null:
		return
	_skybox_opt.clear()
	_skybox_paths.clear()
	_skybox_opt.add_item("none")
	_skybox_paths.append("")
	var dir := DirAccess.open("res://data/skyboxes")
	if dir != null:
		var files: Array = Array(dir.get_files())
		files.sort()
		for raw_file in files:
			var file_name := str(raw_file)
			if not file_name.ends_with(".tres"):
				continue
			var path := "res://data/skyboxes/" + file_name
			_skybox_opt.add_item(file_name.get_basename())
			_skybox_paths.append(path)
	if _selected is KitSky:
		var selected_path := (_selected as KitSky).skybox_path
		var index := _skybox_paths.find(selected_path)
		if index >= 0:
			_skybox_opt.select(index)


## applies the skybox picked in the library dropdown.
func _apply_skybox_choice() -> void:
	if _skybox_opt == null:
		return
	var index := _skybox_opt.selected
	if index <= 0 or index >= _skybox_paths.size():
		_set_status("pick a saved skybox first")
		return
	_apply_skybox_to_world(str(_skybox_paths[index]))


## imports a sky picture, saves a Sky resource and applies it to the room.
func _create_skybox_from_image(source: String) -> void:
	var ext := source.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("skybox must be .jpg, .png or .webp")
		return
	var dest := _copy_into_dir(source, "res://assets/textures/skyboxes")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	var texture := Surface.load_texture_file(dest)
	if texture == null:
		_set_status("could not load " + source.get_file())
		return
	var sky := Sky.new()
	var use_cubic := _skybox_kind_opt != null \
		and _skybox_kind_opt.selected == 1
	if use_cubic:
		var cube_material := Surface.make_cubemap_sky_material(dest)
		if cube_material == null:
			_set_status("cubic skybox image must use the 4x3 template layout")
			return
		sky.sky_material = cube_material
	else:
		var material := PanoramaSkyMaterial.new()
		material.panorama = texture
		sky.sky_material = material
	var directory := "res://data/skyboxes"
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(directory))
	var target := directory.path_join(source.get_file().get_basename() + "_sky.tres")
	if ResourceSaver.save(sky, target) != OK:
		_set_status("could not save the skybox")
		return
	_refresh_skybox_list()
	for i in _skybox_paths.size():
		if str(_skybox_paths[i]) == target:
			if _skybox_opt != null:
				_skybox_opt.selected = i
			break
	_apply_skybox_to_world(target)
	_set_status("saved skybox " + target.get_file())


## clears the saved skybox choice from every sky node in the room.
func _clear_skybox_source() -> void:
	if _world == null:
		return
	var skies: Array = []
	_collect_kit_skies(_world, skies)
	var changed := false
	for raw_sky in skies:
		var sky := raw_sky as KitSky
		if sky == null or not is_instance_valid(sky):
			continue
		if sky.skybox_path.is_empty():
			continue
		if not changed:
			_push_undo()
			changed = true
		sky.skybox_path = ""
	if _skybox_opt != null and _skybox_opt.item_count > 0:
		_skybox_opt.select(0)
	if not changed:
		_set_status("this room uses no saved skybox")
		return
	_adopt_editor_sky_environment()
	_mark_dirty()
	_update_selection_ui()
	_set_status("cleared saved skybox")


## puts a saved skybox resource on the room's sky node.
func _apply_skybox_to_world(path: String) -> void:
	if _world == null:
		return
	if not ResourceLoader.exists(path):
		_set_status("could not find " + path.get_file())
		return
	if Surface.load_usable_sky(path) == null:
		_set_status("skybox %s is broken or missing its picture"
			% path.get_file().get_basename())
		return
	var sky: KitSky = null
	if _selected is KitSky and is_instance_valid(_selected) \
			and _world.is_ancestor_of(_selected):
		sky = _selected as KitSky
	if sky == null:
		var skies: Array = []
		_collect_kit_skies(_world, skies)
		for raw_sky in skies:
			sky = raw_sky as KitSky
			if sky != null:
				break
	_push_undo()
	if sky == null:
		sky = KitSky.new()
		sky.name = _unique_name("Sky")
		sky.supplies_environment = false
		_world.add_child(sky)
		sky.owner = _world
	elif sky.supplies_environment:
		sky.supplies_environment = false
	sky.skybox_path = path
	_adopt_editor_sky_environment()
	if not _selection.has(sky):
		_select(sky)
	else:
		_update_selection_ui()
	_mark_dirty()
	_set_status("applied skybox " + path.get_file())


## opens the panorama picker for the selected sky.
func _open_sky_texture_dialog() -> void:
	if _selected == null or not (_selected is KitSky):
		_set_status("select a skybox first")
		return
	_open_dialog("texture", "sky panorama",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; sky panoramas"]))


## adds a decal at the last picked spot.
func _add_decal() -> void:
	if _world == null:
		return
	var decal := KitDecal.new()
	decal.name = _unique_name("Decal")
	decal.size = Vector2(
		maxf(_parse_list_edit(_decal_size_edits, 0, 2.0), 0.05),
		maxf(_parse_list_edit(_decal_size_edits, 1, 2.0), 0.05))
	decal.texture_resolution = clampi(
		int(round(_parse_edit(_decal_resolution_edit, 0.0))), 0, 4096)
	decal.texture_tiling = maxf(_parse_edit(_decal_tiling_edit, 1.0), 0.01)
	decal.opacity = clampf(_parse_edit(_decal_opacity_edit, 1.0), 0.0, 1.0)
	decal.position = _last_pick + Vector3(0.0, 0.015, 0.0)
	_push_undo()
	_world.add_child(decal)
	decal.owner = _world
	_select(decal)
	_mark_dirty()
	_set_status("added " + str(decal.name))


## opens the texture picker for the selected particle effect.
func _open_particle_texture_dialog() -> void:
	if _selected == null or not (_selected is KitParticles):
		_set_status("select a particle effect first")
		return
	_open_dialog("texture", "particle texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; particle textures"]))


## old name kept for callers that still ask for the particle decal picker.
func _open_particle_decal_dialog() -> void:
	_open_particle_texture_dialog()


## opens the file picker for the selected sky actor's model.
func _open_jet_model_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_open_dialog("jet_model", "sky actor model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## copies a model file into the project and puts it on the selected sky actor.
func _apply_jet_model_file(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var ext := path.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("actor model must be .glb, .gltf or .obj")
		return
	var dest := _copy_into_dir(path, "res://assets/models")
	if dest.is_empty():
		_set_status("could not import the actor model")
		return
	if ext == "obj":
		_copy_obj_companions(path)
	elif ext == "gltf":
		_copy_gltf_companions(path)
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.model_path = dest
	if _piece_actor_model_edit != null:
		_piece_actor_model_edit.text = dest
	_mark_dirty()
	_refresh_point_markers()
	_set_status("actor model set to " + dest.get_file())


## clears the selected sky actor's model file.
func _clear_actor_model() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.model_path = ""
	if _piece_actor_model_edit != null:
		_piece_actor_model_edit.text = ""
	_mark_dirty()
	_refresh_point_markers()
	_set_status("cleared the actor model")


## opens the file picker for the selected sky actor's sound.
func _open_actor_sound_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_open_dialog("actor_sound", "sky actor sound",
		PackedStringArray(["*.ogg, *.wav, *.mp3 ; sounds"]))


## copies a sound file into the project and puts it on the selected sky actor.
func _apply_actor_sound_file(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var ext := path.get_extension().to_lower()
	if ext != "ogg" and ext != "wav" and ext != "mp3":
		_set_status("actor sound must be .ogg, .wav or .mp3")
		return
	var dest := _copy_into_dir(path, "res://assets/sounds")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.sound_path = dest
	if _piece_actor_sound_edit != null:
		_piece_actor_sound_edit.text = dest
	_mark_dirty()
	_set_status("actor sound set to " + dest.get_file())


## clears the selected sky actor's sound file.
func _clear_actor_sound() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.sound_path = ""
	if _piece_actor_sound_edit != null:
		_piece_actor_sound_edit.text = ""
	_mark_dirty()
	_set_status("cleared the actor sound")


## opens the file picker for the selected sky actor's afterburner texture.
func _open_actor_afterburner_texture_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_open_dialog("actor_afterburner_texture", "afterburner texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## copies an image into the project and puts it on the selected sky actor's
## afterburner particles.
func _apply_actor_afterburner_texture(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var ext := path.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("afterburner texture must be .jpg, .png or .webp")
		return
	var dest := _copy_into_dir(path, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.afterburner_texture_path = dest
	if _piece_actor_ab_tex_edit != null:
		_piece_actor_ab_tex_edit.text = dest
	_mark_dirty()
	_set_status("afterburner texture set to " + dest.get_file())


## clears the afterburner texture on the selected sky actor.
func _clear_actor_afterburner_texture() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.afterburner_texture_path = ""
	if _piece_actor_ab_tex_edit != null:
		_piece_actor_ab_tex_edit.text = ""
	_mark_dirty()
	_set_status("cleared the afterburner texture")


## opens the file picker for the selected sky actor's tracer texture.
func _open_actor_tracer_texture_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_open_dialog("actor_tracer_texture", "tracer texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## copies an image into the project and puts it on the selected sky actor's
## tracer rounds.
func _apply_actor_tracer_texture(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var ext := path.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("tracer texture must be .jpg, .png or .webp")
		return
	var dest := _copy_into_dir(path, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.tracer_texture_path = dest
	if _piece_actor_tracer_tex_edit != null:
		_piece_actor_tracer_tex_edit.text = dest
	_mark_dirty()
	_set_status("tracer texture set to " + dest.get_file())


## clears the tracer texture on the selected sky actor.
func _clear_actor_tracer_texture() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.tracer_texture_path = ""
	if _piece_actor_tracer_tex_edit != null:
		_piece_actor_tracer_tex_edit.text = ""
	_mark_dirty()
	_set_status("cleared the tracer texture")


## opens the file picker for the selected sky actor's explosion texture.
func _open_actor_blast_texture_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_open_dialog("actor_blast_texture", "explosion texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## copies an image into the project and puts it on the selected sky actor's
## explosion particles.
func _apply_actor_blast_texture(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var ext := path.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("explosion texture must be .jpg, .png or .webp")
		return
	var dest := _copy_into_dir(path, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.blast_texture_path = dest
	if _piece_actor_blast_tex_edit != null:
		_piece_actor_blast_tex_edit.text = dest
	_mark_dirty()
	_set_status("explosion texture set to " + dest.get_file())


## clears the explosion texture on the selected sky actor.
func _clear_actor_blast_texture() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	var actor := _selected as KitSkyActor
	actor.blast_texture_path = ""
	if _piece_actor_blast_tex_edit != null:
		_piece_actor_blast_tex_edit.text = ""
	_mark_dirty()
	_set_status("cleared the explosion texture")


## opens the image picker for the selected UI element.
func _open_ui_texture_dialog() -> void:
	if _selected == null or not (_selected is KitUIElement):
		_set_status("select a UI element first")
		return
	_open_dialog("ui_texture", "UI image",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## copies an image into the project and puts it on the selected UI element.
func _apply_ui_texture(path: String) -> void:
	if _selected == null or not (_selected is KitUIElement):
		return
	var ext := path.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("UI image must be .jpg, .png or .webp")
		return
	var dest := _copy_into_dir(path, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var element := _selected as KitUIElement
	element.texture_path = dest
	if _piece_ui_texture_edit != null:
		_piece_ui_texture_edit.text = dest
	_mark_dirty()
	_set_status("UI image set to " + dest.get_file())


## clears the image on the selected UI element.
func _clear_ui_texture() -> void:
	if _selected == null or not (_selected is KitUIElement):
		_set_status("select a UI element first")
		return
	_push_undo()
	var element := _selected as KitUIElement
	element.texture_path = ""
	if _piece_ui_texture_edit != null:
		_piece_ui_texture_edit.text = ""
	_mark_dirty()
	_set_status("cleared the UI image")


## opens the picker for a saved actor definition file.
func _open_actor_file_dialog() -> void:
	_open_dialog("actor_file", "load actor file",
		PackedStringArray(["*.json ; actor files"]))


## reads an actor definition into the selected sky actor.
func _apply_actor_file(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_push_undo()
	if not (_selected as KitSkyActor).load_actor_file(path):
		_set_status("could not read actor " + path.get_file())
		return
	# refresh the fields from the loaded actor, so the panel shows what was
	# read and a later apply does not write the old values back over it.
	_update_selection_ui()
	_mark_dirty()
	_refresh_point_markers()
	_set_status("loaded actor " + path.get_file())


## opens the save dialog for the selected sky actor as a definition file.
func _open_save_actor_dialog() -> void:
	if _selected == null or not (_selected is KitSkyActor):
		_set_status("select a sky actor first")
		return
	_apply_transform()
	_dialog_action = "save_actor_file"
	if _file_dialog != null:
		_file_dialog.title = "save actor file"
		_file_dialog.filters = PackedStringArray(["*.json ; actor files"])
		_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		_file_dialog.current_file = (_selected as KitSkyActor).name + ".json"
		_file_dialog.popup_centered_ratio(0.8)


## writes the selected sky actor out as a definition file.
func _save_actor_file(path: String) -> void:
	if _selected == null or not (_selected is KitSkyActor):
		return
	var clean := path.strip_edges()
	if clean.is_empty():
		return
	if not clean.begins_with("res://") and not clean.begins_with("user://"):
		clean = ProjectSettings.localize_path(clean)
	if (_selected as KitSkyActor).save_actor_file(clean,
			(_selected as KitSkyActor).name):
		_set_status("saved " + clean.get_file())
	else:
		_set_status("could not save " + clean.get_file())


## opens the texture picker for the selected decal.
func _open_decal_texture_dialog() -> void:
	if _selected == null or not (_selected is KitDecal):
		_set_status("select a decal first")
		return
	_open_dialog("texture", "decal texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; decals"]))


## adds a climbable ladder at the last picked spot.
func _add_ladder() -> void:
	if _world == null:
		return
	var ladder := KitLadder.new()
	ladder.name = _unique_name("Ladder")
	ladder.size = Vector3(
		maxf(_parse_list_edit(_ladder_size_edits, 0, 1.2), 0.2),
		maxf(_parse_list_edit(_ladder_size_edits, 1, 4.0), 0.5),
		maxf(_parse_list_edit(_ladder_size_edits, 2, 0.3), 0.05))
	ladder.climb_speed = maxf(_parse_edit(_ladder_speed_edit, 4.0), 0.5)
	ladder.position = _last_pick
	_push_undo()
	_world.add_child(ladder)
	ladder.owner = _world
	_select(ladder)
	_mark_dirty()
	_set_status("added " + str(ladder.name))


## adds a rideable vehicle platform at the last picked spot.
func _add_vehicle() -> void:
	if _world == null:
		return
	var vehicle := KitVehicle.new()
	vehicle.name = _unique_name("Vehicle")
	vehicle.size = Vector3(
		maxf(_parse_list_edit(_vehicle_size_edits, 0, 2.0), 0.2),
		maxf(_parse_list_edit(_vehicle_size_edits, 1, 1.0), 0.2),
		maxf(_parse_list_edit(_vehicle_size_edits, 2, 4.0), 0.2))
	vehicle.drive_speed = maxf(_parse_edit(_vehicle_speed_edit, 4.0), 0.0)
	vehicle.travel_distance = maxf(_parse_edit(_vehicle_travel_edit, 6.0), 0.0)
	vehicle.position = _last_pick
	_push_undo()
	_world.add_child(vehicle)
	vehicle.owner = _world
	_select(vehicle)
	_mark_dirty()
	_set_status("added " + str(vehicle.name))


## adds a particle effect at the last picked spot.
func _add_particles() -> void:
	if _world == null:
		return
	var particles := KitParticles.new()
	particles.name = _unique_name("Particles")
	var effect_index := _fx_effect_opt.selected
	particles.set("effect", effect_index)
	var defaults := KitParticles.defaults_for(effect_index)
	for key in defaults.keys():
		particles.set(str(key), defaults[key])
	particles.position = _last_pick
	_push_undo()
	_world.add_child(particles)
	particles.owner = _world
	_select(particles)
	_mark_dirty()
	_set_status("added " + str(particles.name))


## drops a blank sky actor high over the picked spot. it stays empty until a
## model, sound or afterburner file is chosen on the piece tab.
func _add_sky_actor() -> void:
	if _world == null:
		return
	var actor := KitSkyActor.new()
	actor.name = _unique_name("SkyActor")
	actor.position = _last_pick + Vector3(0.0, 18.0, 0.0)
	_push_undo()
	_world.add_child(actor)
	actor.owner = _world
	_select(actor)
	_mark_dirty()
	_refresh_point_markers()
	_set_status("added blank sky actor; pick a model file on the piece tab")


## drops a blank behavior at the last picked spot. the designer gives it an
## event, an action and signal names on the piece tab. it only runs in play.
func _add_behavior() -> void:
	if _world == null:
		return
	var behavior := KitBehavior.new()
	behavior.name = _unique_name("Behavior")
	behavior.position = _last_pick
	_push_undo()
	_world.add_child(behavior)
	behavior.owner = _world
	_select(behavior)
	_mark_dirty()
	_set_status("added a behavior; pick its event, action and signals on the piece tab")


## drops a blank effect at the last picked spot. give it a shape to dress
## itself, or a target name to dress another node, then tune its modules.
func _add_fx() -> void:
	if _world == null:
		return
	var fx := KitFX.new()
	fx.name = _unique_name("Effect")
	fx.position = _last_pick
	_push_undo()
	_world.add_child(fx)
	fx.owner = _world
	_select(fx)
	_mark_dirty()
	_set_status("added an effect; give it a shape or a target, then tune its modules")


## drops a blank UI element marker. place it in screen space on the piece tab,
## pick its kind, and a button will fire its signal when pressed in play.
func _add_ui_element() -> void:
	if _world == null:
		return
	var element := KitUIElement.new()
	element.name = _unique_name("UIElement")
	element.position = _last_pick
	_push_undo()
	_world.add_child(element)
	element.owner = _world
	_select(element)
	_mark_dirty()
	_set_status("added a UI element; set its kind, text and screen place on the piece tab")


## drops a blank sequence. write its timeline on the piece tab; it plays as a
## cutscene or event when it starts, hears its signal, or is touched.
func _add_sequence() -> void:
	if _world == null:
		return
	var sequence := KitSequence.new()
	sequence.name = _unique_name("Sequence")
	sequence.position = _last_pick
	_push_undo()
	_world.add_child(sequence)
	sequence.owner = _world
	_select(sequence)
	_mark_dirty()
	_set_status("added a sequence; write its timeline on the piece tab")


## drops a blank NPC at the last picked spot. pick what it does and where it
## walks on the piece tab; it wears a model or a plain capsule.
func _add_npc() -> void:
	if _world == null:
		return
	var npc := KitNPC.new()
	npc.name = _unique_name("NPC")
	npc.position = _last_pick
	_push_undo()
	_world.add_child(npc)
	npc.owner = _world
	_select(npc)
	_mark_dirty()
	_set_status("added an NPC; pick its behavior and points on the piece tab")


## drops a blank audio node at the last picked spot. pick the file and how it
## plays on the piece tab; it sounds on its own, on a signal, or both.
func _add_audio() -> void:
	if _world == null:
		return
	var audio := KitAudio.new()
	audio.name = _unique_name("Audio")
	audio.position = _last_pick
	_push_undo()
	_world.add_child(audio)
	audio.owner = _world
	_select(audio)
	_mark_dirty()
	_set_status("added an audio node; pick its file and how it plays on the piece tab")


## drops a blank spawner at the last picked spot. pick the prefab and the count
## on the piece tab; it makes copies when it starts, hears its signal, or is touched.
func _add_spawner() -> void:
	if _world == null:
		return
	var spawner := KitSpawner.new()
	spawner.name = _unique_name("Spawner")
	spawner.position = _last_pick
	_push_undo()
	_world.add_child(spawner)
	spawner.owner = _world
	_select(spawner)
	_mark_dirty()
	_set_status("added a spawner; pick its prefab and count on the piece tab")


## drops a health node at the last picked spot. give it a pool, a way to be hurt
## and a death on the piece tab; anything can wear it.
func _add_health() -> void:
	if _world == null:
		return
	var health := KitHealth.new()
	health.name = _unique_name("Health")
	health.position = _last_pick
	_push_undo()
	_world.add_child(health)
	health.owner = _world
	_select(health)
	_mark_dirty()
	_set_status("added a health node; set its pool and signals on the piece tab")


## opens the drop picker for the selected health node.
func _open_health_drop_dialog() -> void:
	if _selected == null or not (_selected is KitHealth):
		_set_status("select a health node first")
		return
	_open_dialog("health_drop", "drop scene",
		PackedStringArray(["*.tscn ; scenes"]))


## copies a drop scene into the project and puts it on the selected health node.
func _apply_health_drop(path: String) -> void:
	if _selected == null or not (_selected is KitHealth):
		return
	if path.get_extension().to_lower() != "tscn":
		_set_status("drop must be a .tscn scene")
		return
	var dest := _copy_into_dir(path, "res://data/prefabs")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var health := _selected as KitHealth
	health.drop_on_death = dest
	if _piece_health_drop_edit != null:
		_piece_health_drop_edit.text = dest
	_mark_dirty()
	_set_status("drop set to " + dest.get_file())


## clears the selected health node's drop.
func _clear_health_drop() -> void:
	if _selected == null or not (_selected is KitHealth):
		_set_status("select a health node first")
		return
	_push_undo()
	var health := _selected as KitHealth
	health.drop_on_death = ""
	if _piece_health_drop_edit != null:
		_piece_health_drop_edit.text = ""
	_mark_dirty()
	_set_status("cleared the drop")


## drops a blank sensor at the last picked spot. name its enter and exit signals
## on the piece tab; it watches the player unless told otherwise.
func _add_sensor() -> void:
	if _world == null:
		return
	var sensor := KitSensor.new()
	sensor.name = _unique_name("Sensor")
	sensor.position = _last_pick
	_push_undo()
	_world.add_child(sensor)
	sensor.owner = _world
	_select(sensor)
	_mark_dirty()
	_set_status("added a sensor; name its enter and exit signals on the piece tab")


## drops a blank pickup at the last picked spot. choose its gift and its sound
## on the piece tab; it collects when the right thing walks into it.
func _add_pickup() -> void:
	if _world == null:
		return
	var pickup := KitPickup.new()
	pickup.name = _unique_name("Pickup")
	pickup.position = _last_pick
	_push_undo()
	_world.add_child(pickup)
	pickup.owner = _world
	_select(pickup)
	_mark_dirty()
	_set_status("added a pickup; choose its gift and its sound on the piece tab")


## drops a blank camera at the last picked spot. pick its mode, target and how
## it moves on the piece tab; any named signal can cut the view to it.
func _add_camera() -> void:
	if _world == null:
		return
	var camera := KitCamera.new()
	camera.name = _unique_name("Camera")
	camera.position = _last_pick
	_push_undo()
	_world.add_child(camera)
	camera.owner = _world
	_select(camera)
	_mark_dirty()
	_set_status("added a camera; pick its mode and target on the piece tab")


## drops a blank flow director at the last picked spot. write its signal-to-phase
## mapping on the piece tab; it keeps the game's phases straight while live.
func _add_flow() -> void:
	if _world == null:
		return
	var flow := KitFlow.new()
	flow.name = _unique_name("Flow")
	flow.position = _last_pick
	_push_undo()
	_world.add_child(flow)
	flow.owner = _world
	_select(flow)
	_mark_dirty()
	_set_status("added a flow director; write its phase mapping on the piece tab")


## drops a blank projectile at the last picked spot. set its speed, direction and
## punch on the piece tab; a shooter, a spawner or a signal can launch it.
func _add_projectile() -> void:
	if _world == null:
		return
	var shot := KitProjectile.new()
	shot.name = _unique_name("Projectile")
	shot.position = _last_pick
	_push_undo()
	_world.add_child(shot)
	shot.owner = _world
	_select(shot)
	_mark_dirty()
	_set_status("added a projectile; set its speed and direction on the piece tab")


## drops a blank shooter at the last picked spot. point it at a projectile prefab
## on the piece tab; it fires on its own, on a signal, or on a rhythm.
func _add_shooter() -> void:
	if _world == null:
		return
	var shooter := KitShooter.new()
	shooter.name = _unique_name("Shooter")
	shooter.position = _last_pick
	_push_undo()
	_world.add_child(shooter)
	shooter.owner = _world
	_select(shooter)
	_mark_dirty()
	_set_status("added a shooter; pick its projectile prefab on the piece tab")


## drops a hazard at the last picked spot. set its burn and rhythm on the piece
## tab; it hurts whatever stands inside while the map is live.
func _add_hazard() -> void:
	if _world == null:
		return
	var hazard := KitHazard.new()
	hazard.name = _unique_name("Hazard")
	hazard.position = _last_pick
	_push_undo()
	_world.add_child(hazard)
	hazard.owner = _world
	_select(hazard)
	_mark_dirty()
	_set_status("added a hazard; set its burn and rhythm on the piece tab")


## drops a teleport at the last picked spot. name its destination node on the
## piece tab; whatever walks in is moved there while the map is live.
func _add_teleport() -> void:
	if _world == null:
		return
	var warp := KitTeleport.new()
	warp.name = _unique_name("Teleport")
	warp.position = _last_pick
	_push_undo()
	_world.add_child(warp)
	warp.owner = _world
	_select(warp)
	_mark_dirty()
	_set_status("added a teleport; name its destination node on the piece tab")


## drops a moving platform at the last picked spot. set its two ends, speed and
## rest on the piece tab; it travels between them and carries whatever rides it.
func _add_platform() -> void:
	if _world == null:
		return
	var platform := KitPlatform.new()
	platform.name = _unique_name("Platform")
	platform.position = _last_pick
	_push_undo()
	_world.add_child(platform)
	platform.owner = _world
	_select(platform)
	_mark_dirty()
	_set_status("added a platform; set its two ends and speed on the piece tab")


## drops a door at the last picked spot. set where it slides and the signals
## that move it on the piece tab; it blocks the way until told otherwise.
func _add_door() -> void:
	if _world == null:
		return
	var door := KitDoor.new()
	door.name = _unique_name("Door")
	door.position = _last_pick
	_push_undo()
	_world.add_child(door)
	door.owner = _world
	_select(door)
	_mark_dirty()
	_set_status("added a door; set where it slides and its signals on the piece tab")


## drops a dialog at the last picked spot. write its lines and pick how it opens
## and moves on the piece tab; it speaks when a signal tells it to.
func _add_dialog() -> void:
	if _world == null:
		return
	var dialog := KitDialog.new()
	dialog.name = _unique_name("Dialog")
	dialog.position = _last_pick
	_push_undo()
	_world.add_child(dialog)
	dialog.owner = _world
	_select(dialog)
	_mark_dirty()
	_set_status("added a dialog; write its lines on the piece tab")


## drops a weapon at the last picked spot. point it at a projectile prefab on
## the piece tab; the fire button launches shots from the player's eye.
func _add_weapon() -> void:
	if _world == null:
		return
	var weapon := KitWeapon.new()
	weapon.name = _unique_name("Weapon")
	weapon.position = _last_pick
	_push_undo()
	_world.add_child(weapon)
	weapon.owner = _world
	_select(weapon)
	_mark_dirty()
	_set_status("added a weapon; pick its projectile prefab on the piece tab")


## drops a heal zone at the last picked spot. set its mend and rhythm on the
## piece tab; it restores health to whatever stands inside while the map is live.
func _add_heal() -> void:
	if _world == null:
		return
	var heal := KitHeal.new()
	heal.name = _unique_name("Heal")
	heal.position = _last_pick
	_push_undo()
	_world.add_child(heal)
	heal.owner = _world
	_select(heal)
	_mark_dirty()
	_set_status("added a heal zone; set its mend and rhythm on the piece tab")


## drops a checkpoint at the last picked spot. it remembers the spot when the
## player touches it and puts them back there when they die.
func _add_checkpoint() -> void:
	if _world == null:
		return
	var checkpoint := KitCheckpoint.new()
	checkpoint.name = _unique_name("Checkpoint")
	checkpoint.position = _last_pick
	_push_undo()
	_world.add_child(checkpoint)
	checkpoint.owner = _world
	_select(checkpoint)
	_mark_dirty()
	_set_status("added a checkpoint; set its signals on the piece tab")


## drops a breakable at the last picked spot. it is a solid body with health,
## so shots and hazards can wear it down and shatter it.
func _add_breakable() -> void:
	if _world == null:
		return
	var breakable := KitBreakable.new()
	breakable.name = _unique_name("Breakable")
	breakable.position = _last_pick
	_push_undo()
	_world.add_child(breakable)
	breakable.owner = _world
	_select(breakable)
	_mark_dirty()
	_set_status("added a breakable; set its strength and size on the piece tab")


## drops a player health piece at the last picked spot. it fastens a pool onto
## the player while the map is live, so the things that hurt other things can
## hurt them too, and it announces every blow and the last with a signal.
func _add_player_health() -> void:
	if _world == null:
		return
	var piece := KitPlayerHealth.new()
	piece.name = _unique_name("PlayerHealth")
	piece.position = _last_pick
	_push_undo()
	_world.add_child(piece)
	piece.owner = _world
	_select(piece)
	_mark_dirty()
	_set_status("added a player health piece; set its pool and signals on the piece tab")


## opens the drop picker for the selected breakable.
func _open_breakable_drop_dialog() -> void:
	if _selected == null or not (_selected is KitBreakable):
		_set_status("select a breakable first")
		return
	_open_dialog("breakable_drop", "drop scene",
		PackedStringArray(["*.tscn ; scenes"]))


## copies a drop scene into the project and puts it on the selected breakable.
func _apply_breakable_drop(path: String) -> void:
	if _selected == null or not (_selected is KitBreakable):
		return
	if path.get_extension().to_lower() != "tscn":
		_set_status("drop must be a .tscn scene")
		return
	var dest := _copy_into_dir(path, "res://data/prefabs")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var breakable := _selected as KitBreakable
	breakable.drop_on_break = dest
	if _piece_breakable_drop_edit != null:
		_piece_breakable_drop_edit.text = dest
	_mark_dirty()
	_set_status("drop set to " + dest.get_file())


## clears the selected breakable's drop.
func _clear_breakable_drop() -> void:
	if _selected == null or not (_selected is KitBreakable):
		_set_status("select a breakable first")
		return
	_push_undo()
	var breakable := _selected as KitBreakable
	breakable.drop_on_break = ""
	if _piece_breakable_drop_edit != null:
		_piece_breakable_drop_edit.text = ""
	_mark_dirty()
	_set_status("cleared the drop")


## opens the prefab picker for the selected weapon.
func _open_weapon_prefab_dialog() -> void:
	if _selected == null or not (_selected is KitWeapon):
		_set_status("select a weapon first")
		return
	_open_dialog("weapon_prefab", "projectile prefab",
		PackedStringArray(["*.tscn ; scenes"]))


## copies a projectile prefab into the project and puts it on the selected weapon.
func _apply_weapon_prefab(path: String) -> void:
	if _selected == null or not (_selected is KitWeapon):
		return
	if path.get_extension().to_lower() != "tscn":
		_set_status("prefab must be a .tscn scene")
		return
	var dest := _copy_into_dir(path, "res://data/prefabs")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var weapon := _selected as KitWeapon
	weapon.projectile_path = dest
	if _piece_weapon_prefab_edit != null:
		_piece_weapon_prefab_edit.text = dest
	_mark_dirty()
	_set_status("prefab set to " + dest.get_file())


## clears the selected weapon's prefab.
func _clear_weapon_prefab() -> void:
	if _selected == null or not (_selected is KitWeapon):
		_set_status("select a weapon first")
		return
	_push_undo()
	var weapon := _selected as KitWeapon
	weapon.projectile_path = ""
	if _piece_weapon_prefab_edit != null:
		_piece_weapon_prefab_edit.text = ""
	_mark_dirty()
	_set_status("cleared the prefab")


## opens the fire-sound picker for the selected weapon.
func _open_weapon_sound_dialog() -> void:
	if _selected == null or not (_selected is KitWeapon):
		_set_status("select a weapon first")
		return
	_open_dialog("weapon_sound", "fire sound",
		PackedStringArray(["*.ogg, *.wav, *.mp3 ; sounds"]))


## copies a fire sound into the project and puts it on the selected weapon.
func _apply_weapon_sound(path: String) -> void:
	if _selected == null or not (_selected is KitWeapon):
		return
	var ext := path.get_extension().to_lower()
	if ext != "ogg" and ext != "wav" and ext != "mp3":
		_set_status("sound must be .ogg, .wav or .mp3")
		return
	var dest := _copy_into_dir(path, "res://assets/sounds")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var weapon := _selected as KitWeapon
	weapon.fire_sound = dest
	if _piece_weapon_sound_edit != null:
		_piece_weapon_sound_edit.text = dest
	_mark_dirty()
	_set_status("fire sound set to " + dest.get_file())


## clears the selected weapon's fire sound.
func _clear_weapon_sound() -> void:
	if _selected == null or not (_selected is KitWeapon):
		_set_status("select a weapon first")
		return
	_push_undo()
	var weapon := _selected as KitWeapon
	weapon.fire_sound = ""
	if _piece_weapon_sound_edit != null:
		_piece_weapon_sound_edit.text = ""
	_mark_dirty()
	_set_status("cleared the fire sound")


## opens the impact-sound picker for the selected projectile.
func _open_projectile_sound_dialog() -> void:
	if _selected == null or not (_selected is KitProjectile):
		_set_status("select a projectile first")
		return
	_open_dialog("projectile_sound", "impact sound",
		PackedStringArray(["*.ogg, *.wav, *.mp3 ; sounds"]))


## copies an impact sound into the project and puts it on the selected projectile.
func _apply_projectile_sound(path: String) -> void:
	if _selected == null or not (_selected is KitProjectile):
		return
	var ext := path.get_extension().to_lower()
	if ext != "ogg" and ext != "wav" and ext != "mp3":
		_set_status("sound must be .ogg, .wav or .mp3")
		return
	var dest := _copy_into_dir(path, "res://assets/sounds")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var shot := _selected as KitProjectile
	shot.impact_sound = dest
	if _piece_projectile_impact_sound_edit != null:
		_piece_projectile_impact_sound_edit.text = dest
	_mark_dirty()
	_set_status("impact sound set to " + dest.get_file())


## clears the selected projectile's impact sound.
func _clear_projectile_sound() -> void:
	if _selected == null or not (_selected is KitProjectile):
		_set_status("select a projectile first")
		return
	_push_undo()
	var shot := _selected as KitProjectile
	shot.impact_sound = ""
	if _piece_projectile_impact_sound_edit != null:
		_piece_projectile_impact_sound_edit.text = ""
	_mark_dirty()
	_set_status("cleared the impact sound")


## opens the prefab picker for the selected shooter.
func _open_shooter_prefab_dialog() -> void:
	if _selected == null or not (_selected is KitShooter):
		_set_status("select a shooter first")
		return
	_open_dialog("shooter_prefab", "projectile prefab",
		PackedStringArray(["*.tscn ; scenes"]))


## copies a projectile prefab into the project and puts it on the selected shooter.
func _apply_shooter_prefab(path: String) -> void:
	if _selected == null or not (_selected is KitShooter):
		return
	if path.get_extension().to_lower() != "tscn":
		_set_status("prefab must be a .tscn scene")
		return
	var dest := _copy_into_dir(path, "res://data/prefabs")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var shooter := _selected as KitShooter
	shooter.projectile_path = dest
	if _piece_shooter_prefab_edit != null:
		_piece_shooter_prefab_edit.text = dest
	_mark_dirty()
	_set_status("prefab set to " + dest.get_file())


## clears the selected shooter's prefab.
func _clear_shooter_prefab() -> void:
	if _selected == null or not (_selected is KitShooter):
		_set_status("select a shooter first")
		return
	_push_undo()
	var shooter := _selected as KitShooter
	shooter.projectile_path = ""
	if _piece_shooter_prefab_edit != null:
		_piece_shooter_prefab_edit.text = ""
	_mark_dirty()
	_set_status("cleared the prefab")


## opens the sound picker for the selected pickup.
func _open_pickup_sound_dialog() -> void:
	if _selected == null or not (_selected is KitPickup):
		_set_status("select a pickup first")
		return
	_open_dialog("pickup_sound", "pickup sound",
		PackedStringArray(["*.ogg, *.wav, *.mp3 ; sounds"]))


## copies a sound into the project and puts it on the selected pickup.
func _apply_pickup_sound(path: String) -> void:
	if _selected == null or not (_selected is KitPickup):
		return
	var ext := path.get_extension().to_lower()
	if ext != "ogg" and ext != "wav" and ext != "mp3":
		_set_status("sound must be .ogg, .wav or .mp3")
		return
	var dest := _copy_into_dir(path, "res://assets/sounds")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var pickup := _selected as KitPickup
	pickup.sound_path = dest
	if _piece_pickup_sound_edit != null:
		_piece_pickup_sound_edit.text = dest
	_mark_dirty()
	_set_status("pickup sound set to " + dest.get_file())


## clears the selected pickup's sound.
func _clear_pickup_sound() -> void:
	if _selected == null or not (_selected is KitPickup):
		_set_status("select a pickup first")
		return
	_push_undo()
	var pickup := _selected as KitPickup
	pickup.sound_path = ""
	if _piece_pickup_sound_edit != null:
		_piece_pickup_sound_edit.text = ""
	_mark_dirty()
	_set_status("cleared the pickup sound")


## opens the prefab picker for the selected spawner.
func _open_spawner_prefab_dialog() -> void:
	if _selected == null or not (_selected is KitSpawner):
		_set_status("select a spawner first")
		return
	_open_dialog("spawner_prefab", "prefab scene",
		PackedStringArray(["*.tscn ; scenes"]))


## copies a prefab scene into the project and puts it on the selected spawner.
func _apply_spawner_prefab(path: String) -> void:
	if _selected == null or not (_selected is KitSpawner):
		return
	if path.get_extension().to_lower() != "tscn":
		_set_status("prefab must be a .tscn scene")
		return
	var dest := _copy_into_dir(path, "res://data/prefabs")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var spawner := _selected as KitSpawner
	spawner.prefab_path = dest
	if _piece_spawner_prefab_edit != null:
		_piece_spawner_prefab_edit.text = dest
	_mark_dirty()
	_set_status("prefab set to " + dest.get_file())


## clears the selected spawner's prefab.
func _clear_spawner_prefab() -> void:
	if _selected == null or not (_selected is KitSpawner):
		_set_status("select a spawner first")
		return
	_push_undo()
	var spawner := _selected as KitSpawner
	spawner.prefab_path = ""
	if _piece_spawner_prefab_edit != null:
		_piece_spawner_prefab_edit.text = ""
	_mark_dirty()
	_set_status("cleared the prefab")


## opens the sound picker for the selected audio node.
func _open_audio_stream_dialog() -> void:
	if _selected == null or not (_selected is KitAudio):
		_set_status("select an audio node first")
		return
	_open_dialog("audio_stream", "sound file",
		PackedStringArray(["*.ogg, *.wav, *.mp3 ; sounds"]))


## copies a sound into the project and puts it on the selected audio node.
func _apply_audio_stream(path: String) -> void:
	if _selected == null or not (_selected is KitAudio):
		return
	var ext := path.get_extension().to_lower()
	if ext != "ogg" and ext != "wav" and ext != "mp3":
		_set_status("sound must be .ogg, .wav or .mp3")
		return
	var dest := _copy_into_dir(path, "res://assets/sounds")
	if dest.is_empty():
		_set_status("could not read " + path.get_file())
		return
	_push_undo()
	var audio := _selected as KitAudio
	audio.stream_path = dest
	if _piece_audio_stream_edit != null:
		_piece_audio_stream_edit.text = dest
	_mark_dirty()
	_set_status("sound set to " + dest.get_file())


## clears the selected audio node's sound.
func _clear_audio_stream() -> void:
	if _selected == null or not (_selected is KitAudio):
		_set_status("select an audio node first")
		return
	_push_undo()
	var audio := _selected as KitAudio
	audio.stream_path = ""
	if _piece_audio_stream_edit != null:
		_piece_audio_stream_edit.text = ""
	_mark_dirty()
	_set_status("cleared the sound")


## opens the model picker for the selected NPC.
func _open_npc_model_dialog() -> void:
	if _selected == null or not (_selected is KitNPC):
		_set_status("select an NPC first")
		return
	_open_dialog("npc_model", "NPC model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## copies a model into the project and puts it on the selected NPC.
func _apply_npc_model(path: String) -> void:
	if _selected == null or not (_selected is KitNPC):
		return
	var ext := path.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("NPC model must be .glb, .gltf or .obj")
		return
	var dest := _copy_into_dir(path, "res://assets/models")
	if dest.is_empty():
		_set_status("could not import the NPC model")
		return
	if ext == "obj":
		_copy_obj_companions(path)
	elif ext == "gltf":
		_copy_gltf_companions(path)
	_push_undo()
	var npc := _selected as KitNPC
	npc.model_path = dest
	if _piece_npc_model_edit != null:
		_piece_npc_model_edit.text = dest
	_mark_dirty()
	_set_status("NPC model set to " + dest.get_file())


## clears the selected NPC's model.
func _clear_npc_model() -> void:
	if _selected == null or not (_selected is KitNPC):
		_set_status("select an NPC first")
		return
	_push_undo()
	var npc := _selected as KitNPC
	npc.model_path = ""
	if _piece_npc_model_edit != null:
		_piece_npc_model_edit.text = ""
	_mark_dirty()
	_set_status("cleared the NPC model")


## adds a sculptable terrain patch at the last picked spot.
func _add_terrain() -> void:
	if _world == null:
		return
	var terrain := KitTerrain.new()
	terrain.name = _unique_name("Terrain")
	terrain.resolution = maxi(int(round(_parse_edit(_terrain_cells_edit, 16.0))), 2)
	terrain.size = Vector3(
		maxf(_parse_list_edit(_terrain_size_edits, 0, 16.0), 0.5),
		maxf(_parse_list_edit(_terrain_size_edits, 1, 4.0), 0.1),
		maxf(_parse_list_edit(_terrain_size_edits, 2, 16.0), 0.5))
	terrain.position = _last_pick
	_push_undo()
	_world.add_child(terrain)
	terrain.owner = _world
	_select(terrain)
	_mark_dirty()
	_set_status("added " + str(terrain.name))


## reads the brush fields into the live brush settings.
func _read_brush_fields() -> void:
	_brush_radius = clampf(_parse_edit(_brush_radius_edit, 2.0), 0.1, 64.0)
	_brush_strength = clampf(_parse_edit(_brush_strength_edit, 0.08), 0.001, 1.0)
	if _brush_mode_opt != null:
		_brush_mode = _brush_mode_opt.selected


## switches the sculpt brush on or off.
func _on_sculpt_toggled() -> void:
	_sculpt_enabled = _sculpt_btn.button_pressed
	_sculpt_btn.text = "sculpt on" if _sculpt_enabled else "sculpt off"
	_sculpt_active = false
	_set_status("sculpt " + ("on" if _sculpt_enabled else "off"))


## applies the sculpt brush at a screen position, when a terrain is selected.
func _sculpt_at(screen_pos: Vector2) -> bool:
	if not _sculpt_enabled or _selected == null or not is_instance_valid(_selected):
		return false
	if not (_selected is KitTerrain):
		_set_status("select a terrain to sculpt")
		return false
	if bool(_selected.get_meta("ws_locked", false)):
		_set_status("that piece is locked")
		return false
	if _camera == null:
		return false
	var terrain := _selected as KitTerrain
	_read_brush_fields()
	var from := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	var space := _editor_space()
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 500.0)
	query.collision_mask = 1
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider: Node = hit["collider"] as Node
	var node := collider
	while node != null:
		if node == terrain:
			var local_point := terrain.to_local(hit["position"] as Vector3)
			if terrain.sculpt(local_point, _brush_radius, _brush_strength,
					_brush_mode):
				_mark_dirty()
			return true
		if node == _world:
			break
		node = node.get_parent()
	return false


## adds a point or trigger at the last picked spot.
func _add_point() -> void:
	if _world == null:
		return
	var point := KitPoint.new()
	point.name = _unique_name("Point")
	point.set("kind", _kind_opt.selected)
	var point_id := _id_edit.text.strip_edges()
	if point_id.is_empty():
		_counter += 1
		point_id = "point_%02d" % _counter
	point.set("point_id", point_id)
	point.position = _last_pick
	_push_undo()
	_world.add_child(point)
	point.owner = _world
	_select(point)
	_mark_dirty()
	_set_status("added point %s at %s" % [
		point_id, str(point.position.snapped(Vector3(0.1, 0.1, 0.1))),
	])


## builds the file picker's theme: the engine's normal dialog styling, scaled
## down to the studio's text size and wearing the same Verdana face as the
## panels.
func _build_dialog_theme() -> Theme:
	var dialog_theme := ThemeDB.get_default_theme().duplicate() as Theme
	if dialog_theme == null or _theme == null:
		return _theme
	var font: Font = _theme.default_font
	var types: Array = dialog_theme.get_type_list()
	for raw_type in types:
		var type_name := StringName(str(raw_type))
		if dialog_theme.has_font_size("font_size", type_name):
			dialog_theme.set_font_size("font_size", type_name, DIALOG_FONT)
		if font != null and dialog_theme.has_font("font", type_name):
			dialog_theme.set_font("font", type_name, font)
	if font != null:
		dialog_theme.set_font("title_font", "Window", font)
	dialog_theme.set_font_size("title_font_size", "Window", TITLE_FONT)
	dialog_theme.default_font = font
	dialog_theme.default_font_size = DIALOG_FONT
	return dialog_theme


## opens the file picker for a model.
func _open_import_dialog() -> void:
	_open_dialog("model", "import model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## opens the file picker for a loose physics prop model.
func _open_physics_model_dialog() -> void:
	_open_dialog("physics_model", "import physics prop",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## opens the model picker for the selected ladder.
func _open_ladder_model_dialog() -> void:
	if _selected == null or not (_selected is KitLadder):
		_set_status("select a ladder first")
		return
	_open_dialog("ladder_model", "ladder model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## opens the model picker for the selected vehicle.
func _open_vehicle_model_dialog() -> void:
	if _selected == null or not (_selected is KitVehicle):
		_set_status("select a vehicle first")
		return
	_open_dialog("vehicle_model", "vehicle model",
		PackedStringArray(["*.glb, *.gltf, *.obj ; models"]))


## copies a model into assets/models and puts it on the selected ladder or
## vehicle.
func _apply_selected_model(source: String) -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a piece first")
		return
	var ext := source.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("model must be .glb, .gltf or .obj")
		return
	var dest := _copy_into_dir(source, "res://assets/models")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	if ext == "obj":
		_copy_obj_companions(source)
	elif ext == "gltf":
		_copy_gltf_companions(source)
	_push_undo()
	if _selected is KitLadder:
		(_selected as KitLadder).model_path = dest
	elif _selected is KitVehicle:
		(_selected as KitVehicle).model_path = dest
	else:
		_set_status("select a ladder or vehicle first")
		return
	_mark_dirty()
	_update_selection_ui()
	_set_status("model " + dest.get_file())


## opens the file picker for a texture.
func _open_texture_dialog() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a block or model first")
		return
	_open_dialog("texture", "set texture",
		PackedStringArray(["*.jpg, *.jpeg, *.png, *.webp ; textures"]))


## opens the file picker for a scene to edit.
func _open_scene_dialog() -> void:
	var start_dir := ProjectSettings.globalize_path(_scene_path.get_base_dir())
	if DirAccess.dir_exists_absolute(start_dir):
		_file_dialog.current_dir = start_dir
	_open_dialog("open_scene", "open scene",
		PackedStringArray(["*.tscn, *.scn ; godot scenes"]))


## opens the save-as picker for the edited scene.
func _open_save_as_dialog() -> void:
	if _world == null or _file_dialog == null:
		return
	_dialog_action = "save_scene_as"
	_file_dialog.title = "save scene as"
	_file_dialog.filters = PackedStringArray(["*.tscn ; godot scenes"])
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.current_file = _scene_path.get_file()
	_file_dialog.current_dir = ProjectSettings.globalize_path(_scene_path.get_base_dir())
	_file_dialog.popup_centered_ratio(0.8)


## pops the file picker for one action.
func _open_dialog(action: String, title: String, filters: PackedStringArray,
		file_mode: int = FileDialog.FILE_MODE_OPEN_FILE) -> void:
	if _file_dialog == null:
		return
	_dialog_action = action
	_file_dialog.title = title
	_file_dialog.filters = filters
	_file_dialog.file_mode = file_mode
	_file_dialog.popup_centered_ratio(0.8)


## the file picker answered.
func _on_file_selected(path: String) -> void:
	if _dialog_action == "model":
		_import_model_file(path)
	elif _dialog_action == "ladder_model" or _dialog_action == "vehicle_model":
		_apply_selected_model(path)
	elif _dialog_action == "sky_image":
		_create_skybox_from_image(path)
	elif _dialog_action == "physics_model":
		_import_model_file(path, true)
	elif _dialog_action == "texture":
		_apply_texture_file(path)
	elif _dialog_action == "jet_model":
		_apply_jet_model_file(path)
	elif _dialog_action == "actor_sound":
		_apply_actor_sound_file(path)
	elif _dialog_action == "actor_afterburner_texture":
		_apply_actor_afterburner_texture(path)
	elif _dialog_action == "actor_tracer_texture":
		_apply_actor_tracer_texture(path)
	elif _dialog_action == "ui_texture":
		_apply_ui_texture(path)
	elif _dialog_action == "npc_model":
		_apply_npc_model(path)
	elif _dialog_action == "audio_stream":
		_apply_audio_stream(path)
	elif _dialog_action == "spawner_prefab":
		_apply_spawner_prefab(path)
	elif _dialog_action == "health_drop":
		_apply_health_drop(path)
	elif _dialog_action == "breakable_drop":
		_apply_breakable_drop(path)
	elif _dialog_action == "pickup_sound":
		_apply_pickup_sound(path)
	elif _dialog_action == "projectile_sound":
		_apply_projectile_sound(path)
	elif _dialog_action == "shooter_prefab":
		_apply_shooter_prefab(path)
	elif _dialog_action == "weapon_prefab":
		_apply_weapon_prefab(path)
	elif _dialog_action == "weapon_sound":
		_apply_weapon_sound(path)
	elif _dialog_action == "actor_blast_texture":
		_apply_actor_blast_texture(path)
	elif _dialog_action == "actor_file":
		_apply_actor_file(path)
	elif _dialog_action == "save_actor_file":
		_save_actor_file(path)
	elif _dialog_action == "open_scene":
		if _load_scene(path):
			_set_status("editing " + _scene_path.get_file())
	elif _dialog_action == "save_scene_as":
		_save_scene_as(path)


## copies a model, and whatever it points at, into the project and puts it in
## the room.
##
## glb keeps its textures inside the file. gltf and obj keep them in sibling
## files, so those files are copied too, with their folders, and the copied
## model still finds them.
func _import_model_file(source: String, as_physics: bool = false) -> void:
	if _world == null:
		return
	var ext := source.get_extension().to_lower()
	if ext != "glb" and ext != "gltf" and ext != "obj":
		_set_status("model must be .glb, .gltf or .obj")
		return
	var dest := _copy_into_dir(source, "res://assets/models")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	if ext == "obj":
		_copy_obj_companions(source)
	elif ext == "gltf":
		_copy_gltf_companions(source)
	var prop := KitProp.new()
	prop.name = _unique_name("Model")
	prop.set("model_path", dest)
	prop.position = _last_pick
	if as_physics:
		prop.solid = true
		prop.rigid = true
	_push_undo()
	_world.add_child(prop)
	prop.owner = _world
	_select(prop)
	_mark_dirty()
	var model: Node = null
	if prop.get_child_count(true) > 0:
		model = prop.get_child(0, true)
	if model == null:
		_set_status("imported %s, but no model could be read from it" % dest.get_file())
		return
	_set_status("imported " + dest.get_file())


## brings an obj's .mtl and its diffuse texture along into assets/models.
func _copy_obj_companions(source: String) -> void:
	var text := FileAccess.get_file_as_string(source)
	if text.is_empty():
		return
	var source_dir := source.get_base_dir()
	var seen_mtl := {}
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if not line.begins_with("mtllib "):
			continue
		var mtl_name := line.substr(7).strip_edges()
		if mtl_name.is_empty():
			continue
		var clean_mtl := _safe_relative(mtl_name)
		if clean_mtl.is_empty() or seen_mtl.has(clean_mtl):
			continue
		seen_mtl[clean_mtl] = true
		var mtl_source := mtl_name if mtl_name.is_absolute_path() \
			else source_dir.path_join(mtl_name)
		if not FileAccess.file_exists(mtl_source):
			continue
		_copy_relative(mtl_source, "res://assets/models", clean_mtl)
		var mtl_dir := clean_mtl.get_base_dir()
		var mtl_text := FileAccess.get_file_as_string(mtl_source)
		for raw_tex in mtl_text.split("\n"):
			var tex_line := raw_tex.strip_edges()
			if not tex_line.begins_with("map_Kd"):
				continue
			var parts := tex_line.split(" ", false)
			if parts.size() < 2:
				continue
			var tex_name := " ".join(PackedStringArray(parts.slice(1))).strip_edges()
			if tex_name.begins_with("\"") and tex_name.ends_with("\"") \
					and tex_name.length() >= 2:
				tex_name = tex_name.substr(1, tex_name.length() - 2)
			var clean_tex := _safe_relative(tex_name)
			if clean_tex.is_empty():
				continue
			var tex_source := tex_name if tex_name.is_absolute_path() \
				else mtl_source.get_base_dir().path_join(tex_name)
			if not FileAccess.file_exists(tex_source):
				continue
			var target_rel := clean_tex
			if not mtl_dir.is_empty() and not mtl_dir.begins_with("."):
				target_rel = mtl_dir.path_join(clean_tex)
			_copy_relative(tex_source, "res://assets/models", target_rel)


## brings a gltf's external buffers and images along into assets/models.
func _copy_gltf_companions(source: String) -> void:
	var text := FileAccess.get_file_as_string(source)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	var source_dir := source.get_base_dir()
	for section in ["buffers", "images"]:
		var entries: Variant = data.get(section, [])
		if not (entries is Array):
			continue
		for entry in (entries as Array):
			if not (entry is Dictionary):
				continue
			var uri: Variant = (entry as Dictionary).get("uri", "")
			if not (uri is String):
				continue
			var uri_text := uri as String
			if uri_text.is_empty() or uri_text.begins_with("data:"):
				continue
			var decoded := uri_text.uri_decode()
			var clean := _safe_relative(decoded)
			if clean.is_empty():
				continue
			var companion := source_dir.path_join(decoded)
			if FileAccess.file_exists(companion):
				_copy_relative(companion, "res://assets/models", clean)


## copies a texture into the project and puts it on the selected piece.
func _apply_texture_file(source: String) -> void:
	if _selected == null:
		_set_status("select a textured piece first")
		return
	var ext := source.get_extension().to_lower()
	if ext != "jpg" and ext != "jpeg" and ext != "png" and ext != "webp":
		_set_status("texture must be .jpg, .png or .webp")
		return
	if not _takes_texture():
		_set_status("only textured pieces and particles take a texture")
		return
	var dest := _copy_into_dir(source, "res://assets/textures")
	if dest.is_empty():
		_set_status("could not read " + source.get_file())
		return
	_push_undo()
	_set_piece_texture(dest)
	_mark_dirty()
	_update_selection_ui()
	_set_status("texture " + dest.get_file())


## true when the selected piece can wear a texture.
func _takes_texture() -> bool:
	return _selected is KitBlock or _selected is KitProp \
		or _selected is KitTerrain or _selected is KitParticles \
		or _selected is KitDecal or _selected is KitSky


## writes a texture path onto the selected piece.
func _set_piece_texture(path: String) -> void:
	if _selected is KitBlock:
		(_selected as KitBlock).texture_path = path
	elif _selected is KitProp:
		(_selected as KitProp).texture_path = path
	elif _selected is KitTerrain:
		(_selected as KitTerrain).texture_path = path
	elif _selected is KitParticles:
		(_selected as KitParticles).texture_path = path
	elif _selected is KitDecal:
		(_selected as KitDecal).texture_path = path
	elif _selected is KitSky:
		var sky := _selected as KitSky
		sky.texture_path = path
		if not path.is_empty():
			# a panorama texture replaces the saved skybox resource, otherwise
			# the saved resource would keep taking priority over the picture.
			sky.skybox_path = ""
			sky.set("mode", 1)


## removes the override texture from the selected piece.
func _clear_texture() -> void:
	if _selected == null or not is_instance_valid(_selected):
		_set_status("select a textured piece first")
		return
	if not _takes_texture():
		_set_status("only textured pieces and particles take a texture")
		return
	_push_undo()
	_set_piece_texture("")
	_mark_dirty()
	_update_selection_ui()
	_set_status("cleared the texture")


## saves the edited scene back to disk.
func _save_scene() -> void:
	_save_scene_as(_scene_path)


## saves the edited scene to a new path and makes it the current scene.
func _save_scene_as(path: String) -> bool:
	if _world == null:
		return false
	var target := path.strip_edges()
	if target.is_empty():
		_set_status("no save path")
		return false
	if not target.begins_with("res://") and not target.begins_with("user://"):
		if target.is_absolute_path():
			target = ProjectSettings.localize_path(target.simplify_path())
		else:
			target = _resolve_scene_path(target)
	var ext := target.get_extension().to_lower()
	if ext != "tscn" and ext != "scn":
		target += ".tscn"
	var packed := PackedScene.new()
	var err := packed.pack(_world)
	if err != OK:
		_set_status("could not pack the scene")
		return false
	var old_cloud := _cloud_saved_path
	if old_cloud.is_empty() and _scene_path.begins_with(CLOUD_DIR):
		old_cloud = _scene_path
	var save_err := ResourceSaver.save(packed, target)
	if save_err != OK:
		_set_status("could not save " + target.get_file())
		return false
	_drop_old_cloud_copy(old_cloud, target)
	_scene_path = target
	_cloud_saved_path = target if target.begins_with(CLOUD_DIR) else ""
	_cloud_name = target.get_file().get_basename()
	if _cloud_name_edit != null:
		_cloud_name_edit.text = _cloud_name
	_dirty = false
	if _cloud_timer != null:
		_cloud_timer.stop()
	_update_selection_ui()
	if _tutorial_layer != null:
		var done_file := FileAccess.open("user://ws_tutorial_done", FileAccess.WRITE)
		if done_file != null:
			done_file.store_string("done")
			done_file.close()
		_tutorial_layer.queue_free()
		_tutorial_layer = null
	_set_status("saved " + target.get_file())
	return true


## walks a first-time creator across every tool tab until their first map is
## saved. the guide hides itself permanently after that save.
func _start_tutorial() -> void:
	if _tutorial_layer != null:
		return
	_tutorial_steps = [
		["block", "1 / 8  Build the floor\nOpen the block tab, pick a shape and size, then press add block. The world starts empty now."],
		["block", "2 / 8  Shape the block\nSelect it and use the piece tab to move, rotate or stretch it. Recolor, CSG and new primitives live here too."],
		["model", "3 / 8  Add a model\nUse the model tab to import a glb, gltf or obj prop into the room."],
		["fx", "4 / 8  Add effects\nUse the fx tab to drop particles. Tune density, speed, size, colour and gravity in the piece tab."],
		["sky", "5 / 8  Build a sky\nUse the sky tab to add a procedural sky, apply a saved skybox, or add a blank sky actor and give it a model file on the piece tab."],
		["point", "6 / 8  Add a trigger or point\nUse the point tab to place a section trigger, checkpoint or other section point."],
		["explorer", "7 / 8  Organise it\nUse the explorer tab to search, select, group, hide, lock or save prefabs."],
		["scene", "8 / 8  Save your first map\nUse the scene tab and save. Your tutorial disappears once the map is saved."],
	]
	_tutorial_layer = CanvasLayer.new()
	_tutorial_layer.layer = 3000
	add_child(_tutorial_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_layer.add_child(root)
	var box := PanelContainer.new()
	box.theme = _theme
	box.anchor_left = 0.16
	box.anchor_right = 0.84
	box.offset_top = 26.0
	box.offset_bottom = 106.0
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	box.add_child(column)
	_tutorial_label = Label.new()
	_tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_label.add_theme_font_size_override("font_size", 7)
	_tutorial_label.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(_tutorial_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	column.add_child(row)
	_tutorial_back = _button("back")
	_tutorial_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_back.pressed.connect(_tutorial_step_back)
	row.add_child(_tutorial_back)
	_tutorial_next = _button("next")
	_tutorial_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_next.pressed.connect(_tutorial_step_next)
	row.add_child(_tutorial_next)
	_tutorial_step = 0
	_show_tutorial_step()


func _show_tutorial_step() -> void:
	if _tutorial_label == null or _tutorial_steps.is_empty():
		return
	_tutorial_step = clampi(_tutorial_step, 0, _tutorial_steps.size() - 1)
	var step: Array = _tutorial_steps[_tutorial_step]
	_tutorial_label.text = str(step[1])
	_tutorial_back.disabled = _tutorial_step <= 0
	_tutorial_next.disabled = _tutorial_step >= _tutorial_steps.size() - 1
	var tab := str(step[0])
	if _group_tabs.has(tab):
		_on_group_tab(tab)


func _tutorial_step_back() -> void:
	_tutorial_step -= 1
	_show_tutorial_step()


func _tutorial_step_next() -> void:
	_tutorial_step += 1
	_show_tutorial_step()


## builds a fresh section scene in memory.
func _new_scene() -> void:
	if _world != null and _dirty:
		_autosave_cloud()
	var root := Node3D.new()
	root.set_script(SectionScript)
	root.name = "NewSection"
	if _world != null:
		if _world.get_parent() != null:
			_world.get_parent().remove_child(_world)
		_world.queue_free()
		_world = null
	_selected = null
	_world = root
	_subviewport.add_child(_world)
	_adopt_editor_sky_environment()
	_cloud_name = _next_cloud_name()
	_cloud_saved_path = ""
	_scene_path = CLOUD_DIR.path_join(_cloud_name + ".tscn")
	if _cloud_name_edit != null:
		_cloud_name_edit.text = _cloud_name
	_undo_stack.clear()
	_redo_stack.clear()
	_sync_scene_meta()
	_sync_script_editor()
	_select(null)
	_mark_dirty()
	_set_status("new scene; save as to name it")


## reloads the current scene from disk, discarding unsaved changes.
func _reload_scene() -> void:
	if _load_scene(_scene_path):
		_set_status("reloaded " + _scene_path.get_file())


## rebuilds every piece's material from the raw texture files on disk.
##
## the imported texture cache can keep an old copy of a picture after the file
## beside the project is replaced. this forces one fresh read and rebuilds the
## meshes so the change shows up without restarting the editor.
func _refresh_asset_cache() -> void:
	Surface.bypass_cache = true
	if _world != null:
		for child in _world.get_children():
			if child.has_method("_refresh"):
				child.call("_refresh")
	Surface.bypass_cache = false
	_update_selection_ui()
	_refresh_point_markers()
	_set_status("refreshed the asset cache")


## switches the grid snap on or off.
func _on_snap_toggled() -> void:
	if _snap_btn == null:
		return
	_snap_enabled = _snap_btn.button_pressed
	_snap_btn.text = "on" if _snap_enabled else "off"
	_set_status("snap " + _snap_btn.text)


## keeps the snap step in step with the field.
func _on_snap_step_submitted(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_valid_float():
		_snap_step = clampf(float(clean), 0.01, 64.0)
	if _snap_step_edit != null:
		_snap_step_edit.text = "%.2f" % _snap_step


## saves the snap step when the field loses focus.
func _commit_snap_step() -> void:
	if _snap_step_edit != null:
		_on_snap_step_submitted(_snap_step_edit.text)


## true when a text field currently has the keyboard focus.
##
## the panel lives in its own window, so its viewport has to be checked as
## well as the main view. without this, typing WASD in a panel field would fly
## the editor camera behind the panel.
func _editing_field() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return true
	if _editor_window != null:
		var panel_focus := _editor_window.gui_get_focus_owner()
		if panel_focus is LineEdit or panel_focus is TextEdit:
			return true
	return false


## true when the separate editor panel window currently owns the keyboard.
func _panel_has_focus() -> bool:
	return _editor_window != null and _editor_window.visible \
		and _editor_window.has_focus()


## routes keyboard shortcuts typed while the panel window has focus.
##
## the main view's _unhandled_input does not see events aimed at the separate
## panel window, so undo, save, duplicate, delete and the other shortcuts are
## handled here too.
func _on_editor_window_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_ESCAPE:
		if _editing_field() and _editor_window != null:
			_editor_window.gui_release_focus()
			_editor_window.set_input_as_handled()
		return
	if _editing_field():
		return
	if _handle_shortcut(key) and _editor_window != null:
		_editor_window.set_input_as_handled()


## saves the scene and writes the section data beside it.
func _export_json() -> void:
	if _world == null:
		return
	_save_scene()
	var exporter := Exporter.new()
	if exporter.write(_scene_path):
		_set_status("exported " + Exporter.output_path(_scene_path).get_file())
		return
	var problem := "export failed"
	if exporter.problems.size() > 0:
		problem = str(exporter.problems[0])
	_set_status(problem)


## casts a ray from the mouse and selects the piece it hits.
##
## kit points have no collision body, so a point near the click wins when there
## is no solid piece in front of it. the hit point becomes where the next block,
## model or point is dropped.
func _pick() -> void:
	if _camera == null:
		return
	var mouse := _container_mouse()
	var additive := Input.is_key_pressed(KEY_CTRL) \
		or Input.is_key_pressed(KEY_SHIFT)
	if _viewport_rect().has_point(mouse):
		_pick_at(_viewport_mouse(), additive)
		return
	var center := Vector2(_subviewport.size) * 0.5
	_pick_at(center, additive)


## the part of the screen the 3D view occupies.
func _viewport_rect() -> Rect2:
	if _viewport_container != null:
		return Rect2(Vector2.ZERO, _viewport_container.size)
	var size := get_viewport().get_visible_rect().size
	return Rect2(Vector2.ZERO, Vector2(maxf(size.x - PANEL_WIDTH, 1.0), size.y))


## selects whatever is under a screen position.
func _pick_at(screen_pos: Vector2, additive: bool = false) -> void:
	var from := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	var space := _editor_space()
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 500.0)
	query.collision_mask = 1
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	var hit_distance := 1e9
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		_last_pick = hit_pos
		hit_distance = from.distance_to(hit_pos)
		var collider: Node = hit["collider"] as Node
		var node := collider
		while node != null:
			if node is KitBlock or node is KitProp or node is KitTerrain \
					or node is KitVehicle or node is KitDecal:
				_choose_picked(node as Node3D, additive)
				return
			if node == _world:
				break
			node = node.get_parent()

	# no solid piece in front: try the editor's point and fx markers.
	var nearest: Node3D = null
	var nearest_score := 1e9
	if _world != null:
		var markers: Array = []
		_collect_marker_candidates(_world, markers)
		for raw_marker in markers:
			var point := raw_marker as Node3D
			if point == null or not is_instance_valid(point):
				continue
			if not point.is_visible_in_tree():
				continue
			if _camera.is_position_behind(point.global_position):
				continue
			var point_ray_distance := from.distance_to(point.global_position)
			if point_ray_distance > hit_distance + 0.5:
				continue
			var on_screen := _camera.unproject_position(point.global_position)
			var px := on_screen.distance_to(screen_pos)
			var tolerance := 140.0 if point is KitSkyActor else 12.0
			var score := px / tolerance
			if score < 1.0 and score < nearest_score:
				nearest_score = score
				nearest = point
	if nearest != null:
		_last_pick = nearest.global_position
		_choose_picked(nearest, additive)
		return
	if hit.is_empty():
		_set_status("nothing under the mouse")
	else:
		_set_status("that is not a piece")


## collects point, fx, ladder, decal and sky-actor markers anywhere in the room.
func _collect_marker_candidates(parent: Node, found: Array) -> void:
	for child in parent.get_children():
		if child is KitPoint or child is KitParticles or child is KitLadder \
				or child is KitDecal or child is KitSkyActor:
			found.append(child)
		elif child is Node3D and not _is_kit_piece_node(child):
			_collect_marker_candidates(child, found)


func _process(delta: float) -> void:
	if _camera == null:
		return
	# typing in a panel field, or working in the separate panel window, must
	# not fly the camera around.
	if _editing_field() or _panel_has_focus():
		_update_gizmo()
		return
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z += 1.0
	if Input.is_key_pressed(KEY_S):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_D):
		move.x += 1.0
	if Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_E):
		move.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		move.y -= 1.0
	if move.length_squared() > 0.0:
		move = move.normalized()
		var speed := 12.0 if Input.is_key_pressed(KEY_SHIFT) else 6.0
		var basis := _camera.global_transform.basis
		_camera.global_position += (basis.x * move.x + basis.y * move.y \
			- basis.z * move.z) * speed * delta
	_update_gizmo()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if _editing_field():
			if key.physical_keycode == KEY_ESCAPE:
				get_viewport().gui_release_focus()
			return
		if _handle_shortcut(key):
			get_viewport().set_input_as_handled()
			return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_looking = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking \
				else Input.MOUSE_MODE_VISIBLE
		elif button.button_index == MOUSE_BUTTON_LEFT and _sculpt_enabled \
				and _selected is KitTerrain and not _looking:
			if button.pressed:
				_push_undo()
				_sculpt_active = _sculpt_at(_viewport_mouse())
			else:
				_sculpt_active = false
		elif button.button_index == MOUSE_BUTTON_LEFT and not _looking:
			if button.pressed:
				var hit := _gizmo_hit(_viewport_mouse())
				if not hit.is_empty():
					get_viewport().gui_release_focus()
					_begin_gizmo_drag(_viewport_mouse(), hit)
				else:
					_marquee_active = true
					_marquee_start = _viewport_mouse()
					_marquee_current = _marquee_start
					_marquee_moved = false
					_marquee_additive = button.ctrl_pressed or button.shift_pressed
					if _marquee_rect != null:
						_marquee_rect.visible = false
			elif _gizmo_dragging:
				_end_gizmo_drag()
			elif _marquee_active:
				_marquee_active = false
				if _marquee_rect != null:
					_marquee_rect.visible = false
				if _marquee_moved:
					_finish_marquee(_marquee_additive)
				else:
					get_viewport().gui_release_focus()
					_pick()
			else:
				get_viewport().gui_release_focus()
				_pick()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _gizmo_dragging:
			_drag_gizmo(_viewport_mouse())
			return
		if _marquee_active:
			_marquee_current = _viewport_mouse()
			if not _marquee_moved \
					and _marquee_start.distance_to(_marquee_current) > 6.0:
				_marquee_moved = true
			if _marquee_moved:
				_update_marquee_rect()
			return
		if _sculpt_active and _sculpt_enabled:
			_sculpt_at(_viewport_mouse())
		if _looking and _camera != null:
			_yaw = wrapf(_yaw - motion.relative.x * 0.003, -PI, PI)
			_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.4, 1.4)
			_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)


## keyboard shortcuts: undo, copy, save, nudge, focus and delete.
func _handle_shortcut(key: InputEventKey) -> bool:
	var code := key.physical_keycode
	if key.ctrl_pressed:
		match code:
			KEY_Z:
				if key.shift_pressed:
					_redo()
				else:
					_undo()
				return true
			KEY_Y:
				_redo()
				return true
			KEY_D:
				_duplicate_selected()
				return true
			KEY_S:
				if key.shift_pressed:
					_open_save_as_dialog()
				else:
					_save_scene()
				return true
			KEY_G:
				if key.shift_pressed:
					_ungroup_selection()
				else:
					_group_selection()
				return true
			KEY_A:
				_select_all_pieces()
				return true
		return false
	match code:
		KEY_TAB:
			if _editor_window != null:
				_editor_window.visible = not _editor_window.visible
				if _editor_window.visible:
					_editor_window.grab_focus()
			return true
		KEY_F:
			_focus_selected()
			return true
		KEY_HOME:
			_frame_all()
			return true
		KEY_DELETE, KEY_BACKSPACE:
			_delete_selected()
			return true
		KEY_F5:
			_save_scene()
			return true
		KEY_LEFT:
			_nudge(Vector3(-1.0, 0.0, 0.0))
			return true
		KEY_RIGHT:
			_nudge(Vector3(1.0, 0.0, 0.0))
			return true
		KEY_UP:
			_nudge(Vector3(0.0, 0.0, -1.0))
			return true
		KEY_DOWN:
			_nudge(Vector3(0.0, 0.0, 1.0))
			return true
		KEY_PAGEUP:
			_nudge(Vector3(0.0, 1.0, 0.0))
			return true
		KEY_PAGEDOWN:
			_nudge(Vector3(0.0, -1.0, 0.0))
			return true
		KEY_ESCAPE:
			if _looking:
				_looking = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				return true
	return false
