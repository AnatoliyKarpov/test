global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform sampler2D spl0:filter_linear,repeat_disable; global uniform sampler2D spl1:filter_linear,repeat_disable; global uniform sampler2D spl2:filter_linear,repeat_disable;
global uniform sampler2D bmap:filter_linear,repeat_disable,hint_default_black; global uniform sampler2D slmap:filter_linear,repeat_disable,hint_default_black; global uniform float gwind; global uniform float gwet; global uniform float gcloud;
float hs(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=clamp(ivec2(floor(q)),ivec2(0),ivec2(1022));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
global uniform sampler2D cmap:filter_linear,repeat_disable,hint_default_black; global uniform vec4 cmo;
vec2 cutm(vec2 w){ vec2 u=(w-cmo.xy)/max(cmo.z,1.0); return cmo.w>0.5&&u.x>0.0&&u.y>0.0&&u.x<1.0&&u.y<1.0?textureLod(cmap,u,0.0).rg:vec2(0.0); } // x: трава убрана, y: укрыто от дождя
global uniform vec2 gpud; // x: сколько набралось луж, y: идёт ли дождь сейчас
float pudn(vec2 w){ vec2 q=w+(vec2(vn(w*0.47+3.1),vn(w*0.47+17.7))-0.5)*2.6; vec2 a=vec2(q.x*0.80-q.y*0.60,q.x*0.60+q.y*0.80); return vn(a*0.27+7.3)*0.60+vn(vec2(a.x*0.36+a.y*0.93,a.y*0.36-a.x*0.93)*0.71+2.1)*0.30+vn(w*2.3)*0.10; } // форма луж: без прямых краёв
float pudd(vec2 w,float cover){ if(gpud.x<0.01) return 0.0; float n=pudn(w); float lim=0.86-0.29*gpud.x; float v=smoothstep(lim,lim+0.10,n); if(v<=0.0) return 0.0;
	vec2 sl=vec2(hb(w+vec2(1.0,0.0))-hb(w-vec2(1.0,0.0)),hb(w+vec2(0.0,1.0))-hb(w-vec2(0.0,1.0)))*0.5; return v*(1.0-smoothstep(0.10,0.26,length(sl)))*(1.0-cover); } // то же самое считает Land.pud
float cloudsh(vec2 w,float t){vec2 cp=w*0.018+vec2(t*0.012*(0.5+gwind),t*0.007);return smoothstep(0.42,0.75,vn(cp)*0.65+vn(cp*2.3)*0.35);}

global uniform vec4 gsky; // x: ночь без туч, y: день, z: облачность, w: где луна по азимуту
vec3 skyrefl(vec3 R,float t,float day){ // что видно в воде: ночью звёзды и луна, днём облака
	vec2 p=R.xz/max(R.y,0.18); vec3 o=vec3(0.0);
	if(gsky.x>0.02){
		for(int i=0;i<2;i++){ float q=i==0?17.0:31.0; vec2 c=p*q+float(i)*7.3; vec2 f=floor(c); float h=hs(f+3.1); if(h>0.80){ vec2 d=fract(c)-vec2(0.25+0.5*hs(f+9.7),0.25+0.5*hs(f+1.3)); float tw=0.65+0.35*sin(t*(1.5+3.0*h)+h*60.0); o+=mix(vec3(0.70,0.82,1.0),vec3(1.0,0.90,0.74),hs(f+5.5))*smoothstep(0.13,0.0,length(d))*(h-0.78)*(i==0?9.0:5.0)*tw; } }
		vec3 M=normalize(vec3(sin(gsky.w)*0.72,0.70,-cos(gsky.w)*0.72)); float m=dot(normalize(R),M); o+=vec3(1.0,0.97,0.86)*(smoothstep(0.9981,0.9989,m)*1.7*(0.82+0.18*vn(p*30.0))+pow(max(m,0.0),260.0)*0.26+pow(max(m,0.0),24.0)*0.05);
		o*=gsky.x; }
	if(day>0.02&&gsky.y>0.05){ vec2 c=p*1.6+vec2(t*0.012,t*0.006); float b=smoothstep(0.42,0.80,vn(c)*0.6+vn(c*2.3)*0.28+vn(c*5.1)*0.12); o+=vec3(1.0,0.97,0.93)*b*gsky.y*(1.0-0.7*gsky.z)*day; }
	return o; }
