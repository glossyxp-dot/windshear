// WindShear — the cubic skybox shader
// SPDX-License-Identifier: GPL-2.0-or-later
//
// draws a cubemap sky around the camera. the map editor packs the six faces
// from its 4x3 cubic template into a Cubemap and hands it to this shader.
shader_type sky;

uniform samplerCube cube_map : source_color, filter_linear_mipmap;

void sky() {
	COLOR = texture(cube_map, EYEDIR).rgb;
}
