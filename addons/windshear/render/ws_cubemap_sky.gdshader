// WindShear — the cubic skybox shader
// SPDX-License-Identifier: GPL-2.0-or-later
//
// draws a cubemap sky around the camera. the map editor packs the six faces
// from its 4x3 cubic template into a Cubemap and hands it to this shader.
shader_type sky;

uniform samplerCube cube_map : source_color, filter_linear_mipmap;
// tiny cross-face filter: a few taps around the view ray soften the hard
// texel edges where two cubemap faces meet, keeping every skybox seamless.
uniform float seam_softness = 0.0045;

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 t1 = normalize(cross(d, vec3(0.0, 1.0, 0.0001)));
	vec3 t2 = normalize(cross(d, t1));
	vec3 c = texture(cube_map, d).rgb * 0.4;
	c += texture(cube_map, normalize(d + t1 * seam_softness)).rgb * 0.15;
	c += texture(cube_map, normalize(d - t1 * seam_softness)).rgb * 0.15;
	c += texture(cube_map, normalize(d + t2 * seam_softness)).rgb * 0.15;
	c += texture(cube_map, normalize(d - t2 * seam_softness)).rgb * 0.15;
	COLOR = c;
}
