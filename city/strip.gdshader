shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Short grass and a pair of wheel tracks, laid over the ground.
global uniform float wet;
#include "light.gdshaderinc"
void vertex(){ POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.0); POSITION.z+=0.00008; }
void fragment(){
	vec2 p=UV; float n=noise2(p*vec2(0.9,0.35)), f=noise2(p*vec2(9.0,7.0)), g=noise2(p*34.0); float edge=1.0-smoothstep(5.2,7.6,abs(p.x)+(n-0.5)*2.6);
	vec3 grass=mix(vec3(0.36,0.29,0.145),vec3(0.47,0.385,0.205),f*0.6+g*0.4); grass=mix(grass,vec3(0.20,0.25,0.085)*(0.8+0.5*f),wet*0.8);
	vec3 dirt=mix(vec3(0.33,0.215,0.13),vec3(0.44,0.31,0.20),f)*mix(1.0,0.78,wet);
	float x=p.x+3.6+(noise2(vec2(p.y*0.05,2.0))-0.5)*0.8; float rut=1.0-smoothstep(0.28,0.55,abs(abs(x)-0.82)+(g-0.5)*0.22); float track=max(rut,(1.0-smoothstep(1.0,1.9,abs(x)+(n-0.5)*0.8))*0.4);
	float foot=1.0-smoothstep(0.2,0.65,abs(p.x)+(f-0.5)*0.4);      // sprayed bare under the wires
	ALBEDO=mix(grass,dirt,max(track,foot*0.75))*(0.86+0.28*g); ROUGHNESS=0.97; SPECULAR=0.1; ALPHA=edge*mix(0.92,0.75,f)*(1.0-smoothstep(230.0,300.0,length(VERTEX)));
}
