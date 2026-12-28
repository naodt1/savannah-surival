// Where a body is opened, and how far. Everything is measured on the animal standing up, so that it stays in place however the body lies.
uniform vec4 trunk = vec4(0.0, 0.62, 0.26, -0.28);      // shoulder, length to the hip, half width, where the neck begins
uniform vec2 tall = vec2(0.70, 1.29);                   // belly and back
uniform vec3 throat = vec3(0.0, 0.9, -0.6);
instance uniform float eaten : hint_range(0.0, 1.0) = 0.0;
instance uniform float side = -1.0;                     // the flank that lies on top: +1 its right one
instance uniform float start = 0.75;                    // where the first bite was made, from shoulder to hip
instance uniform float high = 0.42;                      // nearer the belly or nearer the back
instance uniform float wound = 0.0;                     // killed by the throat
instance uniform float dry = 0.0;                       // 0 fresh .. 1 old
instance uniform float seed = 0.0;
varying vec3 r;
float h31(vec3 q){ q=fract(q*vec3(0.1031,0.1030,0.0973)); q+=dot(q,q.yxz+33.33); return fract((q.x+q.y)*q.z); }
float n3(vec3 q){ vec3 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
float unit(){ return trunk.y/0.62; }                    // against a wildebeest
// 0 the first mouthful .. 1 the last one; head, lower legs, back and the side on the ground are left.
float turn(vec3 p){
	float t=(p.z-trunk.x)/trunk.y, u=(p.y-tall.x)/(tall.y-tall.x), s=p.x*side/trunk.z; vec3 q=p/unit()+seed*7.0;
	float o=length(vec3(t-mix(start,0.72,smoothstep(0.15,0.8,eaten)),(u-mix(high,0.42,smoothstep(0.2,0.8,eaten)))*0.55,max(0.72-s,0.0)*0.42))/1.15;
	o+=max(-0.12-s,0.0)*1.1+max(-u,0.0)*1.25+max(-0.42-t,0.0)*1.5+max(u-0.86,0.0)*1.2;
	return o+(n3(q*9.0)-0.5)*0.13+(n3(q*27.0)-0.5)*0.05; }
float tail(){ return mix(1.0,0.08,smoothstep(1.14,1.26,(r.z-trunk.x)/trunk.y)); }      // behind the hips there is only the tail, too thin to sink in
float reach(){ return eaten>0.002?1.06*pow(eaten,0.72)+0.035:-1.0; }
vec3 bumped(vec3 n, vec3 v, float h, float k){ vec3 dx=dFdx(v), dy=dFdy(v); vec3 a=cross(dy,n), b=cross(n,dx); float d=dot(dx,a); vec3 g=sign(d)*(dFdx(h)*a+dFdy(h)*b); return normalize(max(abs(d),1e-9)*n-k*g); }
