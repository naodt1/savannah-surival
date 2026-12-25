shader_type spatial;
render_mode cull_disabled;
// Town trees. COLOR: chance, how much light reaches the leaf, kind/4, leaf (1) or bark (0). UV2.x: size of the card.
global uniform float wet;
#include "light.gdshaderinc"
varying flat float who; varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 o=MODEL_MATRIX[3].xyz; who=h1(floor((MODEL_MATRIX*vec4(VERTEX,1.0)).xz/9.0)); VERTEX.xz+=vec2(sin(TIME*1.1+VERTEX.x+o.x),cos(TIME*0.9+VERTEX.z))*0.03*COLOR.a; }
void fragment(){
	float d=length(VERTEX); FOG=mix(vec4(air(normalize(wp-CAMERA_POSITION_WORLD)),1.0),veil(wp-CAMERA_POSITION_WORLD),shown);
	if(COLOR.a<0.5){ ALBEDO=COLOR.rgb*(0.8+0.4*noise2(UV*vec2(9.0,2.0))); ROUGHNESS=0.95; }
	else {
		float n=mix(9.0,5.0,smoothstep(0.6,1.6,UV2.x)); vec2 q=UV*n+COLOR.r*31.0; vec2 c=floor(q); vec2 f=fract(q)-0.5; float a=h1(c)*6.283; vec2 l=vec2(cos(a)*f.x+sin(a)*f.y,-sin(a)*f.x+cos(a)*f.y); float r=length(UV-0.5);
		float leaf=(1.0-length(l*vec2(1.0,1.7))*1.75)*3.0+0.5; float hole=step(0.16+0.5*smoothstep(0.25,0.5,r),h1(c+3.0)); float soft=smoothstep(90.0,260.0,d);
		ALPHA=mix(clamp(leaf,0.0,1.0)*hole,step(r+0.16*(noise2(UV*7.0+COLOR.r*40.0)-0.5)*2.0,0.42),soft)*step(r,0.5); ALPHA_SCISSOR_THRESHOLD=0.4;
		int k=int(COLOR.b*4.0+0.5); vec3 deep=k==0?vec3(0.055,0.075,0.035):k==1?vec3(0.040,0.065,0.020):vec3(0.060,0.080,0.025); vec3 top=k==0?vec3(0.115,0.155,0.090):k==1?vec3(0.115,0.165,0.055):vec3(0.140,0.170,0.065);
		float bloom=k==1?step(0.80,who)*(1.0-smoothstep(0.05,0.45,wet)):0.0; top=mix(top,vec3(0.30,0.17,0.46),bloom*0.85); deep=mix(deep,vec3(0.10,0.06,0.15),bloom*0.75);
		vec3 g=mix(deep,top,COLOR.g*0.75+0.25*h1(c+9.0))*mix(vec3(1.0),vec3(0.85,1.15,0.85),wet); g*=0.80; ALBEDO=g; ROUGHNESS=0.8; SPECULAR=0.15; BACKLIGHT=g*0.22; if(!FRONT_FACING) NORMAL=-NORMAL;
	}
}
