# WindShear — the body: the collision capsule and the heading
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
## The body. It carries the collision capsule and knows which way the camera
## is looking, and that is all it does.
##
## It does not move on its own. Lancer's movement is the player's to write,
## and the numbers it has to hit are in `ws_tuning.gd` and `TECH_SPEC.md` §3.
##
## The origin of the body is the middle of the capsule, so the feet are
## 0.9 m below it. A spawn point is a place for the feet, so the body is put
## 0.9 m above it.
extends CharacterBody3D

## The head pivot, which carries the camera.
@onready var head: Node3D = $Head


## The heading the camera is looking along, in radians.
##
## The walk is camera-relative: `W` walks along this, `A` and `D` strafe
## across it.
func look_yaw() -> float:
	return head.global_rotation.y


## The horizontal direction the camera is looking along, as a basis.
func look_basis() -> Basis:
	return Basis(Vector3.UP, look_yaw())
