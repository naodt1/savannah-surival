shader_type spatial;
// Raw flesh under the skin. The more is eaten, the deeper it sinks, until the ribs stand out and the belly is hollow. Legs are thin: there it only thins out.
#include "res://prey/carcass/eaten.gdshaderinc"
varying float gone;
float depth(float g){ return trunk.z*(0.030+0.09*smoothstep(0.0,0.16,g)+0.26*smoothstep(0.16,0.62,g)); }
float limb(){ float t=(r.z-trunk.x)/trunk.y, u=(r.y-tall.x)/(tall.y-tall.x); return max(smoothstep(0.10,-0.12,u),smoothstep(0.80,0.98,t)*smoothstep(0.95,0.60,u)); }
void vertex(){ r=CUSTOM0.xyz; float g=reach()-turn(r); float s=r.x*side/trunk.z; float leg=limb(); VERTEX-=NORMAL*tail()*(mix(depth(max(g,0.0)),trunk.z*0.075*smoothstep(0.0,0.3,g),leg)+trunk.z*0.09*smoothstep(-0.30,0.02,g)*smoothstep(-0.2,0.4,s)); }
void fragment(){
	float g=reach()-turn(r); if(g<-0.04) discard; float t=(r.z-trunk.x)/trunk.y, u=(r.y-tall.x)/(tall.y-tall.x); vec3 q=r/unit()+seed*3.0;
	float ribs=smoothstep(0.86,0.68,t+0.22*(1.0-u)); if(g>mix(0.46,0.54,smoothstep(0.90,1.05,t))-ribs*0.03+(n3(q*14.0)-0.5)*0.20&&u>-0.15) discard;
	// strands that run along the body, slanting, with white between them
	float bend=n3(q*4.0)*3.0; vec3 w=vec3(q.x*70.0,(q.y+q.z*0.35)*85.0+bend*3.0,(q.z-q.y*0.35)*9.0); float f=n3(w)*0.65+n3(w*vec3(2.3,2.3,1.7)+9.0)*0.35; float lump=n3(q*13.0)*0.6+n3(q*31.0)*0.4;
	vec3 c=mix(vec3(0.060,0.0035,0.0035),vec3(0.225,0.016,0.012),f*0.75+lump*0.35); float fat=max(smoothstep(0.66,0.86,n3(vec3(q.x*46.0,(q.y+q.z*0.35)*58.0+bend*2.0,(q.z-q.y*0.35)*7.0)+5.0)),0.85*(1.0-smoothstep(-0.02,0.030+0.03*lump,g)))*(1.0-smoothstep(0.05,0.45,g))*(0.55+0.45*f);
	c=mix(c,vec3(0.42,0.235,0.150),fat*0.60); c=mix(c,vec3(0.035,0.002,0.002),smoothstep(0.62,0.80,n3(q*7.0+2.0))*0.6); c*=mix(1.0,0.48,smoothstep(0.05,0.5,g));
	c=mix(c,c*vec3(0.42,0.36,0.34)+vec3(0.014,0.005,0.003),dry*0.8);
	NORMAL=bumped(NORMAL,VERTEX,f*0.0035*unit()+lump*0.014*unit(),1.0);
	ALBEDO=c; ROUGHNESS=mix(mix(0.30,0.50,f),0.72,dry); ROUGHNESS=mix(ROUGHNESS,0.75,smoothstep(0.10,0.45,g)); SPECULAR=mix(0.50,0.10,smoothstep(0.10,0.45,g)); AO=mix(1.0,0.25,smoothstep(0.05,0.45,g)); AO_LIGHT_AFFECT=0.35;
}
