global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform sampler2D spl0:filter_linear,repeat_disable; global uniform sampler2D spl1:filter_linear,repeat_disable; global uniform sampler2D spl2:filter_linear,repeat_disable;
global uniform sampler2D bmap:filter_linear,repeat_disable,hint_default_black; global uniform float gwind; global uniform float gwet; global uniform float gcloud;
float hs(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=clamp(ivec2(floor(q)),ivec2(0),ivec2(1022));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
float cloudsh(vec2 w,float t){vec2 cp=w*0.018+vec2(t*0.012*(0.5+gwind),t*0.007);return smoothstep(0.42,0.75,vn(cp)*0.65+vn(cp*2.3)*0.35);}
