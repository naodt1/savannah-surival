shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform float amount=0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ vec3 o=MODEL_MATRIX[3].xyz; vec3 v=CAMERA_POSITION_WORLD-o; vec2 s=normalize(vec2(v.z,-v.x)+vec2(1e-4)); vec3 at=o+vec3(0.0,UV.y*MODEL_MATRIX[1].y,0.0); at.xz+=s*(UV.x-0.5)*MODEL_MATRIX[0].x; VERTEX=(VIEW_MATRIX*vec4(at,1.0)).xyz; }
void fragment(){ float y=UV.y; float n=vn(vec2(UV.x*5.0,y*4.0-TIME*2.6))*0.6+vn(vec2(UV.x*11.0+3.0,y*8.0-TIME*4.3))*0.4; float x=abs(UV.x-0.5)*2.0+(n-0.5)*0.55*(0.3+y); float a=smoothstep(1.0-y*0.75,0.25*(1.0-y),x)*smoothstep(1.0,0.35,y+(0.5-n)*0.9);
	vec3 c=mix(vec3(1.0,0.22,0.03),vec3(1.0,0.72,0.28),clamp(a*1.3-y*0.7,0.0,1.0)); ALBEDO=c*a*amount*2.4; ALPHA=clamp(a*amount,0.0,1.0); }
