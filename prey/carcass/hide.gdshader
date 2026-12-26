shader_type spatial;
render_mode cull_disabled;
// The coat of a dead animal: the same as when it lived, with blood on it and holes in it.
#include "res://prey/carcass/eaten.gdshaderinc"
#include "res://prey/carcass/hide.gdshaderinc"
uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float bumps = 0.0;
void vertex(){ r=CUSTOM0.xyz; lie(VERTEX,NORMAL); }
void fragment(){
	float e=reach(); if(e>0.0&&turn(r)<e) discard;
	vec3 c=texture(map,UV).rgb*tint; float b=bloody(), t=torn(); vec3 old=mix(vec3(0.105,0.005,0.004),vec3(0.040,0.012,0.008),dry);
	c=mix(c,vec3(dot(c,vec3(0.3,0.6,0.1)))*vec3(1.05,1.0,0.93),0.16);
	ALBEDO=mix(c,old*(0.55+0.6*n3(r/unit()*60.0)),b*0.93); ALBEDO=mix(ALBEDO,vec3(0.045,0.003,0.003),t);
	ROUGHNESS=mix(0.88,mix(0.34,0.75,dry),b*0.9); SPECULAR=mix(0.25,0.5,b);
	if(bumps>0.5){ NORMAL_MAP=texture(relief,UV).rgb; NORMAL_MAP_DEPTH=1.0; }
	if(!FRONT_FACING){ NORMAL=-NORMAL; float m=n3(r/unit()*vec3(30.0,30.0,9.0)); ALBEDO=mix(vec3(0.060,0.009,0.007),vec3(0.175,0.070,0.052),m*m)*mix(0.75,0.45,dry); ROUGHNESS=mix(0.35,0.7,dry); SPECULAR=0.12; AO=0.35; AO_LIGHT_AFFECT=0.3; }
}
