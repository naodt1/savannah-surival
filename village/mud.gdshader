shader_type spatial;
render_mode cull_disabled;
// Dung and mud plastered on a frame of sticks. COLOR: r inside (dark, warm at night when a fire burns), g wood instead of mud, b wetness near the ground
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float glow=0.0;
varying vec3 p; varying vec3 n0; varying float id;
float h(vec2 q){ return fract(sin(dot(q,vec2(12.98,78.23)))*43758.5); }
float vn(vec2 q){ vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ p=VERTEX; n0=NORMAL; id=h(floor(MODEL_MATRIX[3].xz)); }
void fragment(){
	vec2 su=UV*0.5+vec2(id*7.0,id*3.0); vec2 tu=p.xz*0.5+id*5.0; float up=smoothstep(0.45,0.75,n0.y);
	vec3 cs=texture(mud,su).rgb, ct=texture(mud,tu).rgb; vec3 c=mix(cs,ct,up);
	vec3 a=texture(relief,su).xyz*2.0-1.0, b=texture(relief,tu).xyz*2.0-1.0; vec3 T=normalize(cross(vec3(0,1,0),n0)+vec3(1e-4,0,0)); vec3 B=cross(n0,T);
	vec3 bump=mix(T*a.x+B*a.y,vec3(b.x,0.0,-b.y),up)*(1.0-COLOR.g); float far=length(VERTEX);
	c*=mix(vec3(2.2,2.35,2.5),vec3(3.1,3.1,3.1),id*0.6+0.4*vn(p.xz*1.3+id*9.0));
	c=mix(c,vec3(0.40,0.345,0.275)*(0.75+0.35*vn(p.xz*23.0)+0.2*vn(p.xz*2.1)),up*0.72);                      // the roof is dry, grey and dusty
	c*=mix(1.0,0.70,COLOR.b*(0.6+0.4*vn(UV*vec2(3.0,9.0))));
	c=mix(c,vec3(0.34,0.205,0.125),smoothstep(0.35,0.95,COLOR.b)*0.45);                  // red earth splashed up by the rain
	float g=vn(UV*vec2(38.0,3.0)); c=mix(c,mix(vec3(0.13,0.105,0.08),vec3(0.31,0.26,0.205),g),COLOR.g);
	float in_=COLOR.r; ALBEDO=c*mix(1.0,0.06,in_); AO=1.0-0.8*in_;
	EMISSION=vec3(1.0,0.42,0.13)*glow*in_*in_*(0.55+0.45*id)*(0.85+0.15*sin(TIME*7.0+id*40.0))*0.55;
	vec3 nn=normalize(n0+(FRONT_FACING?1.0:-1.0)*bump*0.9*(1.0-smoothstep(25.0,70.0,far))); NORMAL=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(nn,0.0)).xyz); if(!FRONT_FACING) NORMAL=-NORMAL;
	ROUGHNESS=0.95; SPECULAR=0.12;
}
