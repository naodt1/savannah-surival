shader_type spatial;
global uniform float wet;      // 0 the dry season, 1 the rains
varying vec3 wp;
float h21(vec2 p){ uvec2 q=uvec2(ivec2(p)); uint n=q.x*1597334673u^q.y*3812015801u; n=(n^(n>>15u))*2246822519u; n^=n>>13u; return float(n>>8u)/16777215.0; }      // whole numbers: stays fine far from the middle
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+7.1; a*=0.5; } return s; }
uniform sampler2D land : filter_nearest, repeat_disable; uniform sampler2D paint : filter_nearest, repeat_disable; uniform sampler2D road : filter_linear, repeat_disable; uniform float size=2880.0; uniform float grid=2.0; uniform bool sheet=true;      // a flat sheet to be lifted, or land that already has its shape

float at(ivec2 p){ return texelFetch(land,p,0).r; }
void vertex(){
	if(!sheet){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } else {
	vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; ivec2 p=ivec2(round((w+size*0.5)/grid)); int top=int(size/grid+0.5); VERTEX.y+=at(p);
	ivec2 a=max(p-1,ivec2(0)), b=min(p+1,ivec2(top)); NORMAL=normalize(vec3((at(ivec2(a.x,p.y))-at(ivec2(b.x,p.y)))/(float(b.x-a.x)*grid),1.0,(at(ivec2(p.x,a.y))-at(ivec2(p.x,b.y)))/(float(b.y-a.y)*grid)));
	COLOR=texelFetch(paint,p,0); wp=vec3(w.x,VERTEX.y+MODEL_MATRIX[3].y,w.y); }
}
void fragment(){
	float a=fbm(wp.xz*0.45), b=fbm(wp.xz*5.0), c=vn(wp.xz*38.0); float dist=length(wp-CAMERA_POSITION_WORLD);
	vec3 dirt=mix(vec3(0.205,0.142,0.095),vec3(0.315,0.228,0.150),b); vec3 straw=mix(vec3(0.33,0.25,0.115),vec3(0.46,0.36,0.17),b); vec3 green=mix(vec3(0.13,0.17,0.05),vec3(0.24,0.26,0.09),b);
	straw=mix(straw,green*vec3(1.15,1.45,1.1),wet*0.82); dirt*=mix(vec3(1.0),vec3(0.80,0.80,0.78),wet);
	float cover=smoothstep(0.38,0.62,COLOR.r+wet*0.16+(a-0.5)*0.7+smoothstep(20.0,80.0,dist)*0.2);
	vec3 col=mix(dirt,straw,cover); col=mix(col,green,COLOR.g*0.75); col=mix(col,vec3(0.085,0.06,0.04),COLOR.b);
	float sand=COLOR.a*(1.0-COLOR.b); vec3 sc=mix(vec3(0.37,0.285,0.195),vec3(0.51,0.41,0.295),b)*(0.93+0.07*sin(wp.x*5.0+a*9.0+wp.z*1.2)); col=mix(col,sc,smoothstep(0.15,0.7,sand+(b-0.5)*0.4));
	vec2 rd=texture(road,(wp.xz+size*0.5+grid*0.5)/(size+grid)).rg; float off=(rd.x-0.5)*16.0+(a-0.5)*0.5, side=abs(off); float way=smoothstep(0.55,0.95,rd.y);      // a dirt track: two pale ruts, dry grass between them, dusty edges
	float dust=way*smoothstep(3.0,1.7,side+(b-0.5)*1.1); float rut=way*smoothstep(0.52,0.20,abs(side-0.95)); vec3 dc=mix(vec3(0.42,0.315,0.215),vec3(0.55,0.44,0.32),b)*mix(1.0,0.72,wet);
	col=mix(col,dc*0.90,dust*0.86); col=mix(col,straw*0.92,way*smoothstep(0.42,0.12,side)*0.55*smoothstep(0.4,0.6,b)); col=mix(col,dc*(1.06-0.03*sin(wp.x*9.0+wp.z*9.0)),rut);
	float scrub=smoothstep(0.42,0.62,fbm(wp.xz*0.06+3.0))*smoothstep(30.0,120.0,dist); col=mix(col,mix(vec3(0.25,0.235,0.11),vec3(0.17,0.225,0.075),wet),scrub*0.75);
	ALBEDO=col*(0.82+0.3*c*(1.0-smoothstep(4.0,25.0,dist))); ROUGHNESS=mix(0.97,0.35,COLOR.b); SPECULAR=0.15;
	float e=0.02; float hx=fbm((wp.xz+vec2(e,0))*5.0)-b, hz=fbm((wp.xz+vec2(0,e))*5.0)-b; float k=1.6*(1.0-smoothstep(6.0,40.0,dist));
	k*=1.0-0.5*rut; NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(hx*k,0.0,hz*k,0.0)).xyz);
}
