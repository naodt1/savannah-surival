shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The skyline, the low city before it and the hills around the horizon. It has its own light and haze: the game's fog would swallow it.
#include "light.gdshaderinc"
uniform bool town = false;       // part of the city, not of the land
uniform bool blocks = false;     // many boxes of one size-1 mesh, stretched
varying vec3 wp; varying vec3 wn; varying vec2 metres; varying flat float seed; varying flat vec2 bay; varying flat float glass; varying flat int kind;
void vertex(){
	vec3 sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	metres=UV; seed=floor(UV.x/320.0+0.5); if(blocks){ metres=UV*vec2(abs(NORMAL.x)>0.5?sc.z:sc.x,sc.y); seed=fract(MODEL_MATRIX[3].x*0.137+MODEL_MATRIX[3].z*0.071)*50.0; }
	bay=vec2(UV2.x,mod(UV2.y,10.0)); glass=floor(UV2.y/10.0); kind=int(COLOR.a*16.0);
	vec3 e=(VIEW_MATRIX*vec4(wp,1.0)).xyz; float d=length(e); POSITION=PROJECTION_MATRIX*vec4(e*(squeeze(d)/d),1.0); if(town&&shown<0.004) POSITION=vec4(0.0,0.0,-2.0,1.0);
}
void fragment(){
	vec3 to=wp-CAMERA_POSITION_WORLD; float d=length(to); vec3 dir=to/d; vec3 n=normalize(wn); vec3 wall=COLOR.rgb;
	vec2 q=metres/bay; vec2 w=fwidth(q); float glas=windows(q,kind,w);
	float sun=max(dot(n,light_dir),0.0); vec3 lit=amb_col*(0.62+0.38*n.y+0.18*max(dot(n,normalize(vec3(light_dir.x,0.0,light_dir.z)+0.001)),0.0))+light_col*sun;
	wall*=0.93+0.14*noise2(metres*0.11+seed*3.0);
	vec3 col=wall*lit;
	if(kind>0){
		vec3 r=reflect(dir,normalize(n+0.02*(vec3(h1(floor(q)+seed),h1(floor(q)*1.7+seed),h1(floor(q)*2.3))-0.5))); r.y=abs(r.y);
		float f=mix(0.22,0.75,pow(1.0-abs(dot(dir,n)),3.0)); vec3 g=glass_tint(glass)*lit*1.1+air(normalize(r+vec3(0.0,0.12,0.0)))*f*(kind==4?0.95:0.6)+light_col*pow(max(dot(r,light_dir),0.0),180.0)*1.6;
		col=mix(col,g,glas);
	}
	float low=exp(-max(wp.y,0.0)/45.0); col*=1.0-0.22*low*step(0.5,float(kind));
	float h=0.80*(1.0-exp(-0.0020*d))*mix(0.70,1.0,low); vec3 sky=air(normalize(vec3(dir.x,max(dir.y,0.0)*0.7+0.006,dir.z)));
	vec3 haze=mix(sky,fog_col*vec3(0.80,0.83,0.86),0.30); haze=mix(haze,haze*vec3(0.66,0.84,1.18),0.85*day*(1.0-dusk)*smoothstep(1200.0,3600.0,d));      // far land and far towers turn blue
	haze*=1.0-0.30*dusk*step(0.5,float(kind))*(1.0-0.6*low);      // at sunset the towers stand dark before the sky
	col=mix(col*(1.0-0.45*dusk*step(0.5,float(kind))),haze,h);
	if(kind>0&&lamps>0.01) col+=window_light(q,seed,awake,w)*mix(glas,0.55,smoothstep(0.5,1.5,max(w.x,w.y)))*lamps*0.85*(1.0-0.72*dusk)/expo*mix(1.0,0.55,h);
	ALBEDO=town?hide(col,dir):col;
}
