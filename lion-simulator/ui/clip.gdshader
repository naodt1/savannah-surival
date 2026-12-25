shader_type canvas_item;
// Keeps everything a control draws inside a circle.
uniform vec3 disc = vec3(500.0, 344.0, 316.0);
uniform float soft = 0.8;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() { COLOR.a *= smoothstep(soft, -soft, distance(at, disc.xy) - disc.z); }
