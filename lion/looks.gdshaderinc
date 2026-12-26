// What makes each lion itself: shape, markings and scars. Shared by the skin and the fur. p is always the rest position.
uniform vec4 shape = vec4(0.0);      // muzzle, cheeks, legs, belly: -1 slim .. 1 full
uniform vec4 signs = vec4(0.0);      // leg spots, cub spots, dark lines on the face, pink nose: 0 .. 1
uniform float seed = 0.0;
uniform float bib = 0.9;             // white chin, lips, throat and lids
uniform int scar_n = 0;
uniform vec4 scar_a[9];              // where; w = half length + 10 * kind (0 claws, 1 gash, 2 bite, 3 notch in the ear)
uniform vec4 scar_b[9];              // along; w = healed 0..1
uniform vec4 scar_c[9];              // outwards; w = its own bend
float near2(vec3 p, vec3 c, float r) { vec3 d = vec3(abs(p.x), p.yz) - c; return exp(-dot(d, d) / (r * r)); }
float shaped(vec3 p) {
	return shape.x * 0.013 * near2(p, vec3(0.045, 0.91, -1.15), 0.075) + shape.y * 0.016 * near2(p, vec3(0.12, 0.97, -0.99), 0.085)
		+ shape.z * 0.010 * (1.0 - smoothstep(0.30, 0.55, p.y)) * smoothstep(0.05, 0.14, p.y) * step(p.z, 0.62) + shape.w * 0.034 * near2(p, vec3(0.05, 0.58, 0.08), 0.24);
}
vec3 rnd3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
vec3 signed_coat(vec3 a, vec3 p) {
	float where = signs.x * (1.0 - smoothstep(0.40, 0.68, p.y)) + signs.y * (1.0 - 0.75 * smoothstep(0.80, 0.95, p.y));
	if (where > 0.02 && p.z > -0.95) {
		vec3 q = p * vec3(17.0, 19.0, 17.0) + seed; vec3 c = floor(q); float d = 1.0;
		for (int i = 0; i < 8; i++) { vec3 o = c + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2)) - step(fract(q), vec3(0.5)); vec3 r = rnd3(o + 40.0); d = min(d, length(q - o - 0.5 - (r - 0.5) * 0.7) / mix(0.8, 1.25, r.x)); }
		a *= 1.0 - 0.52 * clamp(where, 0.0, 1.0) * smoothstep(0.46, 0.22, d);
	}
	a *= 1.0 - 0.6 * signs.z * max(near2(p, vec3(0.052, 1.0, -1.155), 0.022), max(near2(p, vec3(0.045, 0.975, -1.175), 0.018), 0.6 * near2(p, vec3(0.0, 1.13, -1.05), 0.035)));
	float lit = dot(a, vec3(0.35, 0.5, 0.15)); float w = max(near2(p, vec3(0.022, 0.846, -1.165), 0.052), max(0.62 * near2(p, vec3(0.045, 0.885, -1.215), 0.030), max(0.50 * near2(p, vec3(0.086, 1.016, -1.135), 0.017), 0.5 * near2(p, vec3(0.03, 0.84, -1.06), 0.075))));
	w = max(w, 0.40 * (1.0 - smoothstep(0.03, 0.12, p.y)));
	a = mix(a, vec3(0.84, 0.79, 0.71) * clamp(0.34 + lit * 1.9, 0.0, 1.05), clamp(w * 1.25, 0.0, 1.0) * bib);
	return mix(a, vec3(0.50, 0.25, 0.215), signs.w * 0.85 * (1.0 - smoothstep(0.12, 0.26, lit)) * smoothstep(0.25, 0.6, near2(p, vec3(0.0, 0.905, -1.255), 0.050)) * (1.0 - smoothstep(0.925, 0.945, p.y)));      // only the bare skin of the nose, not the hair above it
}
// x = how much bare skin, y = how fresh, z = a piece is missing here
vec3 scars(vec3 p) {
	vec3 o = vec3(0.0);
	for (int i = 0; i < scar_n; i++) {
		vec3 v = p - scar_a[i].xyz; float kind = floor(scar_a[i].w / 10.0); float len = scar_a[i].w - kind * 10.0;
		if (kind > 2.5) v.z = max(abs(v.z) - 0.09, 0.0);
		if (dot(v, v) > (len + 0.07) * (len + 0.07)) continue;
		if (kind > 2.5) { if (length(v + 0.004 * sin(p.zxy * 300.0)) < len) o.z = 1.0; continue; }
		float along = dot(v, scar_b[i].xyz); float across = dot(v, cross(scar_b[i].xyz, scar_c[i].xyz)); if (abs(dot(v, scar_c[i].xyz)) > 0.09) continue;
		float bend = scar_c[i].w; float m = 0.0; float rough = 0.0016 * sin(along * 260.0 + bend * 90.0);
		if (kind > 1.5) { for (int k = 0; k < 4; k++) { vec2 at = vec2(float(k & 1) - 0.5, float(k >> 1) - 0.5) * vec2(len * 1.1, len * 0.75) + bend * 0.12 * vec2(float(k) - 1.5, 1.0 - float(k & 1)); m = max(m, smoothstep(0.0135, 0.008, length(vec2(along, across) - at) + rough)); } }
		else {
			int lines = kind > 0.5 ? 1 : 3; float w = kind > 0.5 ? 0.0095 : 0.0034 + 0.032 * len;
			for (int k = 0; k < lines; k++) { float s = lines == 1 ? 0.0 : float(k) - 1.0; float t = (along - s * 0.30 * bend * len) / (len * (1.0 - 0.18 * abs(s))); if (abs(t) < 1.0) m = max(m, smoothstep(1.0, 0.55, abs(across - s * (0.009 + 0.17 * len) - bend * 0.16 * len * t * t + rough * 0.7) / (w * sqrt(1.0 - t * t) + 0.0004))); }
		}
		if (m > o.x) { o.x = m; o.y = 1.0 - scar_b[i].w; }
	}
	return o;
}
vec3 scar_colour(vec3 a, float fresh) { float l = dot(a, vec3(0.35, 0.5, 0.15)); vec3 old = mix(l > 0.42 ? vec3(0.36, 0.24, 0.21) : vec3(0.55, 0.39, 0.33), a * vec3(1.05, 0.80, 0.74), 0.25) * (l < 0.06 ? 0.62 : 1.0); return mix(old, vec3(0.15, 0.016, 0.012), smoothstep(0.1, 0.8, fresh)); }

// Loose skin rolling round him while he shakes himself: skin.x the beat, skin.y how strongly.
uniform vec2 skin = vec2(0.0);
vec3 rolls(vec3 p, vec3 n) { vec3 t = normalize(vec3(-n.y, n.x, 0.0) + vec3(1e-4)); float body = smoothstep(0.42, 0.66, p.y) * smoothstep(-1.02, -0.72, p.z) * smoothstep(0.62, 0.40, p.z); return t * sin(skin.x - (p.z + 0.9) * 2.6) * skin.y * body * 0.030; }

// Blood round the mouth after a meal: muzzle, lips and chin first, then the cheeks.
uniform float gore = 0.0; uniform vec3 gore_at = vec3(0.0, 0.88, -1.12);
float gored(vec3 p) { if (gore <= 0.01) return 0.0; float n = 0.5 + 0.25 * sin(p.x * 63.0 + p.y * 41.0) * sin(p.z * 57.0 - p.y * 23.0) + 0.25 * sin(p.x * 171.0 - p.z * 133.0) * sin(p.y * 149.0 + p.z * 71.0); float d = length((p - gore_at) * vec3(1.0, 0.92, 0.80)); return gore * smoothstep(0.055 + 0.115 * gore, 0.03 + 0.05 * gore, d + (n - 0.5) * 0.05); }
vec3 bloodied(vec3 c, float k) { return mix(c, vec3(0.190, 0.010, 0.008) * (0.45 + 1.1 * dot(c, vec3(0.5))), clamp(k * 1.15, 0.0, 0.94)); }
