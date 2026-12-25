shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// A lion's mane and tuft. COLOR: r = brightness, g = distance from the face, b = how large a mane it belongs to, a = muscle beneath it. CUSTOM0: x = root-to-tip, y = length, z = random, w = stiffness. TANGENT = strand direction.
#include "res://lion/mane.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sway = vec3(0.0);
uniform float wind = 1.0;
uniform float grow = 1.0;      // how long the hair is, 1 = a full mane
uniform float shade = 1.0;
uniform float bulk = 0.0;
uniform float sheen = 0.14;     // only a trace: the sky mirrored in every hair tip looks like grey flakes
uniform vec2 soak = vec2(0.0);      // wet up to this height, how wet
varying float tip;
varying float rnd;
varying float zone;
varying float r2;
varying float lit;
varying float damp;
varying float there;
varying vec3 dir;
void vertex() {
	tip = CUSTOM0.x; rnd = CUSTOM0.z;
	r2 = fract(rnd * 7.31); zone = COLOR.g; lit = COLOR.r * 2.0;
	there = 1.0 - smoothstep(reach - 0.16, reach + 0.04, COLOR.b - 0.04 + 0.24 * COLOR.b * (r2 - 0.40)); float long_ = grow * mix(0.66, 1.0, there) * mix(1.0, mix(0.45, 1.0, smoothstep(0.0, 0.42, reach - COLOR.b)), smoothstep(0.02, 0.12, COLOR.b));
	VERTEX -= TANGENT.xyz * tip * CUSTOM0.y * (1.0 - long_);
	damp = soak.y * (1.0 - smoothstep(soak.x - 0.04, soak.x + 0.10, UV2.y + 0.06 * (rnd - 0.5)));
	float b = (1.0 - 0.6 * damp) * long_ * tip * tip * CUSTOM0.y * (1.0 - CUSTOM0.w);
	float t = TIME * (1.6 + rnd);
	vec3 gust = vec3(sin(t + rnd * 6.0), 0.35 * sin(t * 1.7 + rnd * 9.0), cos(t * 0.8 + rnd * 4.0)) * 0.10 * wind;
	vec3 push = sway * (0.7 + 0.6 * rnd) + gust;
	float into = dot(push, NORMAL);
	push -= NORMAL * min(into, 0.0);
	VERTEX += push * b + NORMAL * COLOR.a * 1.25 * bulk * (bulk > 0.0 ? 0.062 : 0.044);      // the hair rides on the muscles
	if (PROJECTION_MATRIX[3][3] > 0.5) VERTEX -= NORMAL * 0.085 + TANGENT.xyz * tip * CUSTOM0.y * long_ * 0.15;      // in the shadow map the hair lies closer, so locks do not cut hard shadows into each other
	dir = normalize((MODELVIEW_MATRIX * vec4(TANGENT.xyz, 0.0)).xyz);
}
void fragment() {
	if (there < 0.30) discard;
	vec4 s = texture(strands, UV);
	float lod = textureQueryLod(strands, UV).x;
	ALPHA = clamp(s.a * (1.0 + 0.35 * lod), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	// every hair has its own shade: light and dark ones lie side by side, the tips are bleached by the sun
	vec3 col = mane_colour(zone, clamp(0.5 + (s.g - 0.5) * 1.5 + (r2 - 0.5) * 0.25, -0.4, 1.4)) * lit * mix(vec3(1.05, 1.0, 0.94), vec3(0.96, 1.0, 1.05), fract(s.g * 5.3));
	ALBEDO = mix(1.0, 0.36, damp) * no_glow(col * shade * mix(0.50, 1.16, s.r) * mix(0.90, 1.06, tip));
	AO = mix(0.72, 1.0, smoothstep(0.0, 0.45, tip));
	ROUGHNESS = mix(0.75, 0.60, damp); SPECULAR = 0.12 * sheen;
	BACKLIGHT = no_glow(col) * 0.45 * (0.25 + 0.75 * tip);
}
void light() {
	// wrapped diffuse plus a Kajiya-Kay strand highlight
	float nl = clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI + max(-dot(NORMAL, LIGHT), 0.0) * BACKLIGHT * ATTENUATION * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float th = dot(dir, hv);
	float sh = sqrt(max(1.0 - th * th, 0.0)); SPECULAR_LIGHT += (pow(sh, 90.0) * 0.022 + pow(sh, 18.0) * 0.004) * sheen * nl * ATTENUATION * LIGHT_COLOR;      // a soft sheen across the hair
}
