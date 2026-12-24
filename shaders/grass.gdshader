shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/ground.gdshaderinc"
global uniform vec3 ppos;
uniform float L=56.0; uniform float thr=0.0; uniform bool flower=false; uniform vec3 fc=vec3(1.0); uniform float tall=1.0;
varying vec3 gc; varying float wt; varying float rr; varying float up; varying vec3 bn;
void vertex(){
	vec2 o=MODEL_MATRIX[3].xz; vec2 w=o+L*floor((ppos.xz-o)/L+0.5); float r=hs(floor(w*8.0)); float r2=hs(floor(w*8.0)+3.3);
	vec4 g=textureLod(gmap,(w+1024.0)/2048.0,0.0); float pt=vn(w*0.12); float m=g.a*(0.55+0.9*pt); float s=(m>r*0.9+thr)?(0.6+0.8*r2)*smoothstep(0.0,0.5,m)*(0.75+0.6*vn(w*0.21+4.0)):0.0;
	float e_=0.9; vec2 sl_=vec2(hb(w+vec2(e_,0.0))-hb(w-vec2(e_,0.0)),hb(w+vec2(0.0,e_))-hb(w-vec2(0.0,e_)))/(2.0*e_); s*=1.0-smoothstep(0.55,0.95,length(sl_)); s*=1.0-smoothstep(0.10,0.42,dot(textureLod(bmap,(w+1024.0)/2048.0,0.0).rg,vec2(1.0))+(r-0.5)*0.12);
	vec2 cu=cutm(w); s*=1.0-smoothstep(0.15,0.55,cu.x); wt=gwet*(1.0-0.9*cu.y); rr=r; s*=1.0-0.35*pudd(w,cu.y); float dd=length(w-ppos.xz); s*=1.0-smoothstep(L*0.42,L*0.49,dd); s*=flower?1.0:tall;
	if(flower) s*=step(0.62,vn(w*0.09+fc.xy*9.0));
	float a=r2*39.0; vec3 v=VERTEX*s; mat2 R=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); v.xz=R*v.xz; up=VERTEX.y;
	float k=v.y*v.y; float t=TIME*(1.4+gwind*1.6); float gust=vn(w*0.06-vec2(TIME*0.5*(0.4+gwind),0.0)); float g2=vn(w*0.35-vec2(TIME*1.1*(0.4+gwind),TIME*0.2));
	float bx=(sin(t+w.x*0.5+w.y*0.3)*0.35+gust*2.0+g2*1.1)*(0.35+gwind*1.3); v.x+=k*bx; v.z+=k*(cos(t*0.8+w.y*0.6)*0.4+g2*0.5)*(0.3+gwind); v.y-=k*bx*bx*0.12;
	vec2 pd=w-ppos.xz; float p=1.0-smoothstep(0.2,1.0,length(pd)); v.xz+=normalize(pd+0.001)*p*v.y*0.9; v.y*=1.0-p*0.55;
	VERTEX=vec3(w.x+v.x,hb(w)+v.y-0.02,w.y+v.z)-MODEL_MATRIX[3].xyz; NORMAL=vec3(0.0,1.0,0.0);
	bn=normalize(vec3(R*vec2((fract(float(VERTEX_ID)*0.2)-0.4)*0.9,0.0),0.0).xzy*0.8+vec3(-k*bx*1.2,1.0,0.0));
	gc=g.rgb*mix(0.80,1.28,r)*(1.0-cloudsh(w,TIME)*0.38*gcloud)*(1.0+(gust*0.20+g2*0.12)*up*2.0); gc=mix(gc,gc*vec3(1.25,1.10,0.64),smoothstep(0.58,0.85,vn(w*0.17+20.0))*0.75); if(r2>0.88) gc*=vec3(1.22,1.1,0.75);
}
void fragment(){ NORMAL=normalize((VIEW_MATRIX*vec4(normalize(bn),0.0)).xyz); vec3 c=gc*mix(0.34,0.98,smoothstep(0.0,0.42,up)); if(flower) c=mix(COLOR.rgb,c,0.1); float bead=step(0.80,hs(vec2(floor(up*17.0)+rr*91.0,floor(rr*577.0))))*smoothstep(0.25,0.6,wt)*step(0.12,up); ALBEDO=mix(c*(1.0-0.30*wt),vec3(0.62,0.70,0.72),bead*0.42); ROUGHNESS=mix(mix(0.72,0.30,wt),0.06,bead); SPECULAR=0.22; AO=mix(0.45,1.0,smoothstep(0.0,0.3,up)); AO_LIGHT_AFFECT=0.35; BACKLIGHT=c*vec3(0.55,0.6,0.25); }
