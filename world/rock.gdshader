shader_type spatial;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 p; varying vec3 n;
float h(vec3 q){ return fract(sin(dot(q,vec3(12.98,78.23,37.7)))*43758.5); }
float vn(vec3 q){ vec3 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; n=NORMAL; }
void fragment(){ float a=vn(p*2.5)*0.5+vn(p*7.0)*0.3+vn(p*26.0)*0.2; vec3 c=mix(vec3(0.20,0.145,0.11),vec3(0.50,0.39,0.30),a); c=mix(c,vec3(0.42,0.37,0.24),smoothstep(0.6,0.75,vn(p*4.0+9.0))*0.6*smoothstep(0.2,0.8,n.y)); ALBEDO=c*tint*mix(0.6,1.0,smoothstep(-0.5,0.4,n.y)); ROUGHNESS=0.92; SPECULAR=0.2; NORMAL=normalize(NORMAL+(vec3(vn(p*14.0),vn(p*14.0+5.0),vn(p*14.0+11.0))-0.5)*0.5); }
