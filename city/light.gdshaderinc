// Shared by everything in the city: the sky's own colour (keep air() the same as in world/sky.gdshader), windows, and squeezing far things inside the camera's reach.
uniform vec3 sun_dir = vec3(0.0,1.0,0.0);
uniform float day = 1.0;
uniform float dusk = 0.0;
uniform float grey = 0.0; uniform float storm = 0.0; uniform float dust = 0.0; uniform float hazy = 1.0;      // the weather, and how thick it makes the air
uniform vec3 light_dir = vec3(0.0,1.0,0.0);      // the light that shines now, sun or moon
uniform vec3 light_col = vec3(1.9,1.7,1.4);
uniform vec3 amb_col = vec3(0.56,0.57,0.60);
uniform vec3 fog_col = vec3(0.80,0.72,0.60);
uniform float lamps = 0.0;       // 0 day .. 1 every lamp is on
uniform float awake = 0.4;       // share of windows with a light behind them
uniform float expo = 1.0;        // the camera's exposure, so that lamps do not blaze when it opens up at night
uniform float shown = 1.0;       // 0 out in the wild .. 1 near the fence: the town only comes out of the haze when he gets close to it
uniform float reach = 3400.0;    // the camera's far plane
vec3 air(vec3 d){
	float up=max(d.y,0.0); float s=max(dot(d,sun_dir),0.0);
	vec3 top=mix(vec3(0.004,0.007,0.018),vec3(0.085,0.21,0.50),day); vec3 hor=mix(vec3(0.014,0.021,0.040),vec3(0.62,0.58,0.50),day);
	vec3 c=mix(hor,top,pow(1.0-exp(-up*4.2),0.85));
	vec3 warm=vec3(0.95,0.36,0.10)*exp(-up*5.0)*(0.25+0.95*pow(s*0.5+0.5,5.0))+vec3(0.42,0.13,0.20)*exp(-abs(up-0.22)*5.0)*0.45; c=mix(c,warm+c*0.35,dusk*0.85*exp(-up*1.6));
	c+=vec3(1.0,0.75,0.45)*pow(s,24.0)*0.16*max(day,dusk*0.6); c=mix(c,vec3(0.70,0.55,0.38)*(0.02+0.98*day),dust*0.75*exp(-up*3.2)); vec3 lid=mix(vec3(0.0075,0.0095,0.015),mix(vec3(0.52,0.55,0.59),vec3(0.31,0.345,0.39),sqrt(up)),day)*mix(1.0,0.50,storm); c=mix(c,lid,grey*0.92); return c;
}
// Beyond most of the reach, distances are pressed together: the place on the screen stays exact, but nothing is ever cut off.
float squeeze(float d){ float a=reach*0.86, b=reach*0.13; return d<a?d:a+b*(1.0-exp(-(d-a)/2600.0)); }
// The game's fog for things near the park, turning towards the far city's haze with distance, so that houses at the edge do not glow orange before a blue skyline.
vec4 veil(vec3 to){ float d=length(to); vec3 dir=to/d; vec3 sky=air(normalize(vec3(dir.x,max(dir.y,0.0)*0.7+0.006,dir.z))); vec3 near=mix(fog_col,sky,0.35); return vec4(mix(near,mix(sky,fog_col*vec3(0.80,0.83,0.86),0.30)*mix(vec3(1.0),vec3(0.76,0.84,0.96),day*(1.0-dusk))*(1.0-0.28*dusk),smoothstep(250.0,1000.0,d)),(1.0-exp(-0.0016*hazy*d))*mix(1.0,0.84,smoothstep(300.0,1200.0,d))); }
// Lets a thing sink into the sky behind it, and drops it when nothing is left to see.
vec3 hide(vec3 col,vec3 dir){ return mix(air(dir),col,shown); }
float h1(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float noise2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y); }
// Share of a pixel (width w) covered by the first `duty` of every whole step of x: windows never flicker, far away they become their average.
float pulse(float x,float duty,float w){ w=max(w,0.0001); float a=x-w*0.5,b=x+w*0.5; return ((floor(b)*duty+min(fract(b),duty))-(floor(a)*duty+min(fract(a),duty)))/w; }
vec3 glass_tint(float k){ int i=int(k+0.5); return i==0?vec3(0.045,0.055,0.065):i==1?vec3(0.035,0.10,0.19):i==2?vec3(0.03,0.13,0.15):i==3?vec3(0.09,0.06,0.04):i==4?vec3(0.16,0.20,0.24):i==5?vec3(0.02,0.05,0.12):i==6?vec3(0.05,0.12,0.09):vec3(0.10,0.10,0.11); }
// How much of the wall here is glass.
float windows(vec2 q,int kind,vec2 w){
	if(kind==1) return pulse(q.x-0.2,0.58,w.x)*pulse(q.y-0.28,0.50,w.y)*(0.25+0.75*pulse(q.x*0.2-0.02,0.96,w.x*0.2));
	if(kind==2) return pulse(q.y-0.30,0.52,w.y)*pulse(q.x,0.94,w.x);
	if(kind==3) return pulse(q.x-0.21,0.56,w.x)*(0.80+0.20*pulse(q.y,0.84,w.y));
	if(kind==4) return pulse(q.x,0.93,w.x)*(0.72+0.28*pulse(q.y,0.72,w.y));
	if(kind==5) return pulse(q.x-0.09,0.82,w.x);
	if(kind==8) return pulse(q.x-0.12,0.72,w.x)*pulse(q.y-0.30,0.60,w.y);
	return 0.0;
}
vec3 lit_cell(vec2 q,float size,float seed,float share){
	vec2 id=floor(q/size)+seed*37.0; float r=h1(id*0.713+1.7); float t=h1(id*1.37+9.1);
	float whole=step(0.90,h1(vec2(id.y*0.77+seed*11.0,3.3)));      // now and then a whole floor is lit
	return step(r,share+whole*0.30)*mix(mix(vec3(1.0,0.56,0.22),vec3(1.0,0.80,0.52),fract(t*7.0)),vec3(0.78,0.92,1.0),step(0.72,t))*(0.25+1.1*t*t);
}
// Light from the windows. Far away one lamp stands for a few rooms, so that they stay single points of light.
vec3 window_light(vec2 q,float seed,float share,vec2 w){
	float l=max(log2(max(max(w.x,w.y)*1.5,1.0)),0.0); float a=floor(l); float s=exp2(a);
	return mix(lit_cell(q,s,seed,share),lit_cell(q,s*2.0,seed,share),smoothstep(0.6,1.0,l-a))*mix(pulse(q.x-0.1,0.80,w.x)*pulse(q.y-0.15,0.70,w.y),0.75,smoothstep(0.35,0.9,max(w.x,w.y)));
}
