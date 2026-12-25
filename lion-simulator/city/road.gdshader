shader_type spatial;
global uniform float wet;
#include "light.gdshaderinc"
uniform bool lane = false;       // the narrow way to a gate instead of the bypass
void fragment(){
	vec2 p=UV; vec2 w=fwidth(p); float x=abs(p.x); float n=noise2(p*vec2(0.4,0.12)), f=noise2(p*vec2(6.0,2.5)), g=noise2(p*37.0);
	vec3 tar=mix(vec3(0.075,0.073,0.072),vec3(0.125,0.118,0.11),0.5*n+0.3*f+0.2*g); vec3 grass=mix(mix(vec3(0.33,0.27,0.13),vec3(0.42,0.35,0.18),f),vec3(0.15,0.20,0.06),0.35+wet*0.5); vec3 dirt=mix(vec3(0.36,0.23,0.14),vec3(0.46,0.33,0.21),f); vec3 c; float rough=0.9;
	if(lane){ c=mix(mix(dirt,tar,0.25),grass*0.9,smoothstep(3.1,3.9,x+(f-0.5)*0.9)); c*=1.0-0.18*(1.0-smoothstep(0.3,0.7,abs(x-1.0))); }
	else {
		float line=0.0; float ww=w.x; line=max(line,clamp((0.12-abs(x-2.5))/max(ww,0.02)+0.5,0.0,1.0)*min(0.24/max(ww,0.001),1.0)); line=max(line,clamp((0.12-abs(x-10.2))/max(ww,0.02)+0.5,0.0,1.0)*min(0.24/max(ww,0.001),1.0));
		line=max(line,clamp((0.08-abs(x-6.35))/max(ww,0.02)+0.5,0.0,1.0)*min(0.16/max(ww,0.001),1.0)*pulse(p.y/9.0,0.33,w.y/9.0));
		tar*=1.0-0.15*smoothstep(0.9,0.2,abs(abs(x-6.35)-1.95)); c=mix(tar,vec3(0.62,0.61,0.57),line*(0.6+0.3*f)); rough=mix(0.82,0.5,wet*0.6);
		c=mix(c,grass,smoothstep(2.05,1.75,x)); c=mix(c,mix(dirt,grass,smoothstep(12.4,14.0,x+(n-0.5)*2.0)),smoothstep(11.9,12.7,x+(f-0.5)*0.5));
	}
	ALBEDO=c; ROUGHNESS=rough; SPECULAR=0.25;
	if(lamps>0.01&&!lane){ float s=abs(fract((p.y-18.0)/36.0+0.5)-0.5)*36.0; float d=length(vec2(s,max(x-2.8,0.0)*1.2)); EMISSION=c*vec3(1.0,0.62,0.28)*lamps*1.5*exp(-d*d/70.0)/expo; }
}
