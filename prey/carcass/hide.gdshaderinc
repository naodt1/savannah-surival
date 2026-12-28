void lie(inout vec3 vertex, vec3 normal){ float o=turn(r); float s=r.x*side/trunk.z; vertex-=normal*tail()*trunk.z*0.09*smoothstep(0.30,-0.02,o-reach())*step(0.0,reach())*smoothstep(-0.2,0.4,s); }
// Blood on the coat: round the hole, and at the throat, from where it runs down to the ground.
float bloody(){
	vec3 q=r/unit()+seed*5.0; float n=n3(q*16.0)*0.6+n3(q*48.0)*0.4; float e=reach(); float b=0.0;
	if(e>0.0){ float o=turn(r)-e; b=smoothstep(0.20,0.0,o+(n-0.5)*0.22)*0.97; }
	if(wound>0.0){ vec3 d=(r-throat)/unit(); d.x-=side*0.03; float w=length(vec3(d.x*0.55,d.y*0.70,d.z*0.80)); b=max(b,wound*smoothstep(0.200,0.080,w+(n-0.5)*0.16)); }
	return clamp(b,0.0,1.0); }
// Tooth marks: a few dark holes in the middle of it.
float torn(){ if(wound<=0.0) return 0.0; vec3 d=(r-throat)/unit(); float w=9.0; for(int i=0;i<5;i++){ float a=float(i)*2.4+seed*3.0; w=min(w,length(d-vec3(cos(a)*0.045,0.02+0.02*sin(a*3.0),sin(a)*0.050))); } return wound*smoothstep(0.022,0.010,w+(n3(r/unit()*70.0)-0.5)*0.012); }
