global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform sampler2D spl0:filter_linear,repeat_disable; global uniform sampler2D spl1:filter_linear,repeat_disable; global uniform sampler2D spl2:filter_linear,repeat_disable;
global uniform sampler2D bmap:filter_linear,repeat_disable,hint_default_black; global uniform float gwind; global uniform float gwet; global uniform float gcloud;
float hs(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=clamp(ivec2(floor(q)),ivec2(0),ivec2(1022));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
global uniform sampler2D cmap:filter_linear,repeat_disable,hint_default_black; global uniform vec4 cmo;
vec2 cutm(vec2 w){ vec2 u=(w-cmo.xy)/max(cmo.z,1.0); return cmo.w>0.5&&u.x>0.0&&u.y>0.0&&u.x<1.0&&u.y<1.0?textureLod(cmap,u,0.0).rg:vec2(0.0); } // x: трава убрана, y: укрыто от дождя
global uniform vec2 gpud; // x: сколько набралось луж, y: идёт ли дождь сейчас
float pudd(vec2 w,float cover){ if(gpud.x<0.01) return 0.0; float n=vn(w*0.31+7.3)*0.62+vn(w*0.83+2.1)*0.38; float lim=0.90-0.29*gpud.x; float v=smoothstep(lim,lim+0.10,n); if(v<=0.0) return 0.0;
	vec2 sl=vec2(hb(w+vec2(1.0,0.0))-hb(w-vec2(1.0,0.0)),hb(w+vec2(0.0,1.0))-hb(w-vec2(0.0,1.0)))*0.5; return v*(1.0-smoothstep(0.10,0.26,length(sl)))*(1.0-cover); } // то же самое считает Land.pud
float cloudsh(vec2 w,float t){vec2 cp=w*0.018+vec2(t*0.012*(0.5+gwind),t*0.007);return smoothstep(0.42,0.75,vn(cp)*0.65+vn(cp*2.3)*0.35);}
