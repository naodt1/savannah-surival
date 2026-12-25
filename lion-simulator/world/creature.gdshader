shader_type spatial;
// guineafowl wings (COLOR.r marks them) and the crocodile's side-to-side swim
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool bird = false;
instance uniform float flap = 1.0; instance uniform float beat = 0.0; instance uniform float swim = 0.0;
void vertex(){
	if(bird){ float s=sign(VERTEX.x); float a=(sin(TIME*46.0+beat)*0.95-0.75)*COLOR.r*mix(0.35,1.0,flap)*s; vec2 o=vec2(0.05*s,0.21); vec2 p=VERTEX.xy-o; mat2 r=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); VERTEX.xy=o+r*p; NORMAL.xy=r*NORMAL.xy; }
	else { float t=clamp((VERTEX.z+0.6)/2.6,0.0,1.0); float w=sin(VERTEX.z*2.3-TIME*(2.0+swim*7.0)); VERTEX.x+=w*t*t*(0.02+0.42*swim); }
}
void fragment(){ vec3 c=texture(tex,UV).rgb; if(bird&&c.g>max(c.r,c.b)*1.35+0.02) discard; ALBEDO=c*(bird?1.0:1.35); ROUGHNESS=bird?0.75:0.62; SPECULAR=0.3; if(!FRONT_FACING) NORMAL=-NORMAL; }
