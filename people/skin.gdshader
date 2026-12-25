shader_type spatial;
// Human skin with eyes and teeth in one surface. COLOR.r = eye, COLOR.g = tooth.
// skin_map: R lighter/darker (0.5 = the person's own tone), G hollows, B lips, A hair on the skin. relief: RG young, BA old skin.
uniform sampler2D skin_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 tone = vec4(0.16, 0.075, 0.042, 0.0);      // linear colour, age
instance uniform vec4 hair = vec4(0.012, 0.009, 0.008, 0.6);      // colour, stubble on the scalp
instance uniform vec4 face = vec4(0.0, 0.5, 0.0, 0.0);      // beard, redness of the lips, dust on the legs, tears of sweat
instance uniform vec3 iris = vec3(0.045, 0.018, 0.008);
varying vec3 at;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	if (COLOR.r > 0.5) {
		float r = length(UV), a = atan(UV.y, UV.x), px = fwidth(r) + 0.004; float white = smoothstep(0.475 - px, 0.505 + px, r);
		vec3 ir = iris * (0.55 + 0.9 * h2(vec2(floor(a * 24.0), 3.0)) * smoothstep(0.15, 0.4, r)) * (1.0 + 1.2 * smoothstep(0.40, 0.22, r)); ir *= 1.0 - 0.75 * smoothstep(0.38, 0.49, r); ir = mix(ir, vec3(0.002), 1.0 - smoothstep(0.17 - px, 0.19 + px, r));
		vec3 sc = mix(vec3(0.52, 0.47, 0.41), vec3(0.42, 0.27, 0.21), smoothstep(0.62, 0.95, abs(UV.x))); sc = mix(sc, sc * vec3(0.80, 0.70, 0.55), smoothstep(0.02, 0.10, -tone.r + 0.3) * 0.4);
		ALBEDO = mix(ir, sc, white) * mix(1.0, 0.45, smoothstep(0.05, 0.42, UV.y)) * mix(1.0, 0.75, smoothstep(-0.2, -0.45, UV.y)); ROUGHNESS = mix(0.04, 0.16, white); SPECULAR = 0.6; AO = 0.8; AO_LIGHT_AFFECT = 0.3;
	} else if (COLOR.g > 0.5) {
		float g = abs(fract(UV.x) - 0.5); ALBEDO = vec3(0.60, 0.54, 0.43) * mix(1.0, 0.35, smoothstep(0.44, 0.5, g)) * mix(1.0, 0.55, UV.y); ROUGHNESS = 0.22; SPECULAR = 0.5; AO = 0.55; AO_LIGHT_AFFECT = 0.7;
	} else {
		vec4 m = texture(skin_map, UV); vec4 n4 = texture(relief, UV); float age = tone.a, t = m.r - 0.5; vec3 c = tone.rgb; float deep = 1.0 - smoothstep(0.05, 0.45, c.g);
		vec3 pale = mix(c * vec3(1.15, 0.95, 0.90), vec3(0.42, 0.235, 0.165), deep * 0.85); vec3 dark = c * mix(vec3(0.72, 0.55, 0.50), vec3(0.42, 0.38, 0.38), deep);
		vec3 col = t > 0.0 ? mix(c, pale, min(t * 2.6, 1.0)) : mix(c, dark, min(-t * 2.4, 1.0));
		float bl = texture(relief, UV * 0.13).r + texture(skin_map, UV * 0.37 + 0.2).g * 0.3; col *= 0.93 + 0.14 * smoothstep(0.3, 1.0, bl);
		vec3 lip = mix(c * vec3(1.05, 0.72, 0.70), vec3(0.40, 0.13, 0.11), mix(0.55, 0.22, deep)); col = mix(col, lip, m.b * (0.35 + 0.6 * face.y));
		// the blood shows under light skin: nose, cheeks, ears, knuckles
		float brow = smoothstep(0.55, 0.75, m.a), scalp = smoothstep(0.25, 0.42, m.a) * (1.0 - brow), beard = smoothstep(0.05, 0.17, m.a) * (1.0 - smoothstep(0.24, 0.36, m.a));
		vec3 hc = mix(hair.rgb, vec3(0.42, 0.40, 0.38), smoothstep(0.45, 1.0, age) * 0.75); float cover = brow * 0.92 + scalp * hair.a + beard * face.x; col = mix(col, hc, clamp(cover, 0.0, 0.96));
		col = mix(col, vec3(0.30, 0.17, 0.095), face.z * smoothstep(0.55, 0.0, at.y) * (0.35 + 0.4 * bl));
		ALBEDO = col; float wrinkle = smoothstep(0.25, 0.95, age); vec2 nn = mix(n4.rg, n4.ba, wrinkle) * 2.0 - 1.0; NORMAL_MAP = vec3(nn * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;
		float oily = m.b * 0.14 + smoothstep(1.35, 1.6, at.y) * 0.03; ROUGHNESS = clamp(0.56 - oily + 0.12 * age + 0.25 * cover, 0.3, 0.95); SPECULAR = 0.42 * (0.4 + 0.6 * m.g); AO = m.g; AO_LIGHT_AFFECT = 0.35;
		// light bleeds a little through skin: a soft red rim where the light turns away
		BACKLIGHT = col * vec3(0.30, 0.13, 0.09);
	}
}
