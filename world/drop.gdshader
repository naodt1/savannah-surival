shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A falling drop drawn as a streak, or with crown the small splash it makes on the ground.
uniform vec3 lit = vec3(0.6);
uniform bool crown = false;
void fragment(){
	float d=length(VERTEX); vec2 q=UV-0.5; float a;
	if(crown){ float r=length(vec2(q.x*1.6,(UV.y-1.0)*0.95)); float t=1.0-COLOR.a; a=smoothstep(0.16,0.0,abs(r-(0.18+0.55*t)))*(1.0-t)*smoothstep(1.0,0.7,UV.y)*0.34*smoothstep(12.0,5.0,d); }
	else a=smoothstep(0.5,0.0,abs(q.x))*smoothstep(0.0,0.35,UV.y)*smoothstep(1.0,0.75,UV.y)*0.30*smoothstep(0.7,2.2,d);
	ALBEDO=lit; ALPHA=a;
}
