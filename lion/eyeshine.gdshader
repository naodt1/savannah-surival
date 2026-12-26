shader_type spatial;
// The mirror behind a cat's retina: in the dark its eyes give the light back, white with a breath of green, as long as it looks your way.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
global uniform float night;
instance uniform float open = 1.0;
varying float k; varying float near;
void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = max(length(c), 0.01); float big = length(MODEL_MATRIX[0].xyz); vec3 to = -c / d;
	float pixel = d * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float r = max(UV2.x * big * 1.35, pixel * 3.4);                      // far away it stays a point of light
	k = night * open * smoothstep(0.12, 0.55, dot(n, to)) * (1.0 - smoothstep(140.0, 260.0, d));
	near = 1.0 - smoothstep(pixel * 6.0, pixel * 22.0, UV2.x * big);       // 1 far away, 0 when you stand before him
	c += to * (0.03 + 0.05 * near) * big; c.xy += (UV - 0.5) * 2.0 * r * step(0.004, k);
	VERTEX = c; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; p.y *= mix(1.18, 1.0, near); float r = length(p); float core = smoothstep(mix(0.62, 0.70, near), mix(0.30, 0.32, near), r); float halo = pow(max(1.0 - r, 0.0), 2.2);
	ALBEDO = (mix(vec3(0.80, 0.94, 0.78), vec3(0.98, 1.0, 0.95), core) * core * mix(0.85, 1.5, near) + vec3(0.72, 0.95, 0.70) * halo * mix(0.12, 0.40, near)) * k;
}
