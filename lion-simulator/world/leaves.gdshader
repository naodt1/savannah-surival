shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
global uniform float wet; uniform float dark=1.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
void vertex(){ vec3 o=MODEL_MATRIX[3].xyz; VERTEX.xz+=vec2(sin(TIME*1.3+VERTEX.x*2.0+o.x),cos(TIME*1.1+VERTEX.z*2.0))*0.02; }
void fragment(){
	vec2 q=UV*7.0+COLOR.r*31.0; vec2 c=floor(q); vec2 f=fract(q)-0.5; float a=h(c)*6.283; vec2 d=vec2(cos(a)*f.x+sin(a)*f.y,-sin(a)*f.x+cos(a)*f.y);
	float leaf=1.0-length(d*vec2(1.0,2.1))*2.1; float edge=1.0-smoothstep(0.32,0.5,length(UV-0.5)); ALPHA=clamp(leaf*3.0+0.5,0.0,1.0)*step(0.18,h(c+3.0))*edge;
	float close=length(VERTEX); if(close<4.2) ALPHA*=step(h(floor(FRAGCOORD.xy*0.5)),smoothstep(1.6,4.2,close)*0.9+0.04);      // a bush in front of the eye thins out, so he is never lost behind it
	ALPHA_SCISSOR_THRESHOLD=0.4; ALPHA_ANTIALIASING_EDGE=0.3;
	vec3 g=mix(vec3(0.10,0.14,0.035),vec3(0.27,0.30,0.09),h(c+9.0)*0.5+COLOR.g*0.5)*mix(vec3(1.0),vec3(0.82,1.22,0.85),wet); g*=mix(vec3(0.80,0.98,1.05)*dark,vec3(1.0),step(0.99,dark)); ALBEDO=g; ROUGHNESS=0.75; SPECULAR=0.2; BACKLIGHT=g*0.6; if(!FRONT_FACING) NORMAL=-NORMAL;
}
