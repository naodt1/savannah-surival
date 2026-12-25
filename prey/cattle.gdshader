shader_type spatial;
// The hide of one zebu. The texture holds no colours, only how light the hair is (r), dark points (g) and pale parts (b); each animal brings its own coat.
uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform vec3 coat : source_color = vec3(0.50, 0.27, 0.15);
instance uniform vec3 second : source_color = vec3(0.86, 0.82, 0.75);      // colour of the patches
instance uniform vec4 marks = vec4(0.0, 0.0, 0.6, 0.5);                   // which pattern, how much of it, dark points, pale belly
instance uniform float hump = 0.0;
varying vec3 r; varying float far;
float h(vec3 q){ return fract(sin(dot(q,vec3(12.98,78.23,37.7)))*43758.5); }
float vn(vec3 q){ vec3 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ r=CUSTOM0.xyz; VERTEX+=NORMAL*CUSTOM0.w*hump; far=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); }
void fragment(){
	vec3 m=texture(map,UV).rgb; vec3 c=coat; float s=floor(marks.x*97.0); vec3 q=r+vec3(s*1.7,s*0.9,s*2.3);
	if(marks.y>0.001){
		float edge=far<30.0?(vn(q*26.0)-0.5)*0.055+(vn(q*vec3(150.0,60.0,60.0))-0.5)*0.035:0.0; float n=vn(q*3.1)*0.62+vn(q*7.3)*0.27+vn(q*17.0)*0.11+edge; n+=smoothstep(0.75,0.45,r.y)*0.10;
		float w=0.62-0.36*marks.y; float k=smoothstep(w-0.014,w+0.014+far*0.0006,n); c=mix(c,second,k); m.g*=1.0-0.8*k; }
	else c*=0.90+0.20*vn(q*2.6);
	float lum=dot(coat,vec3(0.3,0.6,0.1)); vec3 dark=mix(coat*0.16,vec3(0.012,0.010,0.009),0.55); c=mix(c,dark,m.g*marks.z); c=mix(c,mix(c,vec3(0.62,0.55,0.44),0.62)*(0.55+0.45*smoothstep(0.0,0.12,lum)),m.b*marks.w);
	float hoof=smoothstep(0.078,0.066,r.y); c=mix(c,vec3(0.030,0.024,0.020),hoof);
	float nose=smoothstep(-1.318,-1.342,r.z+(r.y-1.05)*0.25)*step(0.98,r.y); c=mix(c,vec3(0.075,0.062,0.058)*(0.55+0.45*smoothstep(-1.36,-1.335,r.z)),nose*0.9);
	c=mix(c,vec3(0.24,0.16,0.10),smoothstep(0.55,0.05,r.y)*0.22*(1.0-hoof*0.4));      // dust on the legs
	ALBEDO=c*(0.20+1.02*m.r); NORMAL_MAP=texture(relief,UV).rgb; NORMAL_MAP_DEPTH=1.0;
	ROUGHNESS=mix(mix(0.74,0.62,smoothstep(0.1,0.0,lum)),0.36,max(nose*0.9,hoof*0.5)); SPECULAR=0.28;
	RIM=0.12; RIM_TINT=0.6;
}
