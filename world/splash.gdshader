shader_type particles;
// Puts each splash on the ground near the eye: the height comes from the same map the land is drawn from.
uniform sampler2D land : filter_nearest, repeat_disable; uniform float size=2880.0; uniform float grid=2.0; uniform vec3 eye=vec3(0.0);
float h1(uint n){ n=(n^61u)^(n>>16u); n*=9u; n^=n>>4u; n*=0x27d4eb2du; n^=n>>15u; return float(n)/4294967295.0; }
float at(vec2 w){ vec2 g=(w+size*0.5)/grid; ivec2 i=ivec2(floor(g)); vec2 f=fract(g); ivec2 m=ivec2(int(size/grid+0.5)); ivec2 a=clamp(i,ivec2(0),m), b=clamp(i+1,ivec2(0),m); return mix(mix(texelFetch(land,a,0).r,texelFetch(land,ivec2(b.x,a.y),0).r,f.x),mix(texelFetch(land,ivec2(a.x,b.y),0).r,texelFetch(land,b,0).r,f.x),f.y); }
void start(){
	uint s=NUMBER*747796405u+RANDOM_SEED; float r=sqrt(h1(s))*11.0, a=h1(s+17u)*6.2831; vec2 w=eye.xz+vec2(cos(a),sin(a))*r; float k=0.6+0.8*h1(s+5u);
	TRANSFORM=mat4(vec4(k,0.0,0.0,0.0),vec4(0.0,k,0.0,0.0),vec4(0.0,0.0,k,0.0),vec4(w.x,at(w)+0.01,w.y,1.0)); VELOCITY=vec3(0.0); CUSTOM.y=0.0; COLOR=vec4(1.0);
}
void process(){ CUSTOM.y+=DELTA/LIFETIME; COLOR.a=1.0-CUSTOM.y; }
