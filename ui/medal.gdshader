shader_type canvas_item;
// The seal of his name: a disc of old paper with a rim like the small map's, and a groove that fills with red earth.
uniform float full : hint_range(0.0, 1.0) = 0.0;     // how far the red earth has come
uniform float goal : hint_range(0.0, 1.0) = 0.0;     // what was just earned lies ahead of it in ochre
uniform float glow = 0.0; uniform vec3 earth : source_color; uniform vec3 ochre : source_color;
const float GAP = 0.50;              // half of the open part at the bottom, where the ribbon lies
float h2(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 p=(UV-0.5)*2.0; float r=length(p); float fr=fwidth(r); vec3 ink=vec3(0.17,0.12,0.08);
	vec3 pap=mix(vec3(0.915,0.865,0.735),vec3(0.83,0.75,0.58),vn(UV*5.0+3.0)*0.62+vn(UV*46.0)*0.26+vn(UV*vec2(130.0,24.0))*0.12); vec3 c=pap;
	c*=mix(1.0,0.80,smoothstep(0.45,1.0,r)); float stain=length(p-vec2(0.30,-0.22)+0.05*vec2(vn(UV*9.0),vn(UV*9.0+7.0))); c*=1.0-0.07*smoothstep(0.03,0.0,abs(stain-0.36));      // the ring a cup left
	float wob=(vn(p*7.0+2.0)-0.5)*0.012; float in_=0.765+wob; float out_=0.905+wob*0.6;
	float a=atan(p.x,-p.y); float x=(a+PI-GAP)/(2.0*(PI-GAP)); float px=fr/max(r,0.1)/(2.0*(PI-GAP));
	float band=smoothstep(in_-fr,in_+fr,r)*(1.0-smoothstep(out_-fr,out_+fr,r)); float ends=smoothstep(-px,px,x)*(1.0-smoothstep(1.0-px,1.0+px,x));
	c=mix(c,c*vec3(0.70,0.64,0.56),band*ends);                                   // the empty groove
	float rough=(vn(p*26.0)-0.5)*0.012; float wash=0.80+0.34*vn(p*11.0)+0.10*vn(p*60.0);
	float o=band*ends*(1.0-smoothstep(goal-px,goal+px,x+rough)); c=mix(c,mix(ochre,vec3(1.0,0.86,0.5),glow*0.5)*wash,o*step(0.0005,goal));
	float e=band*ends*(1.0-smoothstep(full-px,full+px,x+rough)); vec3 red=earth*wash; red=mix(red,red*0.62,smoothstep(full-0.02,full,x+rough)*0.8); c=mix(c,red+glow*vec3(0.25,0.13,0.03),e*step(0.0005,full));
	float ln=max(smoothstep(0.008+fr,0.008,abs(r-in_)),smoothstep(0.008+fr,0.008,abs(r-out_)))*ends; c=mix(c,ink,ln*0.75);
	c=mix(c,ink,smoothstep(0.945-fr,0.945,r)); c=mix(c,vec3(0.965,0.925,0.83),smoothstep(0.962-fr,0.962,r)*(1.0-smoothstep(0.985-fr,0.985,r)));
	COLOR=vec4(c,(1.0-smoothstep(1.0-fr*1.5,1.0,r))*0.96);
}
