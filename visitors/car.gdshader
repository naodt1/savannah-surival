shader_type spatial;
// The whole car in one material. COLOR: colour, how open to the sky; UV: roughness, kind of surface.
// kinds: 0 plain, 1 paint, 2 metal, 3 headlamp, 4 tail lamp, 5 cloth, 6 rubber, 7 indicator, 8 roof lining
global uniform float wet;
instance uniform vec3 paint : source_color = vec3(0.30, 0.33, 0.20);
instance uniform float grime = 0.7;            // how long since it was washed
instance uniform float lamps = 0.0;            // 0 off, 1 headlights on
instance uniform float brake = 0.0;
varying vec3 p; varying vec3 n; varying flat float kind;
float h(vec3 q) { q = fract(q * 0.3183099 + vec3(0.1, 0.27, 0.41)); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float vn(vec3 q) { vec3 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { p = VERTEX; n = NORMAL; kind = floor(UV.y + 0.5); }
void fragment() {
	vec3 c = COLOR.rgb; float r = UV.x; float m = 0.0; float s = 0.5; float open = COLOR.a; int k = int(kind);
	if (k == 1) { c *= paint; c *= 0.95 + 0.1 * vn(p * 1.7); }
	if (k == 2) m = 0.85;
	if (k == 5) { float w = sin(p.x * 900.0) * sin(p.y * 900.0 + p.z * 900.0); c *= 0.86 + 0.10 * w * (1.0 - smoothstep(1.5, 5.0, -VERTEX.z)) + 0.25 * vn(p * 9.0); s = 0.15; }
	if (k == 6) s = 0.25;
	// red dust: thickest low down and behind the wheels, a film on everything that looks up
	float a = vn(p * vec3(3.0, 5.0, 2.2)) * 0.5 + vn(p * 11.0) * 0.3 + vn(p * 41.0) * 0.2;
	float behind = max(smoothstep(0.75, 0.0, abs(p.z + 0.85)), smoothstep(0.7, 0.0, abs(p.z - 2.25)));
	float low = smoothstep(0.62 + 0.25 * behind, -0.35, p.y - 0.42 + (a - 0.5) * 0.75);
	float film = 0.10 + 0.34 * smoothstep(0.35, 0.95, n.y) + 0.16 * smoothstep(0.2, 0.9, n.z);
	bool inside_ = k == 5 || k == 8;
	float d = inside_ ? 0.12 : clamp(low * 1.05 + film * (0.55 + 0.9 * a), 0.0, 0.94) * grime;
	if (k == 3 || k == 4 || k == 7) d *= 0.35;
	vec3 dust = mix(mix(vec3(0.255, 0.150, 0.085), vec3(0.36, 0.235, 0.145), a), vec3(0.105, 0.062, 0.038), wet * 0.75);
	c = mix(c, dust * (k == 6 ? 0.55 : 1.0), d); r = mix(r, 0.95, min(d * 1.5, 1.0)); s = mix(s, 0.12, min(d * 1.4, 1.0)); m *= 1.0 - d;
	if (k == 6) c = mix(c, dust * 0.8, 0.35 * grime * smoothstep(0.35, 0.8, a));
	vec3 dn = fwidth(n); float fine = clamp(dot(dn, dn) * 1.6, 0.0, 1.0); r = sqrt(min(r * r + fine, 1.0));      // thin bent edges far away would sparkle
	if (k == 1) { CLEARCOAT = 0.6 * (1.0 - min(d * 1.8, 1.0)) * (1.0 - smoothstep(0.02, 0.25, fine)); CLEARCOAT_ROUGHNESS = 0.08; }
	ALBEDO = c * (k == 1 ? mix(0.72, 1.0, open) : mix(0.5, 1.0, open)); ROUGHNESS = r; METALLIC = m; SPECULAR = s * mix(0.3, 1.0, open);
	AO = k == 1 ? mix(0.5, 1.0, open) : mix(0.25, 1.0, open); AO_LIGHT_AFFECT = 0.35;
	if (k == 3) EMISSION = vec3(1.0, 0.86, 0.62) * lamps * 14.0;
	if (k == 4) EMISSION = vec3(1.0, 0.03, 0.015) * (lamps * 0.35 + brake * 0.9);
	NORMAL = normalize(NORMAL + (vec3(vn(p * 60.0), vn(p * 60.0 + 7.0), vn(p * 60.0 + 13.0)) - 0.5) * 0.12 * d * (1.0 - smoothstep(3.0, 14.0, -VERTEX.z)));
}
