shader_type spatial;
render_mode cull_disabled;
// Bones: ivory, with blood and shreds of flesh on them that dry and darken.
#include "res://prey/carcass/eaten.gdshaderinc"
void vertex(){ r=CUSTOM0.xyz; }
void fragment(){
	vec3 q=r/unit()+seed*3.0; float n=n3(q*18.0)*0.6+n3(q*55.0)*0.4; float g=reach()-turn(r); if(g<0.17+(n-0.5)*0.05) discard; float red=smoothstep(mix(0.30,0.62,smoothstep(0.1,0.75,g)),mix(0.55,0.95,smoothstep(0.1,0.75,g)),n+0.12)*mix(1.0,0.75,dry);
	vec3 c=mix(vec3(0.36,0.265,0.165),vec3(0.56,0.45,0.31),n3(q*vec3(60.0,60.0,14.0))); c=mix(c,mix(vec3(0.115,0.008,0.006),vec3(0.055,0.014,0.009),dry),red*0.88); c=mix(c,c*vec3(1.0,0.72,0.62),0.45*(1.0-dry));
	NORMAL=bumped(FRONT_FACING?NORMAL:-NORMAL,VERTEX,n*0.004*unit(),1.0); ALBEDO=c; ROUGHNESS=mix(0.42,0.75,dry); SPECULAR=0.45;
}
