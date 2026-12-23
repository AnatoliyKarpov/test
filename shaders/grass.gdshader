shader_type spatial;
render_mode cull_disabled, diffuse_burley, shadows_disabled;
global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform vec3 ppos; global uniform float gwind; global uniform float gwet; global uniform float gcloud;
uniform float L=72.0; uniform float thr=0.0; uniform bool flower=false; uniform vec3 fc=vec3(1.0);
varying vec3 gc; varying float up;
float hs(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=ivec2(floor(q));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
void vertex(){
	vec2 o=MODEL_MATRIX[3].xz; vec2 w=o+L*floor((ppos.xz-o)/L+0.5); float r=hs(floor(w*8.0)); float r2=hs(floor(w*8.0)+3.3);
	vec4 g=textureLod(gmap,(w+1024.0)/2048.0,0.0); float m=g.a*(0.55+0.9*vn(w*0.12)); float s=(m>r*0.9+thr)?(0.65+0.7*r2)*smoothstep(0.0,0.5,m):0.0;
	float dd=length(w-ppos.xz); s*=1.0-smoothstep(L*0.40,L*0.49,dd);
	if(flower) s*=step(0.62,vn(w*0.09+fc.xy*9.0));
	float a=r2*6.283; vec3 v=VERTEX*s; v.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v.xz; up=VERTEX.y;
	float k=v.y*v.y; float t=TIME*(1.4+gwind*1.6); float gust=vn(w*0.06-vec2(TIME*0.5*(0.4+gwind),0.0));
	v.x+=k*(sin(t+w.x*0.5+w.y*0.3)*0.5+gust*2.4)*(0.35+gwind*1.3); v.z+=k*cos(t*0.8+w.y*0.6)*0.4*(0.3+gwind);
	vec2 pd=w-ppos.xz; float p=1.0-smoothstep(0.2,1.0,length(pd)); v.xz+=normalize(pd+0.001)*p*v.y*0.9; v.y*=1.0-p*0.55;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w.x+v.x,hb(w)+v.y-0.02,w.y+v.z,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0);
	vec2 cp=w*0.018+vec2(TIME*0.012*(0.5+gwind),TIME*0.007); float cl=smoothstep(0.42,0.75,vn(cp)*0.65+vn(cp*2.3)*0.35);
	gc=g.rgb*mix(0.82,1.3,r)*(1.0-cl*0.38*gcloud)*(1.0+gust*0.18); if(r2>0.86) gc*=vec3(1.18,1.1,0.8);
}
void fragment(){ NORMAL=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz); vec3 c=gc*mix(0.58,1.02,clamp(up*2.4,0.0,1.0)); if(flower) c=mix(COLOR.rgb,c,0.1); ALBEDO=c*(1.0-0.25*gwet); ROUGHNESS=mix(0.9,0.5,gwet); SPECULAR=0.15; BACKLIGHT=c*0.22; }
