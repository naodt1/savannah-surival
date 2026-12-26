shader_type spatial;
render_mode cull_disabled;
global uniform vec3 lion_pos;
global uniform float wet; global uniform float damp; global uniform float parch; global uniform float gust;
uniform float reed=0.0;
varying float t; varying float r; varying float lu; varying float ear; varying float kin;
void vertex(){
	t=UV.x; ear=UV2.x; vec3 o=MODEL_MATRIX[3].xyz; kin=0.5+0.5*sin(o.x*0.043+sin(o.z*0.031)*2.0)*sin(o.z*0.037+1.3+sin(o.x*0.021));      // which grass grows here: pale Bermuda or red oat
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float hgt=length(MODEL_MATRIX[1].xyz);
	r=fract(sin(dot(o.xz,vec2(12.9898,78.233)))*43758.5453)*0.45+UV.y*0.55; lu=smoothstep(28.0,10.0,distance(o.xz,vec2(26.0,-44.0))); { float k=o.z+44.0; float d=abs(o.x-26.0-30.0*sin(k*0.019)-8.0*sin(k*0.047))*0.88; lu=max(lu,0.75*smoothstep(22.0,9.0,d)); }
	float g=sin(o.x*0.35+TIME*1.7)*0.6+sin(o.z*0.6+TIME*2.6+o.x)*0.4; g=g*(1.0+1.3*gust)+gust*(1.6+1.2*sin(o.x*0.05-TIME*2.3+o.z*0.03)); w.y+=t*hgt*(0.20*wet-0.42*parch); w.xz+=vec2(0.9,0.4)*g*0.14*t*t*hgt; w.y-=gust*0.16*t*t*hgt;
	vec2 d=w.xz-lion_pos.xz; float l=length(d); float p=smoothstep(0.75,0.1,l)*t; w.xz+=normalize(d+0.001)*p*0.22; w.y-=p*hgt*(0.65+0.20*wet-0.30*parch);
	float fade=max(reed,smoothstep(56.0,38.0,distance(o.xz,lion_pos.xz))); w.y-=(1.0-fade)*t*hgt*(1.0+0.20*wet-0.42*parch);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(0.0,1.0,0.0,0.0)).xyz);
}
void fragment(){
	vec3 dry=mix(vec3(0.47,0.35,0.16),vec3(0.74,0.61,0.35),r); dry=mix(dry,mix(vec3(0.45,0.25,0.12),vec3(0.64,0.42,0.22),r),smoothstep(0.45,0.85,kin)*0.62); dry=mix(dry,vec3(0.40,0.36,0.17),(1.0-t)*0.35*(1.0-r)); vec3 grn=mix(vec3(0.16,0.21,0.06),vec3(0.33,0.36,0.12),r);
	vec3 c=mix(dry,mix(grn,grn*vec3(1.05,1.35,1.0),wet*0.7),max(lu*0.85+0.08,wet*(0.68+0.27*r))); c=mix(c,mix(vec3(0.36,0.20,0.10),vec3(0.52,0.36,0.20),r),ear*0.85); c*=mix(0.34,1.0,smoothstep(0.0,0.75,t)); c=mix(c,vec3(0.56,0.45,0.30)*mix(0.5,1.0,t),parch*0.55); c*=1.0-0.30*damp; ALBEDO=c; AO=mix(0.45,1.0,t); ROUGHNESS=mix(0.8,0.42,damp); SPECULAR=mix(0.2,0.45,damp); BACKLIGHT=c*0.45*t; if(!FRONT_FACING) NORMAL=-NORMAL; NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0,1,0,0)).xyz,0.85));
}
