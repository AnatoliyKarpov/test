shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/ground.gdshaderinc"
global uniform vec3 ppos; global uniform sampler2D ntex:filter_linear,repeat_enable; // ntex: готовый шум, один замер вместо четырёх вычислений
uniform float thr=0.0; uniform bool flower=false; uniform vec3 fc=vec3(1.0); uniform float tall=1.0; uniform float field=0.0; // field: сорт растёт полями, каждый на своём месте
varying vec3 gc; varying float wt; varying float up; varying vec3 bn; varying float cs;
const float FLD=0.85;
float nt(vec2 p){ return textureLod(ntex,p/64.0,0.0).r; }
// Сначала узнаём, растёт ли тут что-нибудь. Нет: травинка схлопывается в точку, и больше на неё ничего не тратится
uniform float geo=0.0; varying float vr;
void vertex(){
	vec3 NORMAL0=NORMAL; vr=1.0;
	vec2 w=MODEL_MATRIX[3].xz; float dd=length(w-ppos.xz); float s=0.0; vec4 g=vec4(0.0); float r=0.0; float r2=0.0; up=VERTEX.y; wt=0.0;
	if(dd<27.4){ r=hs(floor(w*8.0)); vec2 uv=(w+1024.0)/2048.0; g=textureLod(gmap,uv,0.0); float m=g.a*(0.55+0.9*nt(w*0.12));
		if(m>r*0.9+thr){ r2=hs(floor(w*8.0)+3.3); s=(0.55+0.75*r2)*smoothstep(0.0,0.5,m)*(0.62+0.85*smoothstep(0.25,0.75,nt(w*0.55+4.0)));
			if(field>0.0){ float f=nt(w*0.030+vec2(field,field*1.7))+(nt(w*0.31+field)-0.5)*0.16; s*=step(r2*0.10,f-FLD)*tall; s*=mix(0.75,1.15,smoothstep(0.0,0.12,f-FLD)); }
			else if(flower) s*=step(0.62,nt(w*0.09+fc.xy*9.0)); else s*=tall;
			s*=1.0-smoothstep(0.55,0.95,textureLod(slmap,uv,0.0).r*2.0); s*=1.0-smoothstep(0.10,0.42,dot(textureLod(bmap,uv,0.0).rg,vec2(1.0))+(r-0.5)*0.12);
			vec2 cu=cutm(w); s*=1.0-smoothstep(0.15,0.55,cu.x); float mw=mown(w); if(mw>0.05) s*=field>0.0||flower?1.0-smoothstep(0.2,0.6,mw):mix(1.0,0.26,smoothstep(0.15,0.7,mw)); wt=gwet*(1.0-0.9*cu.y); if(gpud.x>0.01) s*=1.0-0.62*pudd(w,cu.y); s*=1.0-smoothstep(23.5,27.4,dd); } }
	if(s<0.02){ VERTEX=vec3(0.0,-400.0,0.0); NORMAL=vec3(0.0,1.0,0.0); gc=vec3(0.0); cs=0.0; bn=vec3(0.0,1.0,0.0); }
	else {
		s=s<1.0?s:1.0+(s-1.0)*0.38; // не выше колена-бедра: в траве видно и ноги, и добычу
		float a=r2*39.0; vec3 v=VERTEX*s; mat2 R=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); v.xz=R*v.xz;
		float k=v.y*v.y; float t=TIME*(1.4+gwind*1.6); float gust=nt(w*0.06-vec2(TIME*0.5*(0.4+gwind),0.0)); float g2=nt(w*0.35-vec2(TIME*1.1*(0.4+gwind),TIME*0.2));
		float bx=(sin(t+w.x*0.5+w.y*0.3)*0.35+gust*2.0+g2*1.1)*(0.28+gwind*0.80)*(field>0.0?0.42:1.0); bx=min(bx,1.15/max(v.y,0.35)); v.x+=k*bx; v.z+=k*(cos(t*0.8+w.y*0.6)*0.4+g2*0.5)*(0.3+gwind)*(field>0.0?0.5:1.0); v.y-=k*bx*bx*0.20;
		vec2 pd=w-ppos.xz; float p=1.0-smoothstep(0.2,1.0,dd); v.xz+=normalize(pd+0.001)*p*v.y*0.9; v.y*=1.0-p*0.55;
		VERTEX=vec3(v.x,hb(w)+v.y-0.02-MODEL_MATRIX[3].y,v.z); NORMAL=vec3(0.0,1.0,0.0);
		bn=vec3(R*NORMAL0.xz,NORMAL0.y).xzy; bn=normalize(bn+vec3(-k*bx*0.8,0.35,-k*0.2)); // свои нормали листа: видно, где он выгнут
		vr=geo>0.5?mix(0.66,1.24,hs(floor(w*8.0)+7.7))*mix(0.72,1.14,smoothstep(0.25,0.75,nt(w*0.9+11.0))):1.0; cs=cloudsh(w,TIME)*0.38*gcloud; gc=g.rgb*mix(0.80,1.28,r)*(1.0-cs)*(1.0+(gust*0.20+g2*0.12)*up*2.0); gc=mix(gc,gc*vec3(1.18,1.05,0.68),smoothstep(0.58,0.85,nt(w*0.17+20.0))*0.60); if(r2>0.88) gc*=vec3(1.18,1.08,0.80);
		gc=mix(vec3(dot(gc,vec3(0.3,0.6,0.1))),gc,0.90)*vec3(0.72,0.80,0.80);
	}
}
void fragment(){
	vec3 n=normalize(bn); vec3 N=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); if(!FRONT_FACING&&N.z<0.0) N=normalize(vec3(N.xy,-N.z*0.6)); NORMAL=N;
	vec3 c=gc*mix(0.34,0.98,smoothstep(0.0,0.42,up)); if(flower) c=mix(COLOR.rgb,c,field>0.0?0.04:0.1)*(field>0.0?1.0-cs:1.0); if(geo>0.5) c=gc*COLOR.rgb*vr*mix(0.38,1.22,smoothstep(0.0,0.45,up));
	ALBEDO=c*(1.0-0.30*wt); ROUGHNESS=mix(geo>0.5?0.52:0.66,0.36,wt); SPECULAR=mix(0.34,0.42,wt); AO=mix(0.45,1.0,smoothstep(0.0,0.3,up)); AO_LIGHT_AFFECT=0.35; BACKLIGHT=c*(flower?vec3(0.40):vec3(0.30,0.36,0.14)); }
