# WindShear — the speed meter (the horizontal speed in metres per second)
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
## The unit is m/s throughout the project
## tuning constants, the mechanics reference, the discovery report
## and the HUD readout all use it
## engine pixels do not have a stable scale outside the renderer
## so a speed number based on them cannot be checked against a route
##
## the meter keeps two numbers
## [br]- `current`, the horizontal speed right now
## [br]- `peak`, the fastest horizontal speed since the last reset
##
## horizontal only
## the game moves on the X/Z ground plane
## and a vertical number would be noise
extends RefCounted

## The current horizontal speed, in m/s.
var current := 0.0
## The fastest horizontal speed since the last reset, in m/s.
var peak := 0.0


## Takes a reading from a velocity vector
##
## the reading is the length of the horizontal part
## so it is the same number in every direction of travel
## the peak only ever goes up until `reset()` is called
func sample(velocity: Vector3) -> void:
	current = Vector2(velocity.x, velocity.z).length()
	if current > peak:
		peak = current


## Clears both numbers
##
## the game calls this on a respawn
## so the peak belongs to the current attempt
## and not to the whole session
func reset() -> void:
	current = 0.0
	peak = 0.0


## The current speed as a short string, for the HUD
##
## one decimal place
## because two is more precision than a 60 Hz readout can honestly claim
## and the number jitters
func current_text() -> String:
	return "%.1f m/s" % current


## The peak speed as a short string, for the HUD.
func peak_text() -> String:
	return "%.1f m/s" % peak
