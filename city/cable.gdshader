shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded;
// Power lines: a ribbon always turned to the eye, at least one pixel wide but as faint as so thin a line should be.
#include "light.gdshaderinc"
varying float share; varying float x;
void vertex(){
	vec3 e=(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 t=mat3(MODELVIEW_MATRIX)*NORMAL; float d=length(e); float px=2.0*d/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y); float r=max(0.022,px*0.9); share=min(0.045/r,1.0); x=UV.x;
	POSITION=PROJECTION_MATRIX*vec4(e+normalize(cross(t,e))*r*UV.x,1.0);
}
void fragment(){ ALBEDO=vec3(0.10,0.10,0.11)*(amb_col+light_col*0.3); ALPHA=share*(1.0-0.6*x*x); }
