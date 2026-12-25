shader_type spatial;
render_mode depth_draw_always;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
varying vec3 p;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 n=vec2(0.0); for(int i=0;i<4;i++){ float f=float(i); vec2 d=vec2(cos(f*2.4),sin(f*2.4)); n+=d*cos(dot(p.xz,d)*(3.0+f*3.1)+TIME*(1.0+f*0.6))*0.018; }
	NORMAL=normalize((VIEW_MATRIX*vec4(n.x,1.0,n.y,0.0)).xyz);
	float z=texture(depth_tex,SCREEN_UV).r; vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0); float dep=max(-(v.z/v.w)+VERTEX.z,0.0);
	ALBEDO=vec3(0.06,0.065,0.04); ROUGHNESS=0.05; SPECULAR=0.6; METALLIC=0.0; ALPHA=clamp(dep*2.2,0.0,0.9);
}
