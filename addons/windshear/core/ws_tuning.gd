# WindShear — movement tuning constants (one source of truth)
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
## movement numbers live here. `TECH_SPEC.md` §3 locks them, and the test suite
## asserts the same values. change one side and the build breaks until the other
## catches up.
##
## I keep this file free of allocations and scene-tree access. it loads safely
## from a worker thread and from the headless test runner.
extends RefCounted
class_name WSTuning

# --- simulation ----------------------------------------------------------
## fixed physics tick. the game never runs a variable-step simulation.
const PHYSICS_TICK := 60
## one physics frame, in seconds.
const FRAME_DELTA := 1.0 / 60.0

# --- ground movement -----------------------------------------------------
## top running speed, in m/s.
const MAX_RUN_SPEED := 14.0
## acceleration towards the target speed while grounded, in m/s².
const GROUND_ACCEL := 90.0
## deceleration towards a standstill while grounded, in m/s².
const GROUND_DECEL := 60.0

# --- sprint and crouch ---------------------------------------------------
## top sprint speed while the sprint button is held, in m/s.
const SPRINT_SPEED := 20.0
## acceleration towards the sprint speed while grounded, in m/s².
const SPRINT_ACCEL := 120.0
## deceleration when the sprint is held but no direction is pushed, in m/s².
const SPRINT_DECEL := 60.0
## top walking speed while crouched, in m/s.
const CROUCH_SPEED := 6.0
## capsule height while crouched or sliding, in metres.
const CROUCH_HEIGHT := 1.0
## height of the camera above the feet while crouched or sliding, in metres.
const CROUCH_EYE_HEIGHT := 0.9

# --- air movement --------------------------------------------------------
## air acceleration, in m/s².
const AIR_ACCEL := 40.0
## total speed the air acceleration may contribute over one airborne stretch,
## in m/s. this is the "air-strafe mini-accel": strong, but bounded.
const AIR_ACCEL_MAX_CONTRIB := 3.2

# --- jump ----------------------------------------------------------------
## downward acceleration, in m/s². chosen during Milestone 0 so that the
## locked jump velocity produces an apex of about 3.6 m (18² / (2 × 45)).
const GRAVITY := 45.0
## upward velocity applied by a jump, in m/s.
const JUMP_VELOCITY := 18.0
## multiplier applied to the vertical velocity when jump is released early.
## below 1.0 means variable jump height.
const JUMP_CUT := 0.5
## frames of coyote time after leaving the ground.
const COYOTE_FRAMES := 8
## frames a jump press stays buffered before landing.
const JUMP_BUFFER_FRAMES := 10

# --- slide ----------------------------------------------------------------
## slide length in seconds.
const SLIDE_DURATION := 0.45
## slide length in frames (0.45 s × 60 Hz = 27 frames).
const SLIDE_FRAMES := 27
## linear friction applied while sliding, in m/s².
const SLIDE_FRICTION := 6.0
## launch speed of a slide, in m/s.
const SLIDE_SPEED := 35.0
## minimum horizontal speed required to start a slide, in m/s.
const SLIDE_MIN_SPEED := 5.0

# --- wall-jump chain ------------------------------------------------------
## frames after a slide starts during which a wall contact arms a wall-jump.
const WALL_KISS_WINDOW_FRAMES := 2
## speed added along the route by one wall-jump, in m/s.
const WALL_KISS_BOOST := 0.8
## wall-jumps allowed in one chain in the base game. three. then the chain is
## done.
const WALL_KISS_CAP := 3
## the shipped `wall_kiss_chain` Fracture takes the chain to five. its registry
## text is immutable, so the fourth and fifth jump belong to the Fracture.
const WALL_KISS_FRACTURE_CAP := 5
## frames without a wall-jump after which the chain expires and the counter starts
## over. half a second is enough for a jump-slide-jump sequence. it is short
## enough that an accidental wall-jump doesnt stick around.
const WALL_KISS_CHAIN_FRAMES := 30
## the horizontal ceiling for a base chain: the run speed plus three boosts,
## 14.0 + 3 × 0.8 = 16.4 m/s.
const WALL_KISS_SPEED_CEILING := MAX_RUN_SPEED + WALL_KISS_CAP * WALL_KISS_BOOST
## the ceiling with the Fracture active: 14.0 + 5 × 0.8 = 18.0 m/s.
const WALL_KISS_FRACTURE_SPEED_CEILING := MAX_RUN_SPEED \
	+ WALL_KISS_FRACTURE_CAP * WALL_KISS_BOOST

# --- Filament -------------------------------------------------------------
## time the aim assist needs to lock onto an anchor, in seconds.
const FILAMENT_LOCK_TIME := 0.25
## half-angle of the filament lock-on cone, in degrees.
const FILAMENT_CONE_DEGREES := 18.0

# --- camera ----------------------------------------------------------------
## radians of camera rotation per pixel of mouse movement.
const CAMERA_MOUSE_SENSITIVITY := 0.0022
## radians of camera rotation per second of right-stick travel.
const CAMERA_CONTROLLER_SENSITIVITY := 3.0
## how far the head may look up or down, in degrees. the view never flips
## over the top.
const CAMERA_PITCH_LIMIT_DEG := 80.0
## height of the camera above Lancer's feet, in metres.
const CAMERA_EYE_HEIGHT := 1.7
## field of view, in degrees. the lens is wide. the game is about speed. a wide
## lens is what makes speed read. it does not move.
const CAMERA_BASE_FOV := 110.0
