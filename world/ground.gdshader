shader_type spatial;
global uniform float wet;      // 0 the dry season, 1 the rains
global uniform float damp;     // wet from rain
global uniform float rain;
global uniform float parch;    // a dried out land
varying vec3 wp;
float h21(vec2 p){ uvec2 q=uvec2(ivec2(p)); uint n=q.x*1597334673u^q.y*3812015801u; n=(n^(n>>15u))*2246822519u; n^=n>>13u; return float(n>>8u)/16777215.0; }      // whole numbers: stays fine far from the middle
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+7.1; a*=0.5; } return s; }
uniform sampler2D land : filter_nearest, repeat_disable; uniform sampler2D paint : filter_nearest, repeat_disable; uniform sampler2D road : filter_linear, repeat_disable; uniform float size=2880.0; uniform float grid=2.0; uniform bool sheet=true;      // a flat sheet to be lifted, or land that already has its shape

float at(ivec2 p){ return texelFetch(land,p,0).r; }
void vertex(){
	if(!sheet){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } else {
	vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; ivec2 p=ivec2(round((w+size*0.5)/grid)); int top=int(size/grid+0.5); VERTEX.y+=at(p);
	ivec2 a=max(p-1,ivec2(0)), b=min(p+1,ivec2(top)); NORMAL=normalize(vec3((at(ivec2(a.x,p.y))-at(ivec2(b.x,p.y)))/(float(b.x-a.x)*grid),1.0,(at(ivec2(p.x,a.y))-at(ivec2(p.x,b.y)))/(float(b.y-a.y)*grid)));
	COLOR=texelFetch(paint,p,0); wp=vec3(w.x,VERTEX.y+MODEL_MATRIX[3].y,w.y); }
}
uniform sampler2D t_straw : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D t_soil : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D t_clay : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D t_tread : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D t_sand : filter_linear_mipmap_anisotropic, repeat_enable;
// Two copies of a picture laid differently and faded into each other here and there, so that nobody sees it repeat.
vec4 lay(sampler2D s, vec2 p, vec2 dx, vec2 dy, float k){ float i=floor(k*7.0), f=fract(k*7.0); vec4 u=textureGrad(s,p+sin(vec2(3.0,7.0)*i)*3.0,dx,dy), v=textureGrad(s,p+sin(vec2(3.0,7.0)*(i+1.0))*3.0,dx,dy); return mix(u,v,smoothstep(0.25,0.75,f+(v.g-u.g)*0.35)); }
void fragment(){
	vec2 P=wp.xz; float a=fbm(P*0.45), b=vn(P*2.3)*0.6+vn(P*5.9)*0.4; float dist=length(wp-CAMERA_POSITION_WORLD); vec2 dx=dFdx(P), dy=dFdy(P); float mixer=vn(P*0.33+11.0);
	vec3 dirt=mix(vec3(0.205,0.142,0.095),vec3(0.315,0.228,0.150),b); vec3 straw=mix(vec3(0.33,0.25,0.115),vec3(0.46,0.36,0.17),b); vec3 green=mix(vec3(0.13,0.17,0.05),vec3(0.24,0.26,0.09),b);
	straw=mix(straw,green*vec3(1.15,1.45,1.1),wet*0.82); dirt*=mix(vec3(1.0),vec3(0.80,0.80,0.78),wet);
	float cover=smoothstep(0.38,0.62,COLOR.r+wet*0.16+(a-0.5)*0.7+smoothstep(20.0,80.0,dist)*0.2); float sand=COLOR.a*(1.0-COLOR.b); sand=smoothstep(0.15,0.7,sand+(b-0.5)*0.4); float mud=COLOR.b;
	vec2 rd=texture(road,(P+size*0.5+grid*0.5)/(size+grid)).rg; float off=(rd.x-0.5)*16.0+(a-0.5)*0.5, side=abs(off); float way=smoothstep(0.55,0.95,rd.y);      // a dirt track: two pale ruts, dry grass between them, dusty edges
	float dust=way*smoothstep(3.0,1.7,side+(b-0.5)*1.1); float rut=way*smoothstep(0.52,0.20,abs(side-0.95)); vec3 dc=mix(vec3(0.42,0.315,0.215),vec3(0.55,0.44,0.32),b)*mix(1.0,0.72,wet);
	float pan=smoothstep(0.57,0.68,vn(P*0.071+5.0)*0.7+vn(P*0.21)*0.3+(b-0.5)*0.12)*(1.0-0.75*wet);      // hollows of black cotton soil that split open in the dry season
	float near=1.0-smoothstep(34.0,70.0,dist); vec4 d=vec4(0.5); float gloss=0.0; vec3 col;
	if(near>0.0){
		d=lay(t_soil,P/1.7,dx/1.7,dy/1.7,mixer); col=dirt;
		float crack=max(pan*(1.0-sand),smoothstep(0.05,0.35,mud)); if(crack>0.01){ vec4 c=lay(t_clay,P/1.8,dx/1.8,dy/1.8,mixer); float m=smoothstep(0.3,0.7,crack+(d.g-0.5)*0.3); d=mix(d,c,m); col=mix(col,mix(vec3(0.155,0.120,0.092),vec3(0.262,0.208,0.155),b),m*0.85); }
		if(sand>0.01){ vec4 c=lay(t_sand,P/2.6,dx/2.6,dy/2.6,mixer); d=mix(d,c,sand); col=mix(col,mix(vec3(0.37,0.285,0.195),vec3(0.51,0.41,0.295),b),sand); }
		float grass=max(cover,COLOR.g*0.8)*(1.0-sand)*(1.0-dust*0.86); if(grass>0.01){ vec4 c=lay(t_straw,P/1.9,dx/1.9,dy/1.9,mixer); float m=smoothstep(0.34,0.66,grass+(c.g-0.45)*0.9*(1.0-abs(grass*2.0-1.0))); vec3 sc=mix(straw,green,COLOR.g*0.75); col=mix(col,sc,m); d=mix(d,c,m); }
		col=mix(col,dc*0.90,dust*0.86); col=mix(col,straw*0.92,way*smoothstep(0.42,0.12,side)*0.55*smoothstep(0.4,0.6,b)); col=mix(col,dc*(1.06-0.03*sin(P.x*9.0+P.y*9.0)),rut);
		float trod=smoothstep(0.30,0.70,mud+(b-0.5)*0.25)*(1.0-0.92*parch); if(trod>0.01){ vec4 c=lay(t_tread,P/2.1,dx/2.1,dy/2.1,mixer); d=mix(d,c,trod); col=mix(col,vec3(0.105,0.076,0.052),trod); gloss=trod*smoothstep(0.62,0.30,c.g-0.35*(mud-0.6)); }      // trodden mud by the water, with a film of water in the prints
		if(wet>0.0) gloss=max(gloss,wet*0.30*(1.0-cover)*(1.0-dust)*smoothstep(0.42,0.2,d.g));
		if(damp>0.0){      // rain darkens the soil, then stands in the hollows and the wheel ruts
			float low=max(smoothstep(0.54,0.66,vn(P*0.071+5.0)*0.7+vn(P*0.21)*0.3+(b-0.5)*0.10)*(1.0-cover),rut*smoothstep(0.35,0.7,vn(P*0.6+2.0))); float pool=smoothstep(0.62,0.30,d.g+(1.0-low)*0.5-damp*0.30)*damp*(1.0-sand*0.7);
			col*=mix(1.0,0.60,damp*(1.0-0.35*cover)); gloss=max(gloss,max(pool,damp*0.22*(1.0-cover)));
		}
		d.r=mix(d.r,0.5+(d.r-0.5)*0.6,dust); d=mix(vec4(0.5),d,near); col*=(0.02+d.r*1.96)*mix(0.80,1.18,a); col*=mix(1.0,0.72,gloss);
	} else {
		col=mix(mix(mix(dirt,vec3(0.21,0.165,0.124),pan*0.8),straw,cover),green,COLOR.g*0.75); col=mix(col,vec3(0.105,0.076,0.052),mud*(1.0-0.9*parch)); col*=1.0-0.32*damp; col=mix(col,vec3(0.44,0.345,0.245),sand); col=mix(col,dc*0.90,dust*0.86); col=mix(col,dc*1.06,rut);
	}
	float scrub=dist>30.0?smoothstep(0.42,0.62,fbm(P*0.06+3.0))*smoothstep(30.0,120.0,dist):0.0; col=mix(col,mix(vec3(0.25,0.235,0.11),vec3(0.17,0.225,0.075),wet),scrub*0.75);
	col=mix(col,vec3(0.44,0.335,0.225)*mix(0.75,1.2,b),parch*(0.40-0.22*mud)); if(rain>0.02&&gloss>0.25&&dist<16.0){ vec2 rp=P*5.5; vec2 id=floor(rp); float t=fract(TIME*1.7+h21(id)*7.0); vec2 q=fract(rp)-0.5; float l=length(q); float r=sin((l-t*0.48)*46.0)*smoothstep(0.10,0.0,abs(l-t*0.48))*(1.0-t)*step(h21(id+floor(TIME*1.7+h21(id)*7.0)*3.0),rain); d.ba+=q/max(l,0.02)*r*0.35; }
	ALBEDO=col; ROUGHNESS=mix(mix(0.96,0.55,mud*(1.0-parch)),0.10,gloss); SPECULAR=mix(0.15,0.5,max(gloss,mud*0.5));
	vec2 sl=(d.ba-0.5)*2.0*(1.0-0.9*gloss)*(1.0-0.4*rut); NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(sl.x,0.0,sl.y,0.0)).xyz*1.15);
}
