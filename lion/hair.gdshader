shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Mane / tuft cards. CUSTOM0: x = root-to-tip, y = length, z = random, w = stiffness. TANGENT = strand direction.
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sway = vec3(0.0);
uniform float wind = 1.0;
uniform float grow = 1.0;      // how long the hair is, 1 = a full mane
uniform float shade = 1.0;
uniform float pale = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
varying float tip;
varying float rnd;
varying vec3 col;
varying vec3 dir;
void vertex() {
	tip = CUSTOM0.x; rnd = CUSTOM0.z;
	col = pow(COLOR.rgb, vec3(2.2)); col = mix(col, vec3(1.0, 0.93, 0.80) * (0.16 + dot(col, vec3(0.35, 0.5, 0.15)) * 2.2), pale) * tint;
	VERTEX -= TANGENT.xyz * tip * CUSTOM0.y * (1.0 - grow);
	float b = grow * tip * tip * CUSTOM0.y * (1.0 - CUSTOM0.w);
	float t = TIME * (1.6 + rnd);
	vec3 gust = vec3(sin(t + rnd * 6.0), 0.35 * sin(t * 1.7 + rnd * 9.0), cos(t * 0.8 + rnd * 4.0)) * 0.10 * wind;
	vec3 push = sway * (0.7 + 0.6 * rnd) + gust;
	float into = dot(push, NORMAL);
	push -= NORMAL * min(into, 0.0);
	VERTEX += push * b;
	dir = normalize((MODELVIEW_MATRIX * vec4(TANGENT.xyz, 0.0)).xyz);
}
void fragment() {
	vec4 s = texture(strands, UV);
	float lod = textureQueryLod(strands, UV).x;
	ALPHA = clamp(s.a * (1.0 + 0.35 * lod), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = col * shade * mix(0.62, 1.22, s.r) * mix(0.72, 1.08, tip);
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.55, tip));
	ROUGHNESS = 0.6; SPECULAR = 0.3;
	BACKLIGHT = col * 0.35 * tip;
}
void light() {
	// wrapped diffuse plus a Kajiya-Kay strand highlight
	float nl = clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI + max(-dot(NORMAL, LIGHT), 0.0) * BACKLIGHT * ATTENUATION * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float th = dot(dir, hv);
	SPECULAR_LIGHT += pow(sqrt(max(1.0 - th * th, 0.0)), 60.0) * nl * ATTENUATION * LIGHT_COLOR * 0.02;
}
