shader_type spatial;
render_mode cull_disabled;
// Everything of the camp. The colour is on the mesh, COLOR.a says how freely a place may move (0 at poles and pegs), UV is in metres,
// UV2.x what it is made of: 0 canvas, 1 wood, 2 smooth (metal, plastic, enamel), 3 lamp glass; UV2.y how much of the lantern inside shines through.
instance uniform float shake = 0.0;
instance uniform float lit = 0.0;
varying vec3 p;
float h21(vec2 q){ vec3 a=fract(q.xyx*0.1031); a+=dot(a,a.yzx+33.33); return fract((a.x+a.y)*a.z); }
float vn(vec2 q){ vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 q){ return vn(q)*0.5+vn(q*2.1+7.0)*0.3+vn(q*4.3+3.0)*0.2; }
void vertex(){
	p=VERTEX; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float f=COLOR.a;
	VERTEX+=NORMAL*f*(0.024*sin(TIME*1.6+w.x*1.3+w.z*0.9)+0.012*sin(TIME*3.7+w.z*2.3+w.y*3.1));
	VERTEX+=NORMAL*f*shake*0.13*sin(TIME*27.0+w.x*4.0+w.y*7.0+w.z*3.0); VERTEX.xz+=shake*VERTEX.y*vec2(0.055*sin(TIME*21.0),0.04*sin(TIME*17.0+1.0));
}
void fragment(){
	float m=UV2.x; vec3 c=pow(COLOR.rgb,vec3(2.2)); float dist=length(VERTEX); float near=1.0-smoothstep(5.0,16.0,dist);
	if(m<0.5){
		float a=fbm(UV*1.4+3.0), b=fbm(vec2(UV.x*7.0,UV.y*0.9)); float weave=(sin(UV.x*520.0)*sin(UV.y*520.0))*0.10*(1.0-smoothstep(1.0,3.5,dist))+(vn(UV*85.0)-0.5)*0.16*near;
		c*=0.80+0.34*a+0.10*b+weave; c=mix(c,c*vec3(0.62,0.52,0.42),smoothstep(0.55,0.0,p.y+(a-0.5)*0.5)*0.55*step(0.01,UV2.y));      // red dust at the foot of the walls
		ROUGHNESS=0.94; SPECULAR=0.12; BACKLIGHT=c*0.55;
		float e=0.03; float k=fbm(UV*3.1); vec3 bump=vec3(fbm((UV+vec2(e,0))*3.1)-k,0.0,fbm((UV+vec2(0,e))*3.1)-k); NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(bump*1.6,0.0)).xyz);
		float d=length(p-vec3(0.0,1.9,-0.4)); EMISSION=mix(vec3(1.0,0.50,0.17),vec3(1.0,0.66,0.34),smoothstep(2.2,0.4,d))*c*lit*UV2.y*(4.2/(0.55+d*d*0.75))*(0.9+0.2*a);
	} else if(m<1.5){
		float g=vn(vec2(UV.x*2.0,UV.y*60.0))*0.6+vn(vec2(UV.x*7.0,UV.y*160.0))*0.4; c*=0.66+0.62*g; ROUGHNESS=0.85; SPECULAR=0.2;
	} else if(m<2.5){ c*=0.93+0.14*vn(UV*18.0); ROUGHNESS=0.42; SPECULAR=0.45; }
	else { ROUGHNESS=0.3; EMISSION=c*lit*7.0; c*=0.6; }
	ALBEDO=c;
}
