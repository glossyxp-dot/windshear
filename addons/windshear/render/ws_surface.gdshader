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
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform bool use_albedo_texture = false;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

void fragment() {
	vec4 sampled = vec4(1.0);
	if (use_albedo_texture) {
		sampled = texture(albedo_texture, UV);
	}

	ALBEDO = albedo_color.rgb * sampled.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = emission_color.rgb * emission_energy;
}
