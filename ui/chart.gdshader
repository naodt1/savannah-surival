shader_type canvas_item;
// The hand-drawn chart: contours, hill shading, sand river and water, on paper. Unwalked land stays blank.
uniform sampler2D land : filter_linear, repeat_disable; uniform sampler2D paint : filter_linear, repeat_disable; uniform sampler2D walked : filter_linear, repeat_disable;
uniform vec4 pools[11]; uniform float size = 2880.0;
float h2(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
uniform vec2 view_mid=vec2(0.5); uniform float view_part=1.0; uniform bool mini=false; uniform vec2 centre; uniform mat2 spin; uniform float span=0.17;
void fragment(){
	vec2 at=view_mid+(UV-0.5)*view_part; if(mini) at=centre+spin*(UV-0.5)*span;
	vec2 e=vec2(1.0/1441.0,0.0); float h=texture(land,at).r; vec2 g=vec2(texture(land,at+e.xy*2.0).r-texture(land,at-e.xy*2.0).r,texture(land,at+e.yx*2.0).r-texture(land,at-e.yx*2.0).r)/8.0;
	vec3 pap=mix(vec3(0.885,0.825,0.68),vec3(0.80,0.715,0.54),vn(at*7.0)*0.6+vn(at*60.0)*0.3); vec3 ink=vec3(0.17,0.12,0.08);
	float seen=smoothstep(0.25,0.7,texture(walked,at).r+(vn(at*46.0)-0.5)*0.35); vec4 pt=texture(paint,at); vec3 c=pap;
	float sh=clamp(dot(normalize(vec3(-g.x*3.0,1.0,-g.y*3.0)),normalize(vec3(-0.6,0.9,-0.6))),0.0,1.0); c*=mix(1.0,0.62+0.46*sh,seen);
	c=mix(c,vec3(0.56,0.57,0.33),pt.g*0.55*seen); c=mix(c,vec3(0.93,0.84,0.62),smoothstep(0.3,0.7,pt.a)*seen*0.9); c=mix(c,ink,smoothstep(0.10,0.0,abs(pt.a-0.42))*0.42*seen);
	float k=h/(mini?4.0:10.0); float fw=max(fwidth(k),0.0001); float ln=1.0-smoothstep(0.6,1.5,abs(fract(k-0.5)-0.5)/fw); float k5=h/(mini?20.0:50.0); float f5=max(fwidth(k5),0.0001); float l5=1.0-smoothstep(0.9,2.0,abs(fract(k5-0.5)-0.5)/f5); c=mix(c,vec3(0.45,0.25,0.13),clamp(ln*0.30+l5*0.35,0.0,0.6)*seen*step(fw,0.6));
	vec2 w=(at-0.5)*size;
	for(int i=0;i<11;i++){ float d=length(w-pools[i].xy)/pools[i].w; if(d<26.0){ float lv=h-pools[i].z+1.38; float wet=smoothstep(0.05,-0.05,lv); c=mix(c,vec3(0.27,0.45,0.50)*(0.92+0.10*sin(d*4.0)),wet*mix(0.35,0.92,seen)); c=mix(c,ink,smoothstep(0.16,0.0,abs(lv))*0.65*max(seen,0.3)); } }
	float rz=640.0+0.085*w.x+42.0*sin(w.x*0.0062+0.6)+14.0*sin(w.x*0.019); float rd=abs(w.y-rz)*0.95; if(rd<14.0){ float lv=h+3.0+0.0022*w.x+1.38; float wet=smoothstep(0.05,-0.05,lv); c=mix(c,vec3(0.27,0.45,0.50),wet*mix(0.45,0.92,seen)); }
	if(!mini) c=mix(c,vec3(0.27,0.45,0.50),smoothstep(6.0,3.0,rd)*0.6);
	c=mix(c,c*0.80,(1.0-seen)*0.25); float ed=min(min(at.x,1.0-at.x),min(at.y,1.0-at.y)); c*=mix(0.62,1.0,smoothstep(0.0,0.05,ed+vn(at*30.0)*0.012)); if(mini){ float r=length(UV-0.5)*2.0; float fr=fwidth(r); if(at.x<0.0||at.y<0.0||at.x>1.0||at.y>1.0) c=pap*0.62;
		c*=mix(1.0,0.78,smoothstep(0.72,1.0,r)); c=mix(c,ink,smoothstep(0.945-fr,0.945,r)); c=mix(c,vec3(0.965,0.925,0.83),smoothstep(0.962-fr,0.962,r)*(1.0-smoothstep(0.985-fr,0.985,r))); COLOR=vec4(c,(1.0-smoothstep(1.0-fr*1.5,1.0,r))*0.94); }
	else COLOR=vec4(c,1.0);
}
