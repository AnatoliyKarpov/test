shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/mat.gdshaderinc"
global uniform vec3 ppos; global uniform float gwind; global uniform float gwet; global uniform float gsnow;
uniform float sway=0.0; uniform vec4 tint:source_color=vec4(1.0); uniform bool fade=true; uniform float backlight_amt=0.0; uniform float snowable=1.0;
global uniform sampler2D spl1:filter_linear,repeat_disable;
varying flat float snl; varying vec3 rp; varying flat float mid; varying vec3 wn; varying vec3 wpos;
float h3(vec3 p){ p=fract(p*0.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n3(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){
	rp=vec3(UV.x,UV2.x,UV.y); mid=UV2.y; wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if(sway>0.0){
		vec3 w=wpos; float h=max(0.0,VERTEX.y); float k=sway*h*h*0.012; float leafy=mid>9.5&&mid<10.9?1.0:0.0;
		float t=TIME*(1.1+gwind); float ph=MODEL_MATRIX[3].x*0.23+MODEL_MATRIX[3].z*0.19; float gust=0.6+0.8*sin(TIME*0.55+w.x*0.035+w.z*0.02)*sin(TIME*0.23+w.z*0.03);
		vec3 o=vec3(sin(t+ph)*0.6+gust,0.0,cos(t*0.8+ph)*0.6)*k*(0.3+gwind);
		o+=vec3(sin(t*4.3+w.x*2.1+w.y*1.7),sin(t*3.7+w.z*2.3),cos(t*4.1+w.z*1.9))*0.024*sway*min(h,3.0)*0.5*(0.25+gwind)*leafy*(0.6+0.6*gust);
		VERTEX+=(inverse(mat3(MODEL_MATRIX))*o);
	}
	wn=normalize(mat3(MODEL_MATRIX)*NORMAL); snl=smoothstep(0.15,0.55,textureLod(spl1,(MODEL_MATRIX[3].xz+1024.0)/2048.0,0.0).b);
}
void fragment(){
	if(fade && PROJECTION_MATRIX[3][3]<0.5){
		vec3 P=(VIEW_MATRIX*vec4(ppos+vec3(0.0,0.9,0.0),1.0)).xyz; float L=length(P); vec3 n=P/L; float a=dot(VERTEX,n); float d=length(VERTEX-n*a);
		if(a<L-1.3){ float f=smoothstep(1.5,3.6,d); float dz=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); if(f<dz*0.92+0.08 && f<0.999) discard; }
	}
	Det d=detail(rp,mid,1.0); int m=int(mid+0.02); bool lf=m==10;
	if(lf && dot(NORMAL,VIEW)<0.0) NORMAL=-NORMAL;
	vec3 c=matcol(COLOR.rgb*tint.rgb,d.col); c*=0.62+0.5*d.h; float r=d.rough; if(m==15){ float q=n3(rp*5.0)*0.6+n3(rp*13.0)*0.4; float f=n3(rp*46.0); float k=smoothstep(0.30,0.52,q); vec3 g=c*vec3(0.74,0.60,0.62)*(0.45+0.85*f)*(0.7+0.6*q); c=mix(vec3(0.115,0.117,0.112)*(0.5+0.9*d.h),g,k); r=0.95; } if(m==10) r=max(r,0.62);
	NORMAL=bump(NORMAL,VERTEX,rp,d.g*(lf?0.4:1.0));
	float sn=max(gsnow,snl)*snowable*smoothstep(0.45,0.8,wn.y+d.h*0.25-0.12); c=mix(c,vec3(0.80,0.85,0.92),sn); r=mix(r,0.7,sn);
	c*=1.0-0.3*gwet*(1.0-d.metal); r=mix(r,r*0.35+0.05,gwet*0.75);
	ALBEDO=c; ROUGHNESS=r; METALLIC=d.metal*(1.0-sn); SPECULAR=lf?0.25:0.4;
	if(m==18){ float fr=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); EMISSION=c*(0.32+0.7*fr); SPECULAR=0.7; } if(m==17) SPECULAR=0.6; if(m==19) SPECULAR=0.55;
	BACKLIGHT=vec3(backlight_amt)*c*(lf?1.0:0.0);
}
