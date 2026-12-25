shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/mat.gdshaderinc"
global uniform vec3 ppos;
uniform float thr=0.35; uniform vec4 m0=vec4(0.0); uniform vec4 m1=vec4(0.0); uniform vec4 m2=vec4(0.0); uniform float patch_=0.1; uniform float sway=0.0; uniform float onwater=0.0; uniform vec2 szr=vec2(0.8,1.3); uniform float sd=0.0; uniform vec4 tint:source_color=vec4(1.0);
varying vec3 rp; varying flat float mid; varying float snl; varying float cs;
void vertex(){
	vec2 w=MODEL_MATRIX[3].xz; float dd=length(w-ppos.xz); float r=hs(floor(w*8.0)+sd); float r2=0.0; vec2 uv=(w+1024.0)/2048.0; float hgt=0.0; vec4 a1=vec4(0.0); float s=0.0; rp=vec3(0.0); mid=0.0; snl=0.0; cs=1.0;
	if(dd<27.4){ a1=textureLod(spl1,uv,0.0); float m=dot(textureLod(spl0,uv,0.0),m0)+dot(a1,m1)+dot(textureLod(spl2,uv,0.0),m2); m*=smoothstep(0.30,0.62,vn(w*patch_+sd*3.0))*1.35;
		if(m>thr+r*0.35){ hgt=hb(w); if(onwater>0.5) m=smoothstep(-0.25,-0.45,hgt)*smoothstep(-1.6,-0.9,hgt)*step(0.5,vn(w*patch_+sd*3.0))*m; else m*=smoothstep(0.05,0.35,hgt);
			if(m>thr+r*0.35){ r2=hs(floor(w*8.0)+3.3+sd); s=mix(szr.x,szr.y,r2)*(1.0-smoothstep(23.5,27.4,dd))*(smoothstep(0.0,0.06,m-thr-r*0.35)*0.4+0.6);
				s*=1.0-smoothstep(0.7,1.1,textureLod(slmap,uv,0.0).r*2.0); s*=1.0-smoothstep(0.15,0.45,dot(textureLod(bmap,uv,0.0).rg,vec2(1.0))); s*=1.0-smoothstep(0.2,0.6,mown(w)); s*=1.0-smoothstep(0.15,0.55,cutm(w).x); } } }
	if(s<0.02) VERTEX=vec3(0.0,-400.0,0.0); else {
	float a=r2*39.0; vec3 v=VERTEX*s; mat2 R=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); v.xz=R*v.xz; vec3 n=NORMAL; n.xz=R*n.xz;
	if(sway>0.0){ float k=v.y*v.y*sway; float t=TIME*(1.4+gwind*1.6); float gust=vn(w*0.06-vec2(TIME*0.5*(0.4+gwind),0.0)); v.x+=k*(sin(t+w.x*0.5+w.y*0.3)*0.5+gust*2.0)*(0.3+gwind); v.z+=k*cos(t*0.8+w.y*0.6)*0.4*(0.3+gwind); vec2 pd=w-ppos.xz; float p=1.0-smoothstep(0.2,0.95,length(pd)); v.xz+=normalize(pd+0.001)*p*v.y*0.8; v.y*=1.0-p*0.5; }
	float e=0.6; vec2 sl=vec2(hb(w+vec2(e,0))-hb(w-vec2(e,0)),hb(w+vec2(0,e))-hb(w-vec2(0,e)))/(2.0*e); float base=onwater>0.5?0.015+sin(TIME*1.1+w.x)*0.012:hgt+dot(sl,v.xz)-0.01;
	rp=vec3(UV.x,UV2.x,UV.y); mid=UV2.y; snl=smoothstep(0.2,0.6,a1.b); cs=1.0-cloudsh(w,TIME)*0.38*gcloud;
	VERTEX=vec3(v.x,base+v.y-MODEL_MATRIX[3].y,v.z); NORMAL=normalize(n); COLOR.rgb*=mix(0.8,1.2,r)*tint.rgb;
	}
}
void fragment(){
	Det d=detail(rp,mid,1.0); int m=int(mid+0.02); bool lf=m==10||m==0; if(dot(NORMAL,VIEW)<0.0) NORMAL=-NORMAL;
	vec3 c=matcol(COLOR.rgb,d.col)*(0.62+0.5*d.h)*cs; float rg=d.rough; if(m==15){ c*=vec3(0.95,0.85,0.95); rg=0.95; } if(lf) rg=max(rg,0.7); NORMAL=bump(NORMAL,VERTEX,rp,d.g*(lf?0.3:1.0));
	vec3 wn=(INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz; float sn=snl*smoothstep(0.35,0.75,wn.y)*(m==11?0.0:0.8); c=mix(c,vec3(0.78,0.84,0.92),sn);
	ALBEDO=c*(1.0-0.3*gwet); ROUGHNESS=mix(m==11?0.15:clamp(rg+0.15,0.45,1.0),0.35,gwet*0.7); SPECULAR=lf?0.2:0.4; BACKLIGHT=lf?c*0.35:vec3(0.0);
}
