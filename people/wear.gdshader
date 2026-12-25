shader_type spatial;
render_mode cull_disabled;
// Clothes, beads, hair, shoes in one surface. UV2.x = what it is (0, 1 cloth; 2 beads, 3 string, 4 leather, 5 metal, 6 plaits, 7 hat, 8 glass, 9 canvas, 10 hair, 11 sole, 12 collar, 13 black, 14 skin seen from far), UV2.y = piece.
// COLOR: hollows, how far down a skirt, extra, loose edge of a cape. CUSTOM0 = place in the bind pose, w = 1 for a skirt.
uniform vec3 rest_thigh; uniform vec3 rest_shin; uniform vec3 rest_foot;
instance uniform vec4 cloth_a : source_color = vec4(0.55, 0.03, 0.03, 0.0);      // colour, and in a: pattern / 16
instance uniform vec4 cloth_b : source_color = vec4(0.05, 0.06, 0.25, 0.0);      // the second colour of the first cloth
instance uniform vec4 cloth_c : source_color = vec4(0.55, 0.03, 0.03, 0.0);      // the other cloth
instance uniform vec4 cloth_d : source_color = vec4(0.02, 0.02, 0.03, 0.0);
instance uniform vec4 hair_c = vec4(0.012, 0.009, 0.008, 0.0);
instance uniform vec4 skin_c = vec4(0.16, 0.075, 0.042, 0.0);
instance uniform int pieces = 65535;      // bit per piece: worn or not
instance uniform float seed = 0.0;
instance uniform vec4 turn = vec4(0.0, 0.0, 0.0, 1.0);      // the pelvis
instance uniform vec4 hip_l; instance uniform vec4 hip_r; instance uniform vec4 knee_l; instance uniform vec4 knee_r; instance uniform vec4 foot_l; instance uniform vec4 foot_r;      // hip.w: 1 = skirt follows the legs
instance uniform vec4 swing = vec4(0.0);      // where the loose cloth lags behind, metres; w: wind
varying flat ivec2 what; varying vec3 lp;
vec3 rot(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec3 rot_to(vec3 a, vec3 b, vec3 v) { vec3 k = cross(a, b); float c = dot(a, b); return v * c + cross(k, v) + k * (dot(k, v) / (1.0 + max(c, -0.95))); }
// direction of cloth hanging before (fr > 0) or behind a leg: pushed by the leg on that side, only half drawn along on the other
vec3 drape(vec3 d, vec3 F, float fr, float slack) { float f = dot(d, F); float k = smoothstep(-0.16, 0.16, fr * f * 2.0); vec3 o = d - F * f * (1.0 - mix(slack, 1.0, k)); return normalize(o); }
vec3 leg(vec3 r, float sx, vec3 hip, vec3 knee, vec3 foot) {
	vec3 m = vec3(sx, 1.0, 1.0), H = rest_thigh * m, K = rest_shin * m; vec3 F = rot(turn, vec3(0.0, 0.0, -1.0)); vec3 o = r - H; float fr = clamp(-o.z / 0.10, -1.0, 1.0);
	vec3 a0 = rot(turn, normalize(K - H)), t = normalize(knee - hip); float up = smoothstep(0.75, 0.25, -t.y); vec3 a1 = normalize(mix(drape(t, F, fr, 0.35), t, up));
	float below = max(K.y - r.y, 0.0); vec3 ra = vec3(r.x, max(r.y, K.y), r.z); vec3 p = hip + rot_to(a0, a1, rot(turn, ra - H));
	if (below > 0.0) {
		vec3 s = normalize(foot - knee), g = vec3(0.0, -1.0, 0.0); float f = dot(s, F); float fw = mix(min(f, 0.05 * f), max(f, 0.05 * f), smoothstep(-0.7, 0.7, fr)); vec3 d = normalize(s - F * (f - fw)); d = normalize(mix(d, g, 0.35 * up * smoothstep(0.0, 1.0, fr)));
		vec3 out_ = vec3(t.x, 0.0, t.z) * up * max(fr, 0.0) * 0.075; p += d * below + out_ * smoothstep(0.0, 0.07, below); }
	return p; }
vec3 skirt(vec3 r) {
	float w = smoothstep(-1.0, 1.0, r.x / (rest_thigh.x * 1.15)); vec3 p = mix(leg(r, -1.0, hip_l.xyz, knee_l.xyz, foot_l.xyz), leg(r, 1.0, hip_r.xyz, knee_r.xyz, foot_r.xyz), w); return p; }
float h1(float x) { return fract(sin(x * 91.17 + seed * 7.31) * 43758.5453); }
void vertex() {
	what = ivec2(int(UV2.x + 0.5), int(UV2.y + 0.5)); lp = VERTEX;
	if (what.x > 1 && what.x < 14 && ((pieces >> what.y) & 1) == 0) VERTEX = vec3(0.0, 0.8, 0.0);
	else {
		float s = COLOR.g, c = COLOR.a; vec3 wave = vec3(sin(TIME * 2.1 + CUSTOM0.x * 9.0 + CUSTOM0.y * 5.0 + seed), 0.0, sin(TIME * 1.7 + CUSTOM0.x * 7.0 - CUSTOM0.y * 6.0 + seed * 2.0)) * (0.004 + 0.02 * swing.w);
		if (CUSTOM0.w > 0.5 && hip_l.w > 0.5) {
			vec3 r = CUSTOM0.xyz; float k = smoothstep(0.02, -0.12, r.y - rest_thigh.y - 0.06);
			if (k > 0.0) { vec3 iq = NORMAL; vec4 q = vec4(-turn.xyz, turn.w); vec3 n0 = rot(q, iq); vec3 a = normalize(cross(n0, abs(n0.y) < 0.8 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), b = cross(n0, a); vec3 p = skirt(r), pa = skirt(r + a * 0.02), pb = skirt(r + b * 0.02); vec3 n = normalize(cross(pa - p, pb - p)); n *= sign(dot(cross(a, b), n0)); VERTEX = mix(VERTEX, p, k); NORMAL = normalize(mix(NORMAL, n, k)); }
			VERTEX += (swing.xyz + wave) * s * s; }
		else if (c > 0.0) VERTEX += (swing.xyz * 0.7 + wave) * c * c;
		VERTEX.y = max(VERTEX.y, 0.012); lp = VERTEX; } }
float band(float x, float a, float b) { float w = fwidth(x) * 0.7 + 0.012; return (smoothstep(a - w, a + w, x) - smoothstep(b - w, b + w, x)); }
float tartan(float x, int k) { float f = abs(fract(x) - 0.5) * 2.0; if (k == 1) return band(f, 0.56, 1.2) ; if (k == 2) return band(f, 0.80, 1.2) + band(f, 0.52, 0.62) + band(f, 0.34, 0.40); if (k == 3) return band(f, 0.86, 1.2); return band(f, 0.42, 1.2) - 0.8 * band(f, 0.66, 0.76); }
vec3 woven(vec4 a, vec3 b, vec2 uv, out float thick) {
	int k = int(a.a * 16.0 + 0.5); thick = 1.0; vec3 c = a.rgb; float far = clamp(length(fwidth(uv)) * 0.5, 0.0, 1.0);
	if (k >= 1 && k <= 4) { vec2 q = uv / (k == 3 ? 4.25 : 8.5); float u = tartan(q.x, k), v = tartan(q.y, k), tw = mix(step(0.5, fract((uv.x + uv.y) * 2.2)), 0.5, clamp(far * 5.0, 0.0, 1.0)); c = mix(a.rgb, b, mix(u, v, mix(0.5, tw, 0.35))); if (k == 2) c = mix(c, vec3(0.55, 0.50, 0.45), 0.5 * (band(abs(fract(q.x) - 0.5) * 2.0, 0.16, 0.20) + band(abs(fract(q.y) - 0.5) * 2.0, 0.16, 0.20)) * 0.5); }
	else if (k == 5) { c = mix(a.rgb, b, band(fract(uv.x / 8.5 * 2.0), 0.0, 0.42)); }      // broad stripes
	else if (k == 6) { // printed cloth with a border and rows of drops
		vec2 q = uv / vec2(8.5, 9.0); q.x += 0.5 * floor(mod(q.y, 2.0)); vec2 g = fract(q) - 0.5; float w = fwidth(q.y) + 0.02, d = length(g * vec2(1.0, 1.15 + 0.5 * g.y)); float m = smoothstep(0.34 + w, 0.34, d) - smoothstep(0.25 + w, 0.25, d) + smoothstep(0.13 + w, 0.13, d); vec2 e = fract(q + 0.5) - 0.5; m += smoothstep(0.10 + w, 0.10, length(e)); c = mix(a.rgb, b, clamp(m, 0.0, 1.0)); }
	else if (k == 7) { // the same with light flowers
		vec2 q = uv / 8.5; vec2 g = fract(q) - 0.5; float an = atan(g.y, g.x), w = fwidth(q.y) + 0.02, d = length(g); float m = smoothstep(w, 0.0, d - 0.30 - 0.10 * cos(an * 5.0 + floor(q.x) * 1.7)); c = mix(a.rgb, b, m); c = mix(c, vec3(0.75, 0.55, 0.10), smoothstep(w, 0.0, d - 0.10)); }
	else if (k == 8) { c = mix(a.rgb, b, 0.55 * band(fract(uv.x / 2.2), 0.0, 0.18)); }      // fine shirt stripes
	else if (k == 9) { c = mix(a.rgb, b, 0.5 * band(fract(uv.x / 5.0), 0.0, 0.45) + 0.5 * band(fract(uv.y / 5.0), 0.0, 0.45)); }
	float th = mix(sin(uv.x * 26.0) * sin(uv.y * 26.0) * 0.10, 0.0, clamp(far * 14.0, 0.0, 1.0)); float worn = sin(uv.x * 0.21 + seed) * sin(uv.y * 0.17 + seed * 3.0); return c * (0.96 + th + 0.05 * worn); }
const vec3 BEAD[7] = vec3[](vec3(0.72, 0.70, 0.64), vec3(0.50, 0.018, 0.015), vec3(0.02, 0.06, 0.32), vec3(0.72, 0.20, 0.015), vec3(0.02, 0.17, 0.055), vec3(0.75, 0.48, 0.02), vec3(0.010, 0.010, 0.012));
void fragment() {
	int k = what.x; float ao = COLOR.r; ROUGHNESS = 0.92; SPECULAR = 0.25; vec3 N = NORMAL; if (dot(N, VIEW) < -0.2 && k < 2) N = -N; float t; vec3 c;
	if (k < 2 || k == 12) {
		if (k == 0) c = woven(cloth_a, cloth_b.rgb, UV, t); else c = woven(cloth_c, cloth_d.rgb, k == 12 ? UV * 1.5 : UV, t); if (!FRONT_FACING) { c *= 0.80; }
		// dust gathers at the hem
		c = mix(c, vec3(0.32, 0.19, 0.11), 0.28 * smoothstep(0.45, 0.05, lp.y)); BACKLIGHT = c * 0.30; ao = ao * ao; }
	else if (k == 2 || k == 3) {
		vec2 q = vec2(UV.x / 0.36, UV.y / 0.36); if (k == 3) q = vec2(UV.x / 0.42, floor(UV.y * 5.0)); float row = floor(q.y), id = float(what.y) + floor(COLOR.b * 10.0) * 3.0; int ci;
		if (COLOR.b > 0.45 && COLOR.b < 0.55) { float r2 = floor(row / 2.0); ci = int(h1(r2 + id * 5.0) * 6.0); if (r2 == 0.0) ci = 0; float seg = fract(UV.x / 12.0); if (seg < 0.10 && h1(r2 + 40.0) > 0.4) ci = (ci + 3) % 6; }      // a flat collar: ring after ring
		else { float seg = floor(UV.x / 2.0), bl = floor(h1(id + 3.0) * 3.0); ci = int(h1(row * (bl < 1.0 ? 1.0 : 0.0) + id * 3.0 + mod(seg, 4.0) * 7.0) * 6.6); if (mod(seg, 2.0) < 0.5) ci = int(h1(id * 11.0) * 2.0); if (k == 3) ci = int(h1(floor(q.x / 6.0) + id) * 6.6); }
		c = BEAD[ci]; float fw = max(fwidth(q.x), fwidth(q.y)), near = clamp(1.4 - fw * 2.4, 0.0, 1.0); vec2 g = fract(q) - 0.5; float d = dot(g, g) * 4.0; c *= mix(0.86, mix(1.08, 0.30, smoothstep(0.45, 1.25, d)), near); vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); vec2 ux = dFdx(q), uy = dFdy(q); float det = ux.x * uy.y - uy.x * ux.y;
		if (near > 0.0 && abs(det) > 1e-6 && k == 2) { vec3 T = normalize((dx * uy.y - dy * ux.y) * sign(det)), B = normalize((dy * ux.x - dx * uy.x) * sign(det)); N = normalize(N + (T * g.x + B * g.y) * 1.5 * near); } ROUGHNESS = mix(0.45, 0.26, near); SPECULAR = 0.5; if (!FRONT_FACING && k == 2) { c = vec3(0.16, 0.09, 0.05); ROUGHNESS = 0.9; } }
	else if (k == 4) { c = vec3(0.075, 0.038, 0.020) * (0.8 + 0.5 * h1(floor(seed * 9.0))); ROUGHNESS = 0.62; if (what.y == 0) c = mix(c, vec3(0.20, 0.13, 0.08), 0.45); }
	else if (k == 5) { c = vec3(0.62, 0.60, 0.56); METALLIC = 0.9; ROUGHNESS = 0.34; }
	else if (k == 6) { float x = COLOR.b > 0.02 ? UV.x * 1.9 : UV.x / 0.62; float s = abs(fract(x) - 0.5) * 2.0, fine = clamp(1.3 - fwidth(x) * 1.5, 0.0, 1.0); float tw = COLOR.b > 0.02 ? 0.0 : sin(UV.y * 9.0 + floor(x) * 2.0) * 0.12; c = hair_c.rgb * mix(0.75, mix(1.25, 0.30, smoothstep(0.45, 1.0, s + tw)), fine); ROUGHNESS = 0.58; SPECULAR = 0.4; }
	else if (k == 7) { c = hair_c.a > 0.5 ? vec3(0.42, 0.33, 0.21) : vec3(0.21, 0.15, 0.085); c *= 0.94 + 0.06 * sin(UV.x * 40.0) * sin(UV.y * 40.0); if (COLOR.b > 0.5) c *= 0.35; ROUGHNESS = 0.9; if (!FRONT_FACING) c *= 0.6; }
	else if (k == 8) { c = vec3(0.012, 0.011, 0.010); ROUGHNESS = 0.06; SPECULAR = 0.7; }
	else if (k == 9) { c = h1(5.0) > 0.5 ? vec3(0.085, 0.095, 0.060) : vec3(0.05, 0.07, 0.10); if (COLOR.b > 0.5) c *= 0.7; ROUGHNESS = 0.85; }
	else if (k == 10) { float st = sin(UV.x * 23.0 + sin(UV.y * 0.7) * 2.0) * 0.5 + 0.5, st2 = sin(UV.x * 61.0 + UV.y * 0.6) * 0.5 + 0.5; float fine = clamp(1.2 - fwidth(UV.x) * 8.0, 0.0, 1.0); c = hair_c.rgb * mix(1.0, 0.55 + 0.6 * st + 0.35 * st2, fine); ROUGHNESS = 0.55; SPECULAR = 0.45; }
	else if (k == 11) { c = vec3(0.022, 0.020, 0.018); ROUGHNESS = 0.95; }
	else if (k == 14) { c = skin_c.rgb; ROUGHNESS = 0.6; if (hair_c.a < -0.5) c *= 0.9; }
	else { c = vec3(0.015); ROUGHNESS = 0.35; SPECULAR = 0.5; }
	NORMAL = N; ALBEDO = c; AO = ao; AO_LIGHT_AFFECT = 0.45; }
