shader_type spatial;
// Houses, cars, trains, posts and concrete near the park, in the game's own light and fog. What kind of wall it is comes with every corner (see shapes.gd).
global uniform float wet;
uniform bool stays = true;       // the fence and the railway are always there; houses and cars are not
#include "light.gdshaderinc"
varying vec3 wp; varying vec3 wn; varying vec2 metres; varying flat float seed; varying flat vec2 bay; varying flat float glass; varying flat int kind;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize(MODEL_NORMAL_MATRIX*NORMAL); metres=UV*vec2(1.0,length(MODEL_MATRIX[1].xyz));
	seed=floor(UV.x/320.0+0.5)+floor(fract((MODEL_MATRIX[3].x+MODEL_MATRIX[3].z)*0.0131)*40.0); bay=vec2(UV2.x,mod(UV2.y,10.0)); glass=floor(UV2.y/10.0); kind=int(COLOR.a*16.0);
}
void fragment(){
	float d=length(VERTEX); vec3 wall=COLOR.rgb; vec2 q=metres/bay; vec2 w=fwidth(q); float glas=windows(q,kind,w); float near=1.0-smoothstep(40.0,160.0,d); float rough=0.92; float spec=0.2;
	vec2 m=abs(wn.y)>0.7?wp.xz:vec2(wp.x+wp.z,wp.y); float n=noise2(m*0.35), f=noise2(m*vec2(2.7,1.1)), g=noise2(m*13.0);
	if(kind==0||kind==1||kind==2||kind==3||kind==8) wall*=0.84+0.22*n+0.10*(f-0.5)-0.10*step(abs(wn.y),0.7)*smoothstep(1.4,0.0,metres.y)*(0.6+0.6*f);
	else if(kind==6){ float r=sin(metres.x*20.9)*near; wall*=0.86+0.10*n+0.10*r; wall=mix(wall,vec3(0.25,0.12,0.06),smoothstep(0.68,0.90,noise2(m*vec2(0.5,0.18)+seed))*0.6*step(glass,0.5)); rough=mix(0.55,0.90,step(0.5,glass)); spec=mix(0.45,0.15,step(0.5,glass)); }
	else if(kind==9){      // concrete poured in lifts, streaked by rain, red dust at its foot
		float flat_=step(0.7,abs(wn.y)); float lift=pulse(wp.y/2.2,0.012,fwidth(wp.y)/2.2)*near*glass; float drip=(1.0-flat_)*(noise2(vec2((wp.x*0.8+wp.z*0.8)*3.1,wp.y*0.12))*0.5+noise2(vec2((wp.x+wp.z)*9.0,wp.y*0.3))*0.5);
		wall*=0.90+0.14*n+0.06*(g-0.5)*near-0.22*smoothstep(0.50,0.85,drip)-0.35*lift; wall=mix(wall,vec3(0.40,0.27,0.17),smoothstep(1.7,0.0,metres.y+(f-0.5))*0.55*glass); rough=0.88; }
	else if(kind==10){ float s=noise2(vec2(metres.x*26.0,metres.y*2.2)); wall*=mix(1.0,0.62+0.75*s,near*0.8+0.2)*(0.85+0.3*n); rough=1.0; spec=0.05; }
	else if(kind==11){ vec2 c=vec2(m.x*2.2+0.5*mod(floor(m.y*3.4),2.0),m.y*3.4); vec2 l=fract(c); float gap=smoothstep(0.0,0.10,min(min(l.x,1.0-l.x),min(l.y,1.0-l.y))); wall*=mix(0.95,(0.72+0.5*h1(floor(c)))*mix(0.55,1.0,gap),near); }
	if(glas>0.001){
		vec3 t=glass_tint(glass); wall=mix(wall,t,glas); rough=mix(rough,0.10,glas); spec=mix(spec,0.55,glas);
		vec2 l=fract(q); if(kind==8) wall*=1.0-0.45*glas*(1.0-smoothstep(0.30,0.62,l.y))*(1.0-smoothstep(0.2,1.0,w.y));
	}
	FOG=veil(wp-CAMERA_POSITION_WORLD); if(!stays) FOG=mix(vec4(air(normalize(wp-CAMERA_POSITION_WORLD)),1.0),FOG,shown); ALBEDO=wall*mix(1.0,0.90,wet); ROUGHNESS=rough; SPECULAR=spec;
	if(lamps>0.01&&(stays||shown>0.02)){
		if(kind==7) EMISSION=COLOR.rgb*lamps*5.0/expo;
		else if(kind==5) EMISSION=vec3(1.0,0.80,0.55)*glas*lamps*1.5/expo;
		else if(glas>0.0||max(w.x,w.y)>1.0) EMISSION=window_light(q,seed,awake,w)*glas*lamps*1.3/expo;
	}
}
