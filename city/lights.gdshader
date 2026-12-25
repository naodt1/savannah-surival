shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, shadows_disabled, cull_disabled;
// Lamps seen from far: one small glow each, never smaller than a pixel or two. UV corner, UV2 size in metres and blinking, or the same in INSTANCE_CUSTOM.
#include "light.gdshaderinc"
uniform bool many = false; uniform bool stays = false;
varying vec2 at; varying vec3 tint;
void vertex(){
	vec2 k=UV2; float one=0.0; if(many){ k=INSTANCE_CUSTOM.xy; one=INSTANCE_CUSTOM.z; }
	vec3 c=(MODEL_MATRIX*vec4(many?vec3(0.0):VERTEX,1.0)).xyz; vec3 e=(VIEW_MATRIX*vec4(c,1.0)).xyz; float d=length(e);
	float px=2.0*d/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y); float r=max(k.x,px*1.7);
	float on=lamps*(stays?1.0:shown*shown); if(k.y>0.0) on*=smoothstep(0.35,0.75,sin(TIME*2.1+k.y*6.0)*0.5+0.5);
	if(one>0.5) on*=smoothstep(0.05,0.6,dot(normalize(-MODEL_MATRIX[2].xyz),normalize(CAMERA_POSITION_WORLD-c)));      // headlights shine one way
	tint=COLOR.rgb*on*exp(-d*0.00045)*mix(0.45,1.0,clamp(k.x/r,0.0,1.0))/expo; at=UV*2.0-1.0;
	e*=squeeze(d)/d; e.xy+=at*r*squeeze(d)/d*step(0.004,on); e*=1.0-min(0.6/d,0.5);
	POSITION=PROJECTION_MATRIX*vec4(e,1.0);
}
void fragment(){ float r=length(at); ALBEDO=tint*(exp(-r*r*14.0)*1.5+0.16*max(1.0-r,0.0)*max(1.0-r,0.0)); }
