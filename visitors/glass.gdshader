shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Window glass: a dark tint you see through, more of a mirror the flatter you look at it, dust where the wipers never reach.
instance uniform float grime = 0.7;
instance uniform float lamps = 0.0;
varying vec3 p; varying flat float kind;
float h(vec2 q) { q = fract(q * vec2(123.34, 456.21)); q += dot(q, q + 45.32); return fract(q.x * q.y); }
float vn(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = VERTEX; kind = floor(UV.y + 0.5); }
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	if (kind > 2.5 || p.z < -2.2) {      // lamp glass
		ALBEDO = vec3(0.5); ALPHA = 0.14 + 0.6 * f; ROUGHNESS = 0.05; SPECULAR = 0.7; if (kind > 2.5) { EMISSION = vec3(1.0, 0.85, 0.6) * lamps * 7.0; ALPHA = mix(ALPHA, 0.8, lamps); }
	} else {
		vec2 q = abs(p.x) > 0.72 ? p.zy : p.xy; float a = vn(q * 6.0) * 0.6 + vn(q * 23.0) * 0.4;
		float d = 0.16 * a + 0.35 * smoothstep(1.55, 1.25, p.y + (a - 0.5) * 0.25);
		if (p.z < -0.4 && abs(p.x) < 0.78) { float w = min(length((p.xy - vec2(-0.42, 1.14))), length((p.xy - vec2(0.22, 1.14)))); d *= 1.0 - 0.75 * smoothstep(0.56, 0.54, w); }
		d *= grime; ALBEDO = mix(vec3(0.012, 0.018, 0.016), vec3(0.34, 0.24, 0.16), d); ALPHA = clamp(mix(0.30, 0.42, d) + 0.65 * f, 0.0, 0.96); ROUGHNESS = mix(0.03, 0.55, d); SPECULAR = 0.85;
	}
}
