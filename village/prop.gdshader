shader_type spatial;
render_mode cull_disabled;
// Small things of the household: the colour is on the mesh, UV.x says what it is made of: 0 wood, 1 hide, 2 smooth (gourd, clay, plastic)
varying vec3 p;
float h(vec3 q){ return fract(sin(dot(q,vec3(12.98,78.23,37.7)))*43758.5); }
float vn(vec3 q){ vec3 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ p=VERTEX; }
void fragment(){
	float hide=step(0.5,UV.x)*step(UV.x,1.5), smth=step(1.5,UV.x); float n=vn(p*38.0)*0.6+vn(p*11.0)*0.4; vec3 c=pow(COLOR.rgb,vec3(2.2))*mix(0.62+0.76*n,0.9+0.2*n,smth);
	c=mix(c,c*vec3(0.55,0.50,0.46),hide*smoothstep(0.52,0.62,vn(p*3.4+5.0))*0.5); ALBEDO=c; ROUGHNESS=mix(0.93,0.48,smth); SPECULAR=mix(0.1,0.35,smth); if(!FRONT_FACING) NORMAL=-NORMAL;
}
