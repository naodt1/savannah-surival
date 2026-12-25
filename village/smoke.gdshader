shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Thin smoke from the cooking fires: upright cards that turn to the eye
uniform float amount=0.0; uniform vec3 tint : source_color=vec3(0.75,0.74,0.73);
varying float id; varying float d;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ vec3 o=MODEL_MATRIX[3].xyz; id=h(floor(o.xz)); vec3 v=CAMERA_POSITION_WORLD-o; vec2 s=normalize(vec2(v.z,-v.x)+vec2(1e-4)); float t=UV.y; float w=mix(0.16,1.5,pow(t,0.8)); float L=MODEL_MATRIX[1].y;
	vec3 at=o+vec3(0.0,t*L,0.0)+vec3(1.0,0.0,0.35)*(t*t*L*0.42+sin(TIME*0.35+t*4.0+id*9.0)*0.25*t); at.xz+=s*(UV.x-0.5)*w*2.0; d=length(v); VERTEX=(VIEW_MATRIX*vec4(at,1.0)).xyz; }
void fragment(){ vec2 q=vec2(UV.x*2.2+sin(UV.y*7.0-TIME*0.6+id*20.0)*0.35,UV.y*5.0-TIME*0.42+id*11.0); float n=vn(q)*0.6+vn(q*2.3+4.0)*0.4; float x=abs(UV.x-0.5)*2.0; float a=smoothstep(1.0,0.15,x+(n-0.5)*0.9)*smoothstep(0.22,0.75,n+0.18);
	a*=smoothstep(0.0,0.06,UV.y)*pow(1.0-UV.y,1.35); ALBEDO=tint; ALPHA=a*amount*0.42*smoothstep(1.0,4.0,d); }
