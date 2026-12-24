shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled;
varying float al;
void vertex(){ al=COLOR.a; }
void fragment(){ vec2 p=UV-vec2(0.5); float toe=length(vec2(p.x*2.1,(p.y+0.18)*2.3)); float heel=length(vec2(p.x*2.7,(p.y-0.30)*3.6)); float a=max(smoothstep(0.62,0.34,toe),smoothstep(0.62,0.34,heel)); ALBEDO=mix(vec3(1.0),vec3(0.62,0.64,0.70),a*al*1.5); ALPHA=1.0; }
