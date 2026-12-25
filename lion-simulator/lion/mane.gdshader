shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// A lion's mane and tuft. COLOR: r = brightness, g = distance from the face, b = how large a mane it belongs to. CUSTOM0: x = root-to-tip, y = length, z = random, w = stiffness. TANGENT = strand direction.
#include "res://lion/mane.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sway = vec3(0.0);
uniform float wind = 1.0;
uniform float grow = 1.0;      // how long the hair is, 1 = a full mane
uniform float shade = 1.0;
varying float tip;
varying float rnd;
varying vec3 col;
varying float there;
varying vec3 dir;
void vertex() {
	tip = CUSTOM0.x; rnd = CUSTOM0.z;
	float r2 = fract(rnd * 7.31); col = mane_colour(COLOR.g, r2) * COLOR.r * 2.0; col *= mix(vec3(1.06, 1.0, 0.92), vec3(0.95, 1.0, 1.06), fract(rnd * 13.7));
	there = 1.0 - smoothstep(reach - 0.16, reach + 0.04, COLOR.b - 0.04 + 0.42 * COLOR.b * (r2 - 0.35)); float long_ = grow * mix(0.40, 1.0, there) * mix(1.0, mix(0.45, 1.0, smoothstep(0.0, 0.42, reach - COLOR.b)), smoothstep(0.02, 0.12, COLOR.b));
	VERTEX -= TANGENT.xyz * tip * CUSTOM0.y * (1.0 - long_);
	float b = long_ * tip * tip * CUSTOM0.y * (1.0 - CUSTOM0.w);
	float t = TIME * (1.6 + rnd);
	vec3 gust = vec3(sin(t + rnd * 6.0), 0.35 * sin(t * 1.7 + rnd * 9.0), cos(t * 0.8 + rnd * 4.0)) * 0.10 * wind;
	vec3 push = sway * (0.7 + 0.6 * rnd) + gust;
	float into = dot(push, NORMAL);
	push -= NORMAL * min(into, 0.0);
	VERTEX += push * b;
	dir = normalize((MODELVIEW_MATRIX * vec4(TANGENT.xyz, 0.0)).xyz);
}
void fragment() {
	if (there < 0.04) discard;
	vec4 s = texture(strands, UV);
	float lod = textureQueryLod(strands, UV).x;
	ALPHA = clamp(s.a * (1.0 + 0.35 * lod), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = no_glow(col * shade * mix(0.62, 1.22, s.r) * mix(0.72, 1.08, tip));
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.55, tip));
	ROUGHNESS = 0.6; SPECULAR = 0.3;
	BACKLIGHT = no_glow(col) * 0.35 * tip;
}
void light() {
	// wrapped diffuse plus a Kajiya-Kay strand highlight
	float nl = clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI + max(-dot(NORMAL, LIGHT), 0.0) * BACKLIGHT * ATTENUATION * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float th = dot(dir, hv);
	SPECULAR_LIGHT += pow(sqrt(max(1.0 - th * th, 0.0)), 60.0) * nl * ATTENUATION * LIGHT_COLOR * 0.02;
}
