// WindShear — the surface shader (colour, texture and emission)
// SPDX-License-Identifier: GPL-2.0-or-later
//
// the look of WindShear is a low pixel density
// the picture is drawn into a 480x270 buffer
// and blown up with nearest neighbour filtering
// so every pixel of the game is a big square block
//
// that is the whole effect
// and it lives in the display settings, not in this shader
//
// this shader is the other half
// it says what a surface is made of
// a colour, an optional texture, an optional glow
// and a plain diffuse response to the light in the room
//
// it used to emulate a PlayStation as well
// vertex snapping, affine texture warping, 5 bit colour and an ordered dither
// all of that is gone
// the reasons are in docs/FPS_VIEW.md
// the vertex snapping bent the walls and crawled while you looked around
// the colour depth pushed the dark surfaces onto the first step
// so the walls that faced away from the sun disappeared into the sky
//
// keep this shader simple
// a surface is a colour and a light

shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_texture = false;
// when on, the texture is pinned to the world instead of the mesh UVs.
// a box face keeps its scale no matter how the piece is stretched, so a
// thin platform and a tall wall wear the same rock without stretching.
uniform bool texture_world_space = false;
// metres of world per texture repeat. only read when texture_world_space is on.
uniform vec3 texture_scale = vec3(1.0, 1.0, 1.0);
// texture repeat and offset for mesh UVs. only read without world space.
uniform vec2 texture_uv_scale = vec2(1.0, 1.0);
uniform vec2 texture_uv_offset = vec2(0.0, 0.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

void fragment() {
	vec4 sampled = vec4(1.0);
	if (use_albedo_texture) {
		if (texture_world_space) {
			vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec3 world_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
			vec3 weights = abs(world_normal);
			weights = normalize(weights + 0.001);
			vec3 s = world_pos * texture_scale;
			vec4 xy = texture(albedo_texture, s.xy) * weights.z;
			vec4 xz = texture(albedo_texture, s.xz) * weights.y;
			vec4 yz = texture(albedo_texture, s.yz) * weights.x;
			sampled = xy + xz + yz;
		} else {
			sampled = texture(albedo_texture, UV * texture_uv_scale + texture_uv_offset);
		}
	}

	ALBEDO = albedo_color.rgb * sampled.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = emission_color.rgb * emission_energy;
}
