shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Dead acacia branches heaped into a fence. COLOR: r how deep in the heap (darker), g tone, b 1 = a thick bough without a picture
uniform sampler2D twigs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float tone;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ tone=0.82+0.36*h(floor(MODEL_MATRIX[3].xz*1.7)); }
void fragment(){
	vec4 t=texture(twigs,UV); float lod=textureQueryLod(twigs,UV).x; vec3 c=t.rgb;
	if(COLOR.b>0.5){ float n=h(floor(UV*vec2(22.0,3.0))); c=mix(vec3(0.085,0.066,0.050),vec3(0.20,0.165,0.13),n*0.6+UV.x*0.4); ALPHA=1.0; }
	else {                                                                       // farther off the picture is only a haze: break it up into twigs again
		vec2 q=mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*UV, w=mat2(vec2(0.86,-0.5),vec2(0.5,0.86))*UV; float s=max(vn(q*vec2(9.0,64.0)),vn(w*vec2(8.0,56.0)+7.0)); float k=smoothstep(0.8,2.4,lod);
		ALPHA=clamp(t.a*(1.0+0.45*lod)*mix(1.0,0.25+1.25*s*s,k),0.0,1.0); c*=vec3(0.80,0.765,0.72)*mix(1.0,0.55+0.75*s,k); }
	ALPHA_SCISSOR_THRESHOLD=0.36; ALPHA_ANTIALIASING_EDGE=0.3;
	c*=tone*mix(0.75,1.15,COLOR.g); ALBEDO=c*mix(1.0,0.34,COLOR.r); AO=mix(1.0,0.35,COLOR.r);
	if(!FRONT_FACING) NORMAL=-NORMAL;
	NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz,0.45)); ROUGHNESS=0.95; SPECULAR=0.08; BACKLIGHT=c*0.25;
}
