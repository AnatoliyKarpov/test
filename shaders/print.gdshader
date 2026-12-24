shader_type spatial;
// туман не трогаем: при умножении он закрашивал весь прямоугольник
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
varying flat vec2 k;
void vertex(){ k=vec2(COLOR.r*10.0,COLOR.a); }
float el(vec2 p, vec2 c, vec2 r, float a){ p-=c; float s=sin(a),o=cos(a); p=mat2(vec2(o,-s),vec2(s,o))*p; return smoothstep(1.25,0.55,length(p/r)); }
void fragment(){
	vec2 p=UV-vec2(0.5); float a=0.0; int t=int(k.x+0.5);
	if(t==0){ a=max(el(p,vec2(0.0,0.17),vec2(0.24,0.23),0.0),el(p,vec2(0.0,-0.28),vec2(0.19,0.14),0.0)); }                                  // сапог
	else if(t==1){ a=max(el(p,vec2(-0.14,0.02),vec2(0.12,0.34),-0.10),el(p,vec2(0.14,0.02),vec2(0.12,0.34),0.10)); }                              // копыто
	else if(t==2){ a=el(p,vec2(0.0,-0.14),vec2(0.24,0.19),0.0); for(int i=0;i<4;i++){ float f=float(i)-1.5; a=max(a,el(p,vec2(f*0.21,0.24-abs(f)*0.09),vec2(0.085,0.12),f*0.22)); } } // лапа
	else if(t==3){ for(int i=0;i<4;i++){ float f=(float(i)-1.5)*0.52; vec2 d=vec2(sin(f),cos(f)); a=max(a,el(p,vec2(0.0,-0.30)+d*0.34,vec2(0.055,0.34),f)); a=max(a,el(p,vec2(0.0,-0.30)+d*0.66,vec2(0.075,0.075),0.0)); } a=max(a,0.55*el(p,vec2(0.0,-0.04),vec2(0.24,0.24),0.0)); } // перепонка
	else { a=el(p,vec2(0.0),vec2(0.20,0.26),0.0); }
	ALBEDO=mix(vec3(1.0),vec3(0.40,0.41,0.45),clamp(a*k.y*1.9,0.0,1.0)); ALPHA=1.0;
}
