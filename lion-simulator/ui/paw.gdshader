shader_type canvas_item;
// A lion's track in the dust. The four toes and the pad fill up like vessels.
uniform vec4 toes = vec4(1.0);        // food, water, breath, hidden
uniform float body = 1.0;             // health
uniform vec3 c0 : source_color; uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 c3 : source_color; uniform vec3 c4 : source_color;
float n(vec2 p){ return sin(p.x*21.0+sin(p.y*17.0))*sin(p.y*23.0+1.7)*0.006; }
float egg(vec2 p, vec2 c, vec2 r, float a){ p-=c; p=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*p; r.x*=1.0+0.22*clamp(p.y/r.y,-1.0,1.0); float k=length(p/r); return (k-1.0)*min(r.x,r.y); }
float smin(float a,float b,float k){ float h=clamp(0.5+0.5*(b-a)/k,0.0,1.0); return mix(b,a,h)-k*h*(1.0-h); }
void part(inout vec4 o, float d, float y, float top, float bot, float v, vec3 c){
	float w=0.006; float in_=smoothstep(w,-w,d); float lvl=mix(bot,top,v); float full=smoothstep(-0.004,0.004,y-lvl); float low=step(v,0.2)*(0.5+0.5*sin(TIME*5.0));
	vec3 dust=vec3(0.09,0.065,0.045); vec4 q=vec4(mix(dust,c*(1.0+0.18*smoothstep(lvl+0.05,lvl,y)),full),mix(0.62,0.97,full)); q.rgb=mix(q.rgb,vec3(0.75,0.12,0.06),low*(1.0-full)*0.8);
	o=mix(o,q,in_); float ring=smoothstep(w*1.6,0.0,abs(d-0.012)-0.0035); o=mix(o,vec4(0.93,0.87,0.74,0.92),ring*(1.0-in_));
}
void fragment(){
	vec2 p=UV-0.5; p+=n(UV); vec4 o=vec4(0.0);
	part(o,egg(p,vec2(-0.315,-0.055),vec2(0.085,0.125),-0.42),UV.y,0.33,0.57,toes.x,c0);
	part(o,egg(p,vec2(-0.115,-0.255),vec2(0.090,0.140),-0.12),UV.y,0.11,0.385,toes.y,c1);
	part(o,egg(p,vec2(0.115,-0.255),vec2(0.090,0.140),0.12),UV.y,0.11,0.385,toes.z,c2);
	part(o,egg(p,vec2(0.315,-0.055),vec2(0.085,0.125),0.42),UV.y,0.33,0.57,toes.w,c3);
	float d=smin(egg(p,vec2(0.0,0.10),vec2(0.165,0.130),0.0),smin(egg(p,vec2(-0.135,0.235),vec2(0.095,0.095),0.3),smin(egg(p,vec2(0.135,0.235),vec2(0.095,0.095),-0.3),egg(p,vec2(0.0,0.255),vec2(0.085,0.080),0.0),0.05),0.05),0.09);
	part(o,d,UV.y,0.47,0.84,body,c4); COLOR=o;
}
