shader_type spatial;
render_mode depth_draw_always, cull_back;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D scr:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float murk=0.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float wv(vec2 p){float t=TIME*0.5; float a=vn(p*0.55+vec2(t,t*0.6)); return a*0.55+vn(p*1.3+a*1.2-vec2(t*0.9,t*0.5))*0.3+vn(p*3.1+vec2(t*1.1,-t))*0.13+vn(p*7.3-vec2(t*1.6,t*0.7))*0.05;}
void fragment(){
	float d=-hb(wp.xz); if(d<-0.12) discard; float k=1.0-exp(-max(d,0.0)*mix(0.62,1.9,murk)); float e=0.1; float am=(1.1+gwind*1.7)*mix(1.0,0.3,murk)*smoothstep(-0.05,0.5,d);
	float sw=smoothstep(0.6,3.0,d); vec2 sp_=wp.xz*0.16; float s0=vn(sp_+vec2(TIME*0.11,TIME*0.07)),s1=vn(sp_+vec2(0.12,0.0)+vec2(TIME*0.11,TIME*0.07)),s2=vn(sp_+vec2(0.0,0.12)+vec2(TIME*0.11,TIME*0.07)); float a=wv(wp.xz),b=wv(wp.xz+vec2(e,0)),c=wv(wp.xz+vec2(0,e)); b+=(s1-s0)*0.55*sw; c+=(s2-s0)*0.55*sw; vec3 n=normalize(vec3((a-b)*am*1.5,1.0,(a-c)*am*1.5)); vec3 vN=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); NORMAL=vN;
	vec2 off=n.xz*0.055*clamp(d,0.0,1.5); vec3 under=textureLod(scr,SCREEN_UV+off,murk*1.5).rgb;
	vec3 deep=mix(vec3(0.010,0.060,0.085),vec3(0.030,0.036,0.012),murk); vec3 tint=mix(vec3(0.62,0.90,0.88),vec3(0.55,0.52,0.28),murk);
	float sh=1.0-cloudsh(wp.xz,TIME)*0.3*gcloud; vec3 sc=mix(vec3(0.02,0.13,0.16),vec3(0.05,0.055,0.02),murk);
	float wl=fract(d*1.1-TIME*0.16+vn(wp.xz*0.5)*0.7); float line=smoothstep(0.80,0.97,wl)*smoothstep(1.0,0.97,wl)*smoothstep(1.7,0.2,d); float br=vn(wp.xz*4.2+vec2(TIME*0.25,0.0))*0.6+vn(wp.xz*9.0-TIME*0.2)*0.4;
	float foam=(smoothstep(0.30,0.0,d)*0.9+line*0.9)*smoothstep(0.34,0.66,br+(vn(wp.xz*17.0+TIME*0.3)-0.5)*0.5)*(1.0-murk*0.75); float cap=smoothstep(0.66,0.90,a)*smoothstep(0.60,0.85,vn(wp.xz*vec2(2.3,5.1)+vec2(TIME*0.35,TIME*0.1))*0.7+vn(wp.xz*11.0)*0.35); foam+=cap*0.55*smoothstep(0.25,0.9,gwind)*k*(1.0-murk); foam=clamp(foam,0.0,1.0);
	float rip=0.0; if(gwet>0.2){ for(int i=0;i<2;i++){ vec2 q=wp.xz*(1.5+float(i)*0.9)+float(i)*3.7; vec2 ii=floor(q); vec2 f=fract(q)-0.5+(vec2(hs(ii),hs(ii+7.0))-0.5)*0.4; float ph=fract(TIME*0.9+hs(ii+3.0)); rip+=smoothstep(0.05,0.0,abs(length(f)-ph*0.45))*(1.0-ph); } rip*=gwet; }
	vec3 col=mix(sc,deep,k)*sh; col*=mix(1.0,0.55+0.9*s0,sw); col+=vec3(0.012,0.055,0.055)*smoothstep(0.55,0.85,a)*(1.0-murk)*sh; col=mix(col,vec3(0.62,0.70,0.72),foam);
	float al=smoothstep(-0.12,0.02,d); float thru=(1.0-k)*(1.0-foam);
	ALBEDO=col*(1.0-thru)+vec3(0.10)*rip; EMISSION=mix(under,under*tint*(1.0-0.5*k),smoothstep(0.0,0.25,d))*thru; ALPHA=al; ROUGHNESS=0.05+foam*0.7; SPECULAR=mix(0.5,0.30,sw); METALLIC=0.0;
	float vl=smoothstep(0.62,0.9,vn(wp.xz*0.9)*0.6+vn(wp.xz*5.0)*0.4)*murk; ALBEDO=mix(ALBEDO,vec3(0.055,0.085,0.018),vl); EMISSION*=1.0-vl; ROUGHNESS=mix(ROUGHNESS,0.8,vl);
}
