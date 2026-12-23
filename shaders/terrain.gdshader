shader_type spatial;
render_mode diffuse_burley;
global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform float gwet; global uniform float gcloud; global uniform float gwind;
varying vec3 wp;
float hs(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hh(vec2 p){return texelFetch(hmap,clamp(ivec2(floor((p+1024.0)/2.0)),ivec2(0),ivec2(1023)),0).r;}
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float h=hh(w.xz); VERTEX.y=h;
	NORMAL=normalize(vec3(hh(w.xz-vec2(2,0))-hh(w.xz+vec2(2,0)),4.0,hh(w.xz-vec2(0,2))-hh(w.xz+vec2(0,2)))); wp=vec3(w.x,h,w.z);
}
void fragment(){
	vec2 uv=(wp.xz+1024.0)/2048.0; vec2 j=vec2(vn(wp.xz*0.9),vn(wp.zx*0.9+7.0))-0.5; vec4 g=texture(gmap,uv+j*0.0011);
	float a=vn(wp.xz*2.3),b=vn(wp.xz*7.0),c=vn(wp.xz*0.35),e=hs(floor(wp.xz*14.0));
	float n=a*0.4+b*0.35+c*0.25; vec3 col=g.rgb*(0.64+0.54*n); col*=mix(1.0,0.8+0.3*e,0.35);
	float lum=dot(g.rgb,vec3(0.33)); float sn=smoothstep(0.55,0.8,lum)*step(abs(g.r-g.b),0.2); // снег искрится
	float wetl=smoothstep(0.55,0.05,wp.y); float wet=max(gwet*(1.0-sn),wetl*(1.0-sn*0.6));
	float pud=gwet*smoothstep(0.62,0.72,c*0.6+a*0.4)*(1.0-sn);
	col*=1.0-0.42*wet; ROUGHNESS=mix(mix(0.95,0.5,wet),0.08,pud); SPECULAR=0.3+0.4*pud; col=mix(col,col*0.6+vec3(0.02,0.03,0.04),pud);
	vec2 cp=wp.xz*0.018+vec2(TIME*0.012*(0.5+gwind),TIME*0.007); float cl=smoothstep(0.42,0.75,vn(cp)*0.65+vn(cp*2.3)*0.35); col*=1.0-cl*0.38*gcloud;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(vec3(vn(wp.xz*3.0+0.3)-vn(wp.xz*3.0-0.3),0.0,vn(wp.zx*3.0+0.3)-vn(wp.zx*3.0-0.3))*0.55*(1.0-pud),0.0)).xyz);
	if(sn>0.5 && e>0.985) EMISSION=vec3(0.35)*fract(e*77.0+TIME*0.4);
	ALBEDO=col;
}
