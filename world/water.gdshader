shader_type spatial;
render_mode depth_draw_always;
// Shallow brown water: you see the bed near the bank and murk further out, trees and lions mirror in it, and whatever
// steps into it sends rings outward and stirs up the mud.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 rings[32];        // x, z, when it began, how hard
uniform int ring_n = 0;
uniform float now = 0.0;
instance uniform vec2 flow = vec2(0.0);
global uniform float rain;
varying vec3 p;
float h21(vec2 q){ uvec2 u=uvec2(ivec2(q)); uint n=u.x*1597334673u^u.y*3812015801u; n=(n^(n>>15u))*2246822519u; n^=n>>13u; return float(n>>8u)/16777215.0; }
vec3 nd(vec2 x){ vec2 i=floor(x),f=fract(x); vec2 u=f*f*(3.0-2.0*f),du=6.0*f*(1.0-f); float a=h21(i),b=h21(i+vec2(1,0)),c=h21(i+vec2(0,1)),d=h21(i+vec2(1,1)); return vec3(a+(b-a)*u.x+(c-a)*u.y+(a-b-c+d)*u.x*u.y, du*(vec2(b-a,c-a)+(a-b-c+d)*u.yx)); }
vec3 seen(vec2 uv, mat4 inv){ vec4 v=inv*vec4(uv*2.0-1.0,texture(depth_tex,uv).r,1.0); return v.xyz/v.w; }
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float dist=length(p-CAMERA_POSITION_WORLD); float T=TIME; vec2 w=p.xz-flow*T;
	// a light wind in patches: ruffled here, glassy there
	float air=mix(0.18,1.0,smoothstep(0.30,0.72,nd(p.xz*0.055+vec2(T*0.05,-T*0.03)).x)); float near=1.0-smoothstep(12.0,60.0,dist);
	vec2 n=air*(0.030*nd(w*0.9+vec2(T*0.35,T*0.2)).yz+0.026*nd(w*2.3+vec2(-T*0.5,T*0.45)).yz*mix(0.5,1.0,near)+0.020*nd(w*6.1+vec2(T*0.9,-T*0.8)).yz*near);
	float mud=0.0, foam=0.0;
	if(dist<70.0) for(int i=0;i<ring_n;i++){
		vec4 r=rings[i]; float age=now-r.z; vec2 v=p.xz-r.xy; float d=length(v); if(age<0.0||d>1.2+age*1.1) continue;
		float ph=d-0.85*age; float e=0.10+0.07*age; float env=exp(-ph*ph/(e*e))*exp(-age*0.85)*smoothstep(0.0,0.06,age);
		n+=(v/max(d,0.02))*cos(ph*30.0/(1.0+age*0.45))*env*r.w*0.95/(1.0+d*0.4);
		float c=0.22+0.20*age; mud+=min(r.w,1.0)*exp(-d*d/(c*c))*exp(-age*0.45)*smoothstep(0.0,0.5,age); foam+=r.w*exp(-d*d/(0.05+0.10*age))*exp(-age*2.6);
	}
	if(rain>0.02&&dist<45.0) for(int k=0;k<2;k++){ vec2 rp=p.xz*(k==0?3.1:4.7)+float(k)*7.3; vec2 id=floor(rp); float c=TIME*1.5+h21(id)*9.0; float t=fract(c); vec2 q=fract(rp)-0.5-(vec2(h21(id+3.0),h21(id+8.0))-0.5)*0.35; float l=length(q); if(h21(id+floor(c)*5.0)<rain*0.95) n+=q/max(l,0.02)*sin((l-t*0.42)*44.0)*smoothstep(0.11,0.0,abs(l-t*0.42))*(1.0-t)*0.42*smoothstep(45.0,14.0,dist); }      // rain on the water
	vec3 nw=normalize(vec3(-n.x,1.0,-n.y)); vec3 N=normalize((VIEW_MATRIX*vec4(nw,0.0)).xyz); if(dot(N,VIEW)<0.02) N=normalize(N+VIEW*0.05); NORMAL=N;
	// the bed, bent by the waves
	vec3 bed=seen(SCREEN_UV,INV_PROJECTION_MATRIX); float dep=max(length(bed)-length(VERTEX),0.0);
	vec2 uv=SCREEN_UV+vec2(n.x,-n.y)*min(dep,0.6)*0.55/max(1.0,dist*0.25); vec3 b2=seen(uv,INV_PROJECTION_MATRIX); if(b2.z>VERTEX.z-0.01){ uv=SCREEN_UV; b2=bed; }
	float deep=max(length(b2)-length(VERTEX),0.0); mud=min(mud*(0.55+0.9*nd(p.xz*3.1+T*0.1).x),1.0); float murk=1.0-(1.0-mud*0.75)*exp(-deep*1.55);
	float F=0.02+0.98*pow(1.0-clamp(dot(N,VIEW),0.0,1.0),5.0); F=min(F,0.86);
	// what stands on the bank or in the water, mirrored
	vec3 R=reflect(-VIEW,N); float hit=0.0; vec3 mir=vec3(0.0);
	if(F>0.035){
		float st=0.10+0.02*dist; vec3 q=VERTEX+N*0.02+R*st*fract(52.98*fract(dot(FRAGCOORD.xy,vec2(0.0671,0.00584)))); vec2 su=vec2(0.0);
		for(int i=0;i<26;i++){
			q+=R*st; vec4 c=PROJECTION_MATRIX*vec4(q,1.0); if(c.w<0.05) break; su=c.xy/c.w*0.5+0.5; if(su.x<0.0||su.y<0.0||su.x>1.0||su.y>1.0) break;
			float gap=seen(su,INV_PROJECTION_MATRIX).z-q.z;
			if(gap>0.0&&gap<st*1.6+0.15){ vec3 lo=q-R*st, hi=q; for(int k=0;k<4;k++){ vec3 m=(lo+hi)*0.5; vec4 mc=PROJECTION_MATRIX*vec4(m,1.0); vec2 mu=mc.xy/mc.w*0.5+0.5; if(seen(mu,INV_PROJECTION_MATRIX).z>m.z){ hi=m; su=mu; } else lo=m; } hit=1.0; break; }
			st*=1.22;
		}
		if(hit<0.5){ vec4 c=PROJECTION_MATRIX*vec4(VERTEX+R*3000.0,1.0); if(c.w>0.05){ su=c.xy/c.w*0.5+0.5; if(su.x>0.0&&su.y>0.0&&su.x<1.0&&su.y<1.0&&texture(depth_tex,su).r<0.00002) hit=1.0; } }      // open sky, as it stands in the picture
		if(hit>0.5){ vec2 e=smoothstep(vec2(0.0),vec2(0.12,0.34),su)*smoothstep(vec2(0.0),vec2(0.12,0.34),1.0-su); hit=e.x*e.y; mir=min(texture(scene,su).rgb,vec3(4.0)); }
	}
	float edge=smoothstep(0.0,0.05,dep);
	foam=clamp(foam*smoothstep(0.35,0.75,nd(p.xz*34.0+T).x+foam*0.25),0.0,1.0)*0.55;
	ALBEDO=mix(mix(vec3(0.085,0.070,0.040),vec3(0.128,0.100,0.062),mud*0.8)*murk,vec3(0.75),foam)*(1.0-F);
	EMISSION=(texture(scene,uv).rgb*exp(-deep*vec3(0.5,0.75,1.3))*(1.0-murk)*(1.0-F)*(1.0-foam)+mir*F*hit)*1.0;
	ROUGHNESS=mix(0.045,0.16,smoothstep(20.0,120.0,dist)); SPECULAR=0.36*(1.0-hit); METALLIC=0.0; ALPHA=edge;
}
