shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Живое пламя: каждый язык стоит лицом к камере. UV: место на языке, UV2.x: свой сдвиг, UV2.y: высота языка в метрах
global uniform sampler2D ntex:filter_linear,repeat_enable; global uniform float gwind;
uniform float power=1.0;
varying float sd; varying float hs;
float nt(vec2 p){ return textureLod(ntex,p/64.0,0.0).r; }
float fb(vec2 p){ return nt(p)*0.56+nt(p*2.13+7.7)*0.29+nt(p*4.31+3.1)*0.15; }
void vertex(){
	sd=UV2.x; float k=length(MODEL_MATRIX[1].xyz); float h=UV2.y*k; hs=UV2.y; vec3 c=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 r=normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z)); vec3 u=normalize(mix(vec3(0.0,1.0,0.0),INV_VIEW_MATRIX[1].xyz,0.45));
	float t=TIME*1.0+sd*17.0; float v=1.0-UV.y; float pul=0.90+0.14*sin(t*7.3)+0.09*sin(t*12.7+1.0);
	vec3 w=c+r*(UV.x-0.5)*h*0.92+u*(v*pul-0.10)*h; w.x+=v*v*h*(0.10+gwind*0.42)*(0.7+0.5*sin(t*2.1)); w.z+=v*v*h*0.10*sin(t*1.7+2.0); w+=normalize(INV_VIEW_MATRIX[3].xyz-c)*0.05*k;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
	float v=1.0-UV.y; float x=(UV.x-0.5)*2.0; float t=TIME; float s=sd*31.7;
	vec2 q=vec2(x*5.2+s,v*5.0*(0.6+hs*0.5)-t*7.4); float n1=fb(q*1.25); float n2=fb(vec2(x*9.0-s,v*8.0-t*11.0)*1.5);
	x+=(fb(vec2(s+3.0,v*4.2-t*5.6))-0.5)*1.15*v; float w=mix(0.66,0.16,pow(v,0.85))*smoothstep(-0.10,0.16,v); // толще внизу, к концу языка тоньше
	float e=1.0-abs(x)/max(w,0.02); float f=e*0.95+(n1-0.52)*2.5*(0.25+v)+(n2-0.5)*0.9*v+0.18-v*0.75; f*=smoothstep(0.0,0.10,v); f-=smoothstep(0.80,1.0,v)*1.2; f-=smoothstep(0.72,0.98,abs((UV.x-0.5)*2.0))*1.2;
	float a=smoothstep(0.02,0.42,f); float heat=clamp(f*1.05+0.10-v*0.30,0.0,1.4);
	vec3 c=mix(vec3(0.75,0.07,0.01),vec3(1.0,0.26,0.03),smoothstep(0.05,0.35,heat)); c=mix(c,vec3(1.0,0.60,0.14),smoothstep(0.35,0.72,heat)); c=mix(c,vec3(1.0,0.90,0.55),smoothstep(0.75,1.25,heat));
	c=mix(c,vec3(0.22,0.30,0.75),smoothstep(0.16,0.02,v)*0.35); float em=mix(0.9,2.3,smoothstep(0.1,1.0,heat))*power; a*=0.94;
	ALBEDO=c*em*a; ALPHA=a; PREMUL_ALPHA_FACTOR=0.55;
}
