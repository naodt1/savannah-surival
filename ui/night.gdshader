shader_type canvas_item;
// The edges of a cat's sight after dark: clear in the middle, falling away at the sides.
uniform float eyes = 0.0;
void fragment(){ vec2 p=(UV-0.5)*vec2(1.0,0.82); float v=smoothstep(0.30,0.68,length(p)); COLOR=vec4(0.0,0.012,0.022,v*0.62*eyes); }
