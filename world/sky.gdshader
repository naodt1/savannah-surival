shader_type sky;
render_mode use_half_res_pass;
uniform vec3 sun_dir = vec3(0.0,1.0,0.0);
uniform vec3 moon_dir = vec3(0.0,-1.0,0.0);
uniform float day = 1.0;      // 0 night .. 1 day
uniform float dusk = 0.0;     // 1 when the sun is on the horizon
uniform float cloud = 0.45;
uniform float grey = 0.0;     // an overcast sky
uniform float storm = 0.0;    // and a dark one
uniform float dust = 0.0;     // the air of a dry year
uniform float rush = 0.0;     // clouds hurry by while months pass
uniform float flash = 0.0;    // lightning
uniform float phase = 0.5;    // of the moon: 0 new, 0.5 full
uniform float moonlit = 1.0;
uniform vec4 town = vec4(0.0,-1.0,0.3,0.0);      // where the town lies, how wide it seems, how bright its lamps are; set by City
float h2(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float h3(vec3 p){ p=fract(p*vec3(0.1031,0.1030,0.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<5;i++){ s+=a*vn(p); p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+3.1; a*=0.5; } return s; }
vec3 air(vec3 d){
	float up=max(d.y,0.0); float s=max(dot(d,sun_dir),0.0);
	vec3 top=mix(vec3(0.004,0.007,0.018),vec3(0.085,0.21,0.50),day); vec3 hor=mix(vec3(0.014,0.021,0.040),vec3(0.62,0.58,0.50),day);
	vec3 c=mix(hor,top,pow(1.0-exp(-up*4.2),0.85));
	vec3 warm=vec3(0.95,0.36,0.10)*exp(-up*5.0)*(0.25+0.95*pow(s*0.5+0.5,5.0))+vec3(0.42,0.13,0.20)*exp(-abs(up-0.22)*5.0)*0.45; c=mix(c,warm+c*0.35,dusk*0.85*exp(-up*1.6));
	c+=vec3(1.0,0.75,0.45)*pow(s,24.0)*0.16*max(day,dusk*0.6)+vec3(1.0,0.85,0.6)*pow(s,320.0)*0.5*max(day,dusk);
	c=mix(c,vec3(0.70,0.55,0.38)*(0.02+0.98*day),dust*0.75*exp(-up*3.2)); c+=vec3(0.30,0.34,0.44)*flash; vec3 lid=mix(vec3(0.0075,0.0095,0.015),mix(vec3(0.52,0.55,0.59),vec3(0.31,0.345,0.39),sqrt(up)),day)*mix(1.0,0.50,storm); c=mix(c,lid,grey*0.92);
	if(d.y<0.0) c=mix(c,vec3(0.30,0.23,0.15)*(0.03+0.5*day),smoothstep(0.0,-0.25,d.y)); return c;
}
void sky(){
	vec3 d=EYEDIR; vec3 c=air(d);
	if(AT_HALF_RES_PASS){
		vec4 o=vec4(0.0);
		if(d.y>0.015){
			vec2 p=d.xz/(d.y+0.10); vec2 w=vec2(TIME*0.004+rush,TIME*0.0015+rush*0.4); float big=fbm(p*0.42+w); float n=fbm(p*1.15+w*2.0)*0.62+big*0.55; float a=smoothstep(1.02-cloud,1.24-cloud,n+0.10);
			float m=fbm((p+normalize(sun_dir.xz+0.001)*0.16)*1.15+w*2.0)*0.62+big*0.55; float lit=mix(clamp(0.62+(n-m)*3.2,0.15,1.25),clamp(0.40+(n-m)*2.0+(n-0.55)*0.5,0.10,0.85),grey);
			vec3 light=mix(vec3(0.030,0.038,0.060),vec3(1.0,0.97,0.92),day); light=mix(light,vec3(1.0,0.46,0.22),dusk*0.8); vec3 shade=mix(vec3(0.012,0.016,0.028),vec3(0.46,0.50,0.58),day); shade=mix(shade,vec3(0.34,0.17,0.22),dusk*0.7);
			float ci=smoothstep(0.50,0.85,fbm(vec2(p.x*0.35,p.y*1.5)+w*0.6+9.0))*0.30; o=vec4(mix(shade,light,lit)*(0.72+0.10*day),a*0.92); o.rgb=mix(light*0.8,o.rgb,o.a/(o.a+ci+0.001)); o.a=max(o.a,ci); o.a*=smoothstep(0.015,mix(0.16,0.07,grey),d.y); o.rgb*=mix(1.0,0.46,storm); o.rgb+=vec3(0.55,0.62,0.80)*flash*(0.35+0.9*n);
		}
		COLOR=o.rgb; ALPHA=o.a;
	} else {
		if(!AT_CUBEMAP_PASS){
			float night=1.0-smoothstep(0.0,0.35,day);
			if(night>0.0&&d.y>0.0){
				vec3 q=d*210.0; vec3 i=floor(q); float r=h3(i); vec3 f=fract(q)-0.5; float tw=0.75+0.25*sin(TIME*3.0+r*90.0); float st=smoothstep(0.35,0.0,length(f))*step(0.986,r)*(0.3+2.2*fract(r*733.0))*tw;
				float band=exp(-pow(dot(d,normalize(vec3(0.5,0.35,-0.8)))*4.0,2.0)); float mw=band*(0.35+fbm(d.xz*5.0+d.y*3.0))*0.034; c+=(vec3(0.85,0.90,1.0)*st*0.9+vec3(0.75,0.78,1.0)*mw)*night*smoothstep(0.0,0.2,d.y);
			}
			float md=dot(d,moon_dir); float disc=smoothstep(0.99955,0.99965,md); if(disc>0.0){ vec3 mx=normalize(cross(vec3(0.0,1.0,0.0),moon_dir)); vec3 my=cross(moon_dir,mx); vec2 q=vec2(dot(d,mx),dot(d,my))/0.0300; float edge=sqrt(max(1.0-q.y*q.y,0.0))*cos(phase*6.28318); float s=phase<0.5?q.x:-q.x; disc*=0.03+0.97*smoothstep(-0.06,0.06,s-edge); }
			c+=(vec3(0.95,0.93,0.85)*disc*(0.75+0.35*fbm(d.xy*60.0))+vec3(0.20,0.24,0.32)*pow(max(md,0.0),260.0)*0.35*moonlit)*(1.0-day*0.85)*(1.0-grey*0.9);
			float sd=dot(d,sun_dir); c+=vec3(1.0,0.86,0.62)*smoothstep(0.99955,0.9998,sd)*7.0*step(0.0,d.y+0.03)*(1.0-smoothstep(0.2,0.7,grey));
			// the lights of the town against the haze above it
			float turn=acos(clamp(dot(normalize(d.xz+0.0001),town.xy),-1.0,1.0))/max(town.z,0.05); float glow=town.w*(exp(-turn*turn*0.9)*exp(-max(d.y,0.0)*13.0)+0.40*exp(-turn*turn*0.16)*exp(-max(d.y,0.0)*5.0)); vec3 lamp=vec3(0.150,0.074,0.032)*glow; c+=lamp;
			// Kilimanjaro on a clear day, two hundred kilometres to the south-south-east: only its top stands out of the haze, with the broken crag of Mawenzi to its left
			float az=atan(d.x,-d.z)-2.88; az=az-6.28318*floor(az/6.28318+0.5); float ht=d.y/max(length(d.xz),0.01); float x=abs(az);
			float ridge=min(0.056*exp(-pow(x*6.4,1.55)),0.0475+0.0012*vn(vec2(az*90.0,2.0))); ridge=max(ridge,0.034*exp(-pow(abs(az+0.150)*17.0,1.3))+0.0022*vn(vec2(az*260.0,4.0))*smoothstep(0.07,0.02,abs(az+0.150))); ridge+=0.0008*vn(vec2(az*140.0,1.0)); float far=0.004+0.004*vn(vec2(az*7.0,7.0));
			vec3 haze=air(normalize(vec3(d.x,0.02,d.z)));
			if(ht<ridge&&x<0.9){ float sn=smoothstep(0.0375,0.0425,ht+0.006*(vn(vec2(az*150.0,ht*300.0))-0.5)+0.005*(vn(vec2(az*420.0,ht*160.0))-0.5))*smoothstep(0.10,0.07,x); float sh=clamp(0.75+0.35*sign(sun_dir.x*cos(2.88)+sun_dir.z*sin(2.88))*clamp(az*14.0,-1.0,1.0),0.3,1.1); vec3 lt=mix(vec3(0.03,0.04,0.07),vec3(0.80,0.83,0.90),day)+vec3(0.8,0.30,0.18)*dusk*0.5; c=mix(c,mix(mix(lt*vec3(0.30,0.36,0.48)*sh,lt*sh*1.05,sn),haze,0.45),smoothstep(0.006,0.034,ht)*0.75*(1.0-smoothstep(0.1,0.6,grey+dust))); }
			if(ht<far) c=haze*vec3(0.90,0.92,0.96);
			vec4 cl=HALF_RES_COLOR; c=mix(c,cl.rgb+lamp*0.8,cl.a*smoothstep(far,far+0.09,ht));
		} else { c=mix(c,mix(vec3(0.02),vec3(0.66,0.68,0.72),day),0.22); }
		COLOR=c;
	}
}
