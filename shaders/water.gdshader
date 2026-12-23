shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform float gwind; global uniform float gwet;
uniform vec3 deep:source_color=vec3(0.03,0.13,0.19); uniform vec3 shal:source_color=vec3(0.16,0.42,0.44); uniform float murk=0.0; uniform float ice=0.0;
varying vec3 wp;
float hs(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=clamp(ivec2(floor(q)),ivec2(0),ivec2(1022));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float wv(vec2 p){float t=TIME*0.5; return vn(p*0.7+vec2(t,t*0.6))*0.6+vn(p*1.9-vec2(t*0.9,t*0.5))*0.3+vn(p*4.3+vec2(t*1.1,-t))*0.15;}
void fragment(){
	float d=-hb(wp.xz)+0.0; float k=clamp(d/2.6,0.0,1.0); float e=0.12; float a=wv(wp.xz),b=wv(wp.xz+vec2(e,0)),c=wv(wp.xz+vec2(0,e));
	vec3 n=normalize(vec3((a-b)*(1.4+gwind*1.6),1.0,(a-c)*(1.4+gwind*1.6))); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	vec3 col=mix(shal,deep,k); col=mix(col,vec3(0.09,0.11,0.05),murk*0.85); float wl=sin(d*7.0-TIME*1.5+vn(wp.xz*0.8)*5.0)*0.5+0.5;
	float foam=smoothstep(0.42,0.0,d)*smoothstep(0.45,0.8,wl*0.55+vn(wp.xz*3.5+TIME*0.2)*0.6)*(1.0-murk*0.7); foam+=smoothstep(0.80,0.9,a)*0.22*gwind*k; 
	col=mix(col,vec3(0.86,0.93,0.94),foam); float al=mix(mix(0.42,0.93,k),0.9,murk*0.7); al=mix(al,1.0,foam*0.8); al*=smoothstep(0.0,0.1,d);
	if(gwet>0.2){ vec2 q=wp.xz*1.7; vec2 i=floor(q); vec2 f=fract(q)-0.5; float ph=fract(TIME*0.9+hs(i)); float rr=abs(length(f)-ph*0.5); col+=vec3(0.25)*smoothstep(0.05,0.0,rr)*(1.0-ph)*gwet; }
	ALBEDO=col; ALPHA=al; ROUGHNESS=0.08+foam*0.6; SPECULAR=0.6; METALLIC=0.0;
}
