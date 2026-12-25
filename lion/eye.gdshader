shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 iris = vec3(1.0);
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * 0.85 * iris;
	ROUGHNESS = 0.06; SPECULAR = 0.6; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02;
}
