shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
global uniform float wet; global uniform float damp; global uniform float parch; uniform float dark=1.0; uniform int kind=0; uniform vec3 shade=vec3(1.0);      // 0 bush, 1 acacia, 2 broad forest leaves
uniform sampler2D spray : filter_linear_mipmap_anisotropic, repeat_disable;
varying flat vec3 tint; varying flat vec2 tile;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; VERTEX.xz+=vec2(sin(TIME*1.3+VERTEX.x*2.0+o.x),cos(TIME*1.1+VERTEX.z*2.0))*0.02; float r=h(floor(o.xz*3.0)), q=h(floor(o.zx*3.0)+4.0); tile=vec2(float(kind%2),float(kind/2));
	tint=mix(vec3(0.94,0.97,0.9),vec3(1.10,1.04,0.95),q)*shade;
	if(kind==0){ if(r>0.62){ tile=vec2(1.0,1.0); tint*=mix(vec3(1.25,1.18,1.55),vec3(1.05,1.10,1.15),wet); } else if(r>0.50) tint*=mix(vec3(1.55,1.12,0.80),vec3(1.0),wet); else tint*=mix(vec3(0.80,0.92,0.72),vec3(1.08,1.08,0.80),r*2.0); }      // silver leleshwa, a few dried out, the rest from dark to fresh green
}
void fragment(){
	float a=COLOR.r*6.283, c=cos(a), s=sin(a); vec2 q=UV-0.5; q=vec2(c*q.x-s*q.y,s*q.x+c*q.y); if(COLOR.r>0.5) q.x=-q.x; vec2 uv=(tile+clamp(q+0.5,0.01,0.99))*0.5;
	vec4 t=texture(spray,uv); vec2 fx=dFdx(UV)*512.0, fy=dFdy(UV)*512.0; float lod=0.5*log2(max(dot(fx,fx),dot(fy,fy))); ALPHA=t.a*(1.0+max(lod,0.0)*0.42)*step(length(q),0.5);
	float close=length(VERTEX); if(close<4.2) ALPHA*=step(h(floor(FRAGCOORD.xy*0.5)),smoothstep(1.6,4.2,close)*0.9+0.04);      // a bush in front of the eye thins out, so he is never lost behind it
	ALPHA_SCISSOR_THRESHOLD=0.4; ALPHA_ANTIALIASING_EDGE=0.3;
	vec3 g=mix(vec3(0.10,0.14,0.035),vec3(0.27,0.30,0.09),t.g*0.42+COLOR.g*0.5)*mix(vec3(1.0),vec3(0.78,1.02,0.80),wet)*tint*(0.25+t.r*1.45); g=mix(g,vec3(0.17,0.125,0.085),smoothstep(0.8,0.95,t.b)); g*=mix(vec3(0.80,0.98,1.05)*dark,vec3(1.0),step(0.99,dark)); if(kind!=2) g=mix(g,vec3(dot(g,vec3(0.4)))*vec3(1.35,1.02,0.62),parch*0.60); g*=1.0-0.22*damp; ALBEDO=g; ROUGHNESS=mix(0.62,0.34,damp); SPECULAR=mix(0.28,0.5,damp); BACKLIGHT=g*0.7; if(!FRONT_FACING) NORMAL=-NORMAL;
}
