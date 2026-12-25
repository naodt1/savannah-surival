// The colours of a mane, from the face outwards. Shared by the hair and by the skin and fur beneath it.
uniform vec3 mane_in : source_color = vec3(0.72, 0.52, 0.32);
uniform vec3 mane_mid : source_color = vec3(0.45, 0.27, 0.15);
uniform vec3 mane_out : source_color = vec3(0.10, 0.08, 0.08);
uniform float mane_split = 0.42;     // where the dark hair begins
uniform float reach = 0.5;           // how far over the shoulders and belly it grows, 0..1
vec3 mane_colour(float zone, float n) {
	float z = zone + (n - 0.5) * 0.30;
	return mix(mix(mane_in, mane_mid, smoothstep(0.02, mane_split + 0.04, z)), mane_out, smoothstep(mane_split - 0.18, mane_split + 0.34, z));
}

// Even white fur gives back only part of the light: without this it glows in a low sun.
vec3 no_glow(vec3 c) { float m = max(c.r, max(c.g, c.b)); return m > 0.42 ? c * (0.42 + 0.28 * (1.0 - exp((0.42 - m) / 0.28))) / m : c; }
