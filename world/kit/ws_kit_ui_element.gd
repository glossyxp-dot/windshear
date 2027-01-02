# WindShear — a modular piece of a game's interface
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
## a UI element is one modular piece of a game's interface: a label, a button,
## a panel or an image. every element carries its own text, colour, size,
## position and behaviour, and a button fires a named signal when it is pressed
## so a menu, a HUD or a save screen wires into the same logic backbone as
## everything else. a label can read a game-state variable, so a score or a
## key counter updates itself. nothing is preset; the designer places elements
## and tunes each one by hand.
##
## the element itself is a marker in the map. the play tool's UI root reads
## these markers and builds the real on-screen controls, so editing a map never
## draws interface it does not need.
@tool
extends Node3D
class_name WSKitUIElement

## what kind of interface piece this is.
enum Kind {
	LABEL,
	BUTTON,
	PANEL,
	IMAGE,
}

## horizontal text alignment inside the element.
enum Align {
	LEFT,
	CENTER,
	RIGHT,
}

## the kind names in enum order, for dropdowns.
const KIND_NAMES := ["label", "button", "panel", "image"]
## the alignment names in enum order, for dropdowns.
const ALIGN_NAMES := ["left", "center", "right"]
## the world metadata key the shared game state lives under, shared with the
## behavior and the save helper.
const STATE_KEY := "ws_game_state"
## the group the play tool's UI root joins, so elements can find it.
const ROOT_GROUP := "ws_ui_root"

## what kind of interface piece this is.
@export var kind: Kind = Kind.LABEL:
	set(value):
		kind = value

## the text a label or button shows.
@export var text := "":
	set(value):
		text = value

## when set, a label shows this game-state variable's value instead of text.
## this is how a score, a timer or a counter updates itself without any code.
@export var follow_var := "":
	set(value):
		follow_var = value

## an image file an image element shows.
@export_file("*.jpg", "*.jpeg", "*.png", "*.webp") var texture_path := "":
	set(value):
		texture_path = value

## the element's place and size, as fractions of the screen from 0 to 1, so the
## interface scales to any resolution. x and y are the top-left corner.
@export_range(0.0, 1.0, 0.01) var rect_x := 0.05:
	set(value):
		rect_x = clampf(value, 0.0, 1.0)
@export_range(0.0, 1.0, 0.01) var rect_y := 0.05:
	set(value):
		rect_y = clampf(value, 0.0, 1.0)
@export_range(0.0, 1.0, 0.01) var rect_w := 0.3:
	set(value):
		rect_w = clampf(value, 0.01, 1.0)
@export_range(0.0, 1.0, 0.01) var rect_h := 0.08:
	set(value):
		rect_h = clampf(value, 0.01, 1.0)

## the colour of the text, the panel fill or the image tint.
@export var color := Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		color = value
## the text size in points.
@export_range(4, 96, 1) var font_size := 12:
	set(value):
		font_size = value
## how text lines up inside the element.
@export var align: Align = Align.LEFT:
	set(value):
		align = value

## the signal a button fires when it is pressed. leave empty for a label.
@export var signal_out := "":
	set(value):
		signal_out = value

## whether the element starts on screen. logic can also hide and show it through
## the UI root by broadcasting show/hide signals.
@export var visible_on_start := true:
	set(value):
		visible_on_start = value

## when set, the element is only on screen while this game-state variable is
## truthy. this is how a key icon appears once the key is picked up.
@export var show_when_var := "":
	set(value):
		show_when_var = value


## the on-screen rectangle as fractions of the screen.
func rect() -> Rect2:
	return Rect2(rect_x, rect_y, rect_w, rect_h)


## the text to show: the followed variable's value when set, else the text.
func display_text(state: Dictionary) -> String:
	if not follow_var.is_empty():
		if state.has(follow_var):
			return str(state[follow_var])
		return ""
	return text


## true when the element should be on screen right now.
func wants_visible(state: Dictionary) -> bool:
	if not visible_on_start:
		return false
	if show_when_var.is_empty():
		return true
	return bool(state.get(show_when_var, false))
