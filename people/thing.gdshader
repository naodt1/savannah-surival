shader_type spatial;
// Sticks, spears, clubs, gourds. COLOR.a: iron.
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() { float g = sin(at.y * 210.0 + sin(at.x * 300.0) * 2.0) * sin(at.y * 37.0 + at.z * 160.0); ALBEDO = COLOR.rgb * (1.0 + mix(0.22, 0.05, COLOR.a) * g); METALLIC = COLOR.a * 0.85; ROUGHNESS = mix(0.62, 0.40, COLOR.a); SPECULAR = 0.4; }
