shader_type spatial;
render_mode cull_disabled;
// Skin under the fur. CUSTOM0: xyz = rest position, w = mane mask (0..1), 2 = wet (nose, mouth, teeth) or -1 = whiskers.
#include "res://lion/looks.gdshaderinc"
#include "res://lion/mane.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float mane = 1.0;
uniform float bulk = 0.0;
uniform float pale = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float marks = 0.0;     // -1 pale belly, legs and muzzle .. 1 dark back and dark legs
vec3 marked(vec3 a, vec3 p) {
	float low = 1.0 - smoothstep(0.34, 0.66, p.y); float legs = 1.0 - smoothstep(0.14, 0.42, p.y); float back = smoothstep(0.80, 1.0, p.y) * smoothstep(-0.95, -0.70, p.z);
	float face = smoothstep(-0.92, -1.10, p.z) * (1.0 - smoothstep(0.90, 1.02, p.y));
	float up = max(marks, 0.0); float dn = max(-marks, 0.0);
	a *= 1.0 - 0.50 * up * max(back, legs * 0.9);
	return mix(a, a * 1.12 + vec3(0.10, 0.095, 0.08) * dot(a, vec3(1.0)), dn * max(low, face) * 0.75);
}
uniform vec2 soak = vec2(0.0);      // wet up to this height, how wet
float damp(vec3 p) { return soak.y * (1.0 - smoothstep(soak.x - 0.05, soak.x + 0.04, p.y + 0.02 * sin(p.z * 40.0 + p.x * 60.0))); }
varying vec4 rest;
varying vec3 under;
// Muscle: fuller or leaner shoulders, neck, thighs and flanks; head, paws and tail keep their shape.
float ball(vec3 p, vec3 c, float r) { vec3 d = vec3(abs(p.x), p.yz) - c; return exp(-dot(d, d) / (r * r)); }
float muscle(vec3 p, float b) {
	float m = ball(p, vec3(0.13, 0.80, -0.48), 0.24) + 0.7 * ball(p, vec3(0.06, 0.98, -0.72), 0.17) + ball(p, vec3(0.13, 0.68, 0.36), 0.22) + 0.55 * ball(p, vec3(0.12, 0.44, -0.50), 0.13) + 0.45 * ball(p, vec3(0.10, 0.42, 0.32), 0.12) + (b > 0.0 ? 0.40 : 0.95) * ball(p, vec3(0.08, 0.70, 0.0), 0.30);
	return min(m, 1.25) * b * (b > 0.0 ? 0.062 : 0.044);
}
vec3 bleach(vec3 a) { return mix(a, vec3(1.0, 0.95, 0.86) * dot(a, vec3(0.35, 0.5, 0.15)) * 1.75, pale); }
void vertex() { rest = CUSTOM0; if (rest.w > -0.5) VERTEX += normalize(NORMAL) * (muscle(rest.xyz, bulk) + (rest.w < 1.5 ? shaped(rest.xyz) : 0.0)); if (skin.y > 0.0 && rest.w < 1.5) VERTEX += rolls(rest.xyz, NORMAL); under = COLOR.rgb; }
void fragment() {
	vec3 cut = scar_n > 0 ? scars(rest.xyz) : vec3(0.0); if (cut.z > 0.5) discard;
	vec3 a = texture(albedo_tex, UV).rgb;
	float wet = step(1.5, rest.w);
	a = mix(a, vec3(max(a.r, a.b), a.g * 0.8, min(a.b, a.r) * 0.75), wet);   // the mouth texture leans blue
	vec3 raw = texture(albedo_tex, UV).rgb; float lum = dot(raw, vec3(0.3, 0.6, 0.1));
	a = mix(a, vec3(0.90, 0.84, 0.70) * clamp(lum * 1.6 + 0.3, 0.0, 1.0), wet * smoothstep(0.10, 0.20, raw.r - raw.b) * smoothstep(0.10, 0.20, lum));      // teeth are the yellow part: make them ivory
	float m = (1.0 - wet) * smoothstep(0.1, 0.6, rest.w) * mane * (1.0 - smoothstep(reach - 0.32, reach - 0.02, under.b - 0.03));
	ALBEDO = mix(mix(signed_coat(marked(bleach(a) * tint, rest.xyz), rest.xyz), a, wet), mane_colour(under.g, 0.5) * 0.5, m);
	ALBEDO = mix(ALBEDO, scar_colour(ALBEDO, cut.y), cut.x * (1.0 - wet) * 0.92); ALBEDO = no_glow(ALBEDO);
	float gr = gored(rest.xyz); ALBEDO = bloodied(ALBEDO, gr * mix(1.0, 0.55, wet));
	if (!FRONT_FACING) { ALBEDO = vec3(0.05, 0.012, 0.012); NORMAL = -NORMAL; }   // inside of the throat
	ROUGHNESS = mix(mix(0.85, 0.5, wet), mix(0.62, 0.34, cut.y), cut.x);
	SPECULAR = mix(0.2, 0.15, wet);
	AO = mix(1.0, 0.45, wet); float dw = damp(rest.xyz); ALBEDO *= mix(1.0, 0.27, dw); ROUGHNESS = mix(ROUGHNESS, 0.55, dw); ROUGHNESS = mix(ROUGHNESS, 0.36, gr); SPECULAR = mix(SPECULAR, 0.3, dw);
}
