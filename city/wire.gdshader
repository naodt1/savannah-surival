shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// One piece of fence between two posts, on a single flat sheet: the wires are worked out, so they stay fine lines at any distance.
#include "light.gdshaderinc"
float strand(float x,float thick,float w){ return max(1.0-abs(x)/max(w,thick),0.0)*min(thick/max(w,0.0001),1.0); }
void fragment(){
	vec2 p=UV; vec2 w=fwidth(p); float sag=0.018*(1.0-pow(abs(p.x*0.5-1.0),2.0)); float y=p.y+sag;
	float a=0.0;
	for(int i=0;i<6;i++) a=max(a,strand(y-1.195-float(i)*0.19,0.0050,w.y));                  // the live wires
	float near=1.0-smoothstep(0.05,0.16,max(w.x,w.y)); float low=smoothstep(1.13,1.10,y);
	float mesh=0.0; if(low>0.0){ mesh=max(pulse(p.x/0.15,0.028,w.x/0.15),pulse(y/0.11-0.05,0.036,w.y/0.11)); mesh=mix(0.055,mesh,near); a=max(a,mesh*low); a=max(a,strand(y-1.11,0.005,w.y)); }
	ALBEDO=vec3(0.40,0.41,0.41); METALLIC=0.35; ROUGHNESS=0.45; ALPHA=clamp(a*1.5,0.0,0.9); NORMAL=normalize(NORMAL+vec3(0.0,0.7,0.0));
}
