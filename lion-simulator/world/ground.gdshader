shader_type spatial;
global uniform float wet;      // 0 the dry season, 1 the rains
varying vec3 wp;
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+7.1; a*=0.5; } return s; }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float a=fbm(wp.xz*0.45), b=fbm(wp.xz*5.0), c=vn(wp.xz*38.0); float dist=length(wp-CAMERA_POSITION_WORLD);
	vec3 dirt=mix(vec3(0.27,0.165,0.095),vec3(0.38,0.25,0.145),b); vec3 straw=mix(vec3(0.33,0.25,0.115),vec3(0.46,0.36,0.17),b); vec3 green=mix(vec3(0.13,0.17,0.05),vec3(0.24,0.26,0.09),b);
	straw=mix(straw,green*vec3(1.15,1.45,1.1),wet*0.82); dirt*=mix(vec3(1.0),vec3(0.80,0.80,0.78),wet);
	float cover=smoothstep(0.38,0.62,COLOR.r+wet*0.16+(a-0.5)*0.7+smoothstep(20.0,80.0,dist)*0.2);
	vec3 col=mix(dirt,straw,cover); col=mix(col,green,COLOR.g*0.75); col=mix(col,vec3(0.085,0.06,0.04),COLOR.b);
	float sand=COLOR.a*(1.0-COLOR.b); vec3 sc=mix(vec3(0.40,0.31,0.205),vec3(0.54,0.44,0.31),b)*(0.93+0.07*sin(wp.x*5.0+a*9.0+wp.z*1.2)); col=mix(col,sc,smoothstep(0.15,0.7,sand+(b-0.5)*0.4));
	float scrub=smoothstep(0.42,0.62,fbm(wp.xz*0.06+3.0))*smoothstep(30.0,120.0,dist); col=mix(col,mix(vec3(0.25,0.235,0.11),vec3(0.17,0.225,0.075),wet),scrub*0.75);
	ALBEDO=col*(0.82+0.3*c*(1.0-smoothstep(4.0,25.0,dist))); ROUGHNESS=mix(0.97,0.35,COLOR.b); SPECULAR=0.15;
	float e=0.02; float hx=fbm((wp.xz+vec2(e,0))*5.0)-b, hz=fbm((wp.xz+vec2(0,e))*5.0)-b; float k=1.6*(1.0-smoothstep(6.0,40.0,dist));
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(hx*k,0.0,hz*k,0.0)).xyz);
}
