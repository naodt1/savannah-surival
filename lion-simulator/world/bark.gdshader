shader_type spatial;
uniform vec3 tint=vec3(1.0);
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){ float n=vn(UV*vec2(14.0,3.0))*0.6+vn(UV*vec2(40.0,12.0))*0.4; ALBEDO=mix(vec3(0.09,0.065,0.05),vec3(0.30,0.24,0.19),n)*tint; ROUGHNESS=0.95; SPECULAR=0.1; }
