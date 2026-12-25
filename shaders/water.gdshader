shader_type spatial;
render_mode depth_draw_always, cull_back;
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/rip.gdshaderinc"
uniform sampler2D scr:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float murk=0.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float wv(vec2 p){float t=TIME*0.5; float a=vn(p*0.55+vec2(t,t*0.6)); return a*0.55+vn(p*1.3+a*1.2-vec2(t*0.9,t*0.5))*0.3+vn(p*3.1+vec2(t*1.1,-t))*0.13+vn(p*7.3-vec2(t*1.6,t*0.7))*0.05;}
void fragment(){
	float d=-hb(wp.xz); if(d<-0.12) discard; float ds=d<1.6?-hsm(wp.xz):d; vec4 sw_=ds<0.9?swash(wp.xz,-ds,TIME):vec4(1.0,0.0,1.0,0.0); float nr_=1.0-smoothstep(0.02,0.55,ds); // nr_: у самого берега вода тоньше и прозрачнее
	 float k=1.0-exp(-max(d,0.0)*mix(0.62,1.9,murk)); float e=0.1; float am=(1.1+gwind*1.7)*mix(1.0,0.3,murk)*smoothstep(-0.05,0.5,d);
	float sw=smoothstep(0.6,3.0,d); vec2 sp_=wp.xz*0.16; float s0=vn(sp_+vec2(TIME*0.11,TIME*0.07)),s1=vn(sp_+vec2(0.12,0.0)+vec2(TIME*0.11,TIME*0.07)),s2=vn(sp_+vec2(0.0,0.12)+vec2(TIME*0.11,TIME*0.07)); float a=wv(wp.xz),b=wv(wp.xz+vec2(e,0)),c=wv(wp.xz+vec2(0,e)); b+=(s1-s0)*0.55*sw; c+=(s2-s0)*0.55*sw; vec3 rg=ripg(wp.xz); vec3 n=normalize(vec3((a-b)*am*1.5-rg.x*16.0,1.0,(a-c)*am*1.5-rg.y*16.0)); vec3 vN=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); NORMAL=vN;
	vec2 off=n.xz*0.055*clamp(d,0.0,1.5); vec3 under=textureLod(scr,SCREEN_UV+off,murk*1.5).rgb;
	vec3 deep=mix(vec3(0.010,0.060,0.085),vec3(0.030,0.036,0.012),murk); vec3 tint=mix(vec3(0.62,0.90,0.88),vec3(0.55,0.52,0.28),murk);
	float sh=1.0-cloudsh(wp.xz,TIME)*0.3*gcloud; vec3 sc=mix(vec3(0.02,0.13,0.16),vec3(0.05,0.055,0.02),murk);
	float sea=textureLod(seam,(wp.xz+1024.0)/2048.0,0.0).r; float ph=TIME*(0.115+0.03*gwind)+vn(wp.xz*0.035)*1.6+vn(wp.xz*0.11+9.0)*0.35; float cr=fract(ph+max(ds,0.0)*0.62+(vn(wp.xz*0.35)-0.5)*0.16); // гребень идёт к берегу и приходит ровно к началу наката
	float bk=smoothstep(2.4,0.35,ds)*smoothstep(0.02,0.12,ds)*mix(0.12,1.0,sea); float crest=(cr>0.5?smoothstep(0.965,1.0,cr):smoothstep(0.15,0.0,cr))*bk; float back=(cr>0.5?0.0:smoothstep(0.42,0.05,cr))*bk; // кромка к берегу резкая, назад тянется кружево
	float lc=vn(wp.xz*2.7+vec2(TIME*0.18,-TIME*0.10))*0.55+vn(wp.xz*6.9-TIME*0.13)*0.30+vn(wp.xz*15.0+TIME*0.2)*0.15;
	float foam=crest*smoothstep(0.46,0.72,lc+crest*0.20)*0.85+back*smoothstep(0.52,0.76,lc)*0.55; foam=max(foam,sw_.y*nr_); foam*=1.0-murk*0.85; float cap=smoothstep(0.66,0.90,a)*smoothstep(0.60,0.85,vn(wp.xz*vec2(2.3,5.1)+vec2(TIME*0.35,TIME*0.1))*0.7+vn(wp.xz*11.0)*0.35); foam+=cap*0.55*smoothstep(0.25,0.9,gwind)*k*(1.0-murk); foam=clamp(foam+smoothstep(0.05,0.18,abs(rg.z))*0.22*lc,0.0,1.0);
	float rip=clamp(dot(rg.xy,vec2(-0.55,-0.83))*18.0,0.0,0.7);
	vec3 col=mix(sc,deep,k)*sh; col*=mix(1.0,0.55+0.9*s0,sw); col+=vec3(0.012,0.055,0.055)*smoothstep(0.55,0.85,a)*(1.0-murk)*sh; col=mix(col,vec3(0.62,0.70,0.72),foam);
	float al=mix(1.0,sw_.x,smoothstep(0.10,-0.02,ds)); al=max(al,foam*step(-0.02,d)); float thru=(1.0-k)*(1.0-foam);
	ALBEDO=col*(1.0-thru)+vec3(0.10)*rip; EMISSION=mix(under,under*tint*(1.0-0.5*k),smoothstep(0.0,0.25,d))*thru; ALPHA=al; ROUGHNESS=0.05+foam*0.7; SPECULAR=mix(0.5,0.30,sw); METALLIC=0.0;
	vec3 VW=(INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz; vec3 nr=normalize(mix(vec3(0.0,1.0,0.0),n,0.40)); vec3 RR=reflect(-VW,nr); RR.y=abs(RR.y); float fr=mix(0.30,1.0,pow(1.0-clamp(dot(VW,nr),0.0,1.0),4.0)); EMISSION+=skyrefl(RR,TIME,0.16)*fr*(1.0-foam)*smoothstep(0.0,0.5,d)*(1.0-0.5*murk);
	float vl=smoothstep(0.62,0.9,vn(wp.xz*0.9)*0.6+vn(wp.xz*5.0)*0.4)*murk; ALBEDO=mix(ALBEDO,vec3(0.055,0.085,0.018),vl); EMISSION*=1.0-vl; ROUGHNESS=mix(ROUGHNESS,0.8,vl);
}
