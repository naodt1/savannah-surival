shader_type spatial;
render_mode cull_back, alpha_to_coverage;
// Shell fur. UV2.x = shell height 0..1, COLOR.a = local fur length, TANGENT = combing direction.
#include "res://lion/looks.gdshaderinc"
#include "res://lion/mane.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float fur_length = 0.021;
uniform float density = 420.0;
uniform float lean = 1.5;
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
uniform vec3 sway = vec3(0.0);
uniform vec2 soak = vec2(0.0);      // wet up to this height, how wet
float damp(vec3 p) { return soak.y * (1.0 - smoothstep(soak.x - 0.05, soak.x + 0.04, p.y + 0.02 * sin(p.z * 40.0 + p.x * 60.0))); }
varying vec4 rest;
varying vec3 under;
varying float len;
// Muscle: fuller or leaner shoulders, neck, thighs and flanks; head, paws and tail keep their shape.
float ball(vec3 p, vec3 c, float r) { vec3 d = vec3(abs(p.x), p.yz) - c; return exp(-dot(d, d) / (r * r)); }
float muscle(vec3 p, float b) {
	float m = ball(p, vec3(0.13, 0.80, -0.48), 0.24) + 0.7 * ball(p, vec3(0.06, 0.98, -0.72), 0.17) + ball(p, vec3(0.13, 0.68, 0.36), 0.22) + 0.55 * ball(p, vec3(0.12, 0.44, -0.50), 0.13) + 0.45 * ball(p, vec3(0.10, 0.42, 0.32), 0.12) + (b > 0.0 ? 0.40 : 0.95) * ball(p, vec3(0.08, 0.70, 0.0), 0.30);
	return min(m, 1.25) * b * (b > 0.0 ? 0.062 : 0.044);
}
vec3 bleach(vec3 a) { return mix(a, vec3(1.0, 0.95, 0.86) * dot(a, vec3(0.35, 0.5, 0.15)) * 1.75, pale); }
void vertex() {
	float h = UV2.x;
	rest = CUSTOM0;
	under = COLOR.rgb;
	len = COLOR.a;
	float l = fur_length * COLOR.a * (1.0 - 0.42 * damp(rest.xyz));
	VERTEX += normalize(NORMAL) * (muscle(rest.xyz, bulk) + shaped(rest.xyz)); if (skin.y > 0.0) VERTEX += rolls(rest.xyz, NORMAL);
	VERTEX += normalize(NORMAL) * l * h * (1.0 - 0.35 * h) + TANGENT.xyz * l * h * h * lean + sway * l * h * h;
}
vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}
void fragment() {
	float h = UV2.x;
	vec3 q = rest.xyz * density;
	vec3 c = floor(q);
	vec3 r = hash3(c + 91.0);
	float d = length(fract(q) - 0.5 - (r - 0.5) * 0.45);
	float clump = hash3(floor(rest.xyz * density * 0.16) + 7.0).x;
	float height = mix(0.45, 1.0, r.x) * mix(0.8, 1.0, clump);
	float cover = (height - h) * 3.5 + 0.5 - d * mix(0.5, 1.6, h);
	if (len < 0.03) discard;
	vec3 cut = scar_n > 0 ? scars(rest.xyz) : vec3(0.0); if (cut.z > 0.5 || cut.x > 0.35 + 0.3 * r.z) discard;
	ALPHA = clamp(cover, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	vec3 a = signed_coat(marked(bleach(texture(albedo_tex, UV).rgb) * tint, rest.xyz), rest.xyz); a = mix(a, a * vec3(0.55, 0.10, 0.08), smoothstep(0.02, 0.35, cut.x) * cut.y);
	a = mix(a, mane_colour(under.g, 0.5) * 0.6, smoothstep(0.1, 0.6, rest.w) * mane * (1.0 - smoothstep(reach - 0.32, reach - 0.02, under.b - 0.03)));
	ALBEDO = no_glow(a * mix(0.62, 1.22, h) * mix(0.86, 1.12, r.y) * mix(0.92, 1.08, clump));
	float gr = gored(rest.xyz); ALBEDO = bloodied(ALBEDO, gr);
	AO = mix(0.5, 1.0, h);
	ROUGHNESS = 0.78;
	SPECULAR = 0.25; float dw = damp(rest.xyz); ALBEDO *= mix(1.0, 0.27, dw); ROUGHNESS = mix(ROUGHNESS, 0.50, dw); ROUGHNESS = mix(ROUGHNESS, 0.38, gr); SPECULAR = mix(SPECULAR, 0.38, dw);
	BACKLIGHT = no_glow(a) * 0.18 * h;
}
