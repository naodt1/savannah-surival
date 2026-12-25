shader_type spatial;
// Earth worn bare by feet and hooves, laid over the land on the land's own corners. Everything is worked out from the place, so its edge is as sharp as the camera is near.
uniform vec3 village;            // x, z, radius
uniform vec3 pen;                // the cattle's pen: x, z, radius
uniform vec4 ways[8];            // paths: from x, z to x, z
uniform float wide[8];
uniform int count=0;
uniform vec3 fire;
global uniform float wet;
varying vec3 wp;
float h21(vec2 p){ vec3 q=fract(mod(p,1024.0).xyx*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }      // still fine a kilometre from the middle of the land
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+7.1; a*=0.5; } return s; }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; VERTEX.y+=length(wp-CAMERA_POSITION_WORLD)*0.0022; }
void fragment(){
	vec2 q=wp.xz; float dist=length(wp-CAMERA_POSITION_WORLD); float b=fbm(q*5.0), a=fbm(q*0.45), fine=vn(mat2(vec2(0.77,0.64),vec2(-0.64,0.77))*q*21.0)*0.6+vn(q*13.0+5.0)*0.4, m=fbm(q*1.1+4.0);
	float r=length(q-village.xy); float worn=smoothstep(village.z+7.0,village.z-3.0,r+(m-0.5)*9.0);
	for(int i=0;i<count;i++){ vec2 s=ways[i].xy,d=ways[i].zw-s; float t=clamp(dot(q-s,d)/dot(d,d),0.0,1.0); vec2 o=q-s-d*t; float side=dot(o,normalize(vec2(-d.y,d.x))); float ln=length(d)*t;
		float bend=(vn(vec2(ln*0.08,float(i)*7.0))-0.5)*3.0*smoothstep(0.0,12.0,min(ln,length(d)-ln)); float w=wide[i]*(0.75+0.5*vn(vec2(ln*0.15,3.0+float(i)))); float e=abs(side-bend)+max(length(o)-abs(side),0.0);
		float k=smoothstep(w,w*0.45,e+(m-0.5)*0.8); if(wide[i]>1.6) k*=mix(1.0,smoothstep(0.30,0.62,vn(vec2((side-bend)*1.9,ln*0.10+float(i)*5.0))),smoothstep(0.0,25.0,r-village.z)*0.85); worn=max(worn,k*0.95); }
	if(worn+(b-0.5)*0.7+(fine-0.5)*0.25<0.42) discard;
	vec3 dirt=mix(vec3(0.27,0.165,0.095),vec3(0.38,0.25,0.145),b); vec3 pale=mix(vec3(0.325,0.245,0.175),vec3(0.445,0.345,0.25),b); float in_=smoothstep(0.45,1.0,worn);
	vec3 c=mix(dirt,pale,in_*(0.35+0.5*a)); 
	float d=length(q-pen.xy); float dung=smoothstep(pen.z+1.5,pen.z-1.5,d+(m-0.5)*3.0); float clot=fbm(q*3.2+9.0);
	vec3 dk=mix(vec3(0.060,0.047,0.034),vec3(0.135,0.105,0.072),b*0.6+clot*0.5); c=mix(c,dk,dung*0.93);
	float trod=fbm(mat2(vec2(0.6,0.8),vec2(-0.8,0.6))*q*0.9+17.0); c*=mix(1.0,0.74+0.5*trod,in_);                                   // where more feet go the dust is paler
	float drop_=smoothstep(0.70,0.86,vn(q*3.1+31.0)*0.7+b*0.3+0.10)*smoothstep(village.z+4.0,village.z-6.0,r)*(1.0-dung)*0.65; c=mix(c,vec3(0.10,0.080,0.055)*(0.8+0.5*b),drop_*0.55);      // droppings trodden flat
	float ash=smoothstep(2.0,0.4,length(q-fire.xy)+(b-0.5)*1.0); c=mix(c,vec3(0.21,0.195,0.18)*(0.7+0.6*b),ash*0.8); c*=mix(vec3(1.0),vec3(0.80,0.79,0.77),wet);
	float hoof=dung*(1.0-smoothstep(4.0,22.0,dist)); ALBEDO=c*(0.82+0.3*fine*(1.0-smoothstep(4.0,25.0,dist)));
	ROUGHNESS=mix(0.97,0.88,dung); SPECULAR=0.15; float e=0.02; float f0=b+hoof*vn(q*6.5)*1.2; float hx=fbm((q+vec2(e,0))*5.0)+hoof*vn((q+vec2(e,0))*6.5)*1.2-f0, hz=fbm((q+vec2(0,e))*5.0)+hoof*vn((q+vec2(0,e))*6.5)*1.2-f0; float k=(1.3+hoof)*(1.0-smoothstep(6.0,40.0,dist));
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(hx*k,0.0,hz*k,0.0)).xyz);
}
