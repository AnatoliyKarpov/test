shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/mat.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_white = 0.0;
uniform float flash = 0.0;
uniform float rim_amt = 0.25;
uniform float scl = 1.0;
uniform float wetb = 0.0;
uniform float rot = 0.0;
varying vec3 rp; varying flat float mid;
uniform float slim=0.0; // на сколько вжать ткань, чтобы она пряталась под доспехом
void vertex(){ rp=vec3(UV.x,UV2.x,UV.y); mid=UV2.y; VERTEX-=NORMAL*slim; }
void fragment(){
	Det d=detail(rp,mid,scl); int m=int(mid+0.02);
	vec3 k0=COLOR.rgb; float wm=mix(1.0,step(0.93,min(k0.r,min(k0.g,k0.b))/max(max(k0.r,max(k0.g,k0.b)),1e-4)),tint_white); vec3 c=matcol(k0*mix(vec3(1.0),tint.rgb,wm),d.col); c*=0.62+0.5*d.h;
	NORMAL=bump(NORMAL,VERTEX,rp,d.g);
	ALBEDO=mix((c*(1.0-0.25*wetb)),(c*(1.0-0.25*wetb))*vec3(0.42,0.40,0.26),rot); ROUGHNESS=mix(d.rough,0.35,wetb*0.6); METALLIC=d.metal; SPECULAR=0.4;
	if(m==9){ SSS_STRENGTH=0.12; }
	RIM=(m==8||m==7)?rim_amt+0.25:rim_amt*0.6; RIM_TINT=0.6;
	EMISSION=vec3(1.0,0.55,0.4)*flash;
}
