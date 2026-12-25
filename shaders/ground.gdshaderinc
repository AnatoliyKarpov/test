global uniform sampler2D hmap:filter_nearest,repeat_disable; global uniform sampler2D gmap:source_color,filter_linear_mipmap,repeat_disable;
global uniform sampler2D spl0:filter_linear,repeat_disable; global uniform sampler2D spl1:filter_linear,repeat_disable; global uniform sampler2D spl2:filter_linear,repeat_disable;
global uniform sampler2D bmap:filter_linear,repeat_disable,hint_default_black; global uniform sampler2D slmap:filter_linear,repeat_disable,hint_default_black; global uniform float gwind; global uniform float gwet; global uniform float gcloud;
float hs(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float hb(vec2 p){vec2 q=(p+1024.0)/2.0-0.5;ivec2 i=clamp(ivec2(floor(q)),ivec2(0),ivec2(1022));vec2 f=fract(q);return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y);}
global uniform sampler2D cmap:filter_linear,repeat_disable,hint_default_black; global uniform vec4 cmo;
vec2 cutm(vec2 w){ vec2 u=(w-cmo.xy)/max(cmo.z,1.0); return cmo.w>0.5&&u.x>0.0&&u.y>0.0&&u.x<1.0&&u.y<1.0?textureLod(cmap,u,0.0).rg:vec2(0.0); } // x: трава убрана, y: укрыто от дождя
float dug(vec2 w){ vec2 u=(w-cmo.xy)/max(cmo.z,1.0); if(cmo.w<0.5||u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0) return 0.0; vec3 t=textureLod(cmap,u,0.0).rgb; return min(t.r,t.b); } // вскопано
float mown(vec2 w){ vec2 u=(w-cmo.xy)/max(cmo.z,1.0); return cmo.w>0.5&&u.x>0.0&&u.y>0.0&&u.x<1.0&&u.y<1.0?textureLod(cmap,u,0.0).b:0.0; } // скошено
global uniform sampler2D seam:filter_linear,repeat_disable,hint_default_black; // где открытое море
float hsm(vec2 p){ // сглаженный рельеф: берег без прямых отрезков двухметровой сетки
	vec2 q=(p+1024.0)/2.0-0.5; vec2 i=floor(q),f=q-i; vec2 f2=f*f,f3=f2*f; vec2 w0=(1.0-f)*(1.0-f)*(1.0-f)/6.0,w1=(4.0-6.0*f2+3.0*f3)/6.0,w2=(1.0+3.0*f+3.0*f2-3.0*f3)/6.0,w3=f3/6.0; float s=0.0; ivec2 b=ivec2(i)-1; vec4 wx=vec4(w0.x,w1.x,w2.x,w3.x),wy=vec4(w0.y,w1.y,w2.y,w3.y);
	for(int y=0;y<4;y++) for(int x=0;x<4;x++) s+=texelFetch(hmap,clamp(b+ivec2(x,y),ivec2(0),ivec2(1023)),0).r*wx[x]*wy[y];
	return s; }
// накат: волна доходит до берега, взбегает на песок, стекает и оставляет мокрый след. x: толщина воды на песке, y: пена, z: мокрый след, w: фаза
vec4 swash(vec2 p,float h,float t){
	float sea=mix(0.16,1.0,textureLod(seam,(p+1024.0)/2048.0,0.0).r); float ed=(vn(p*0.55+3.0)-0.5)*0.07+(vn(p*1.9)-0.5)*0.035+(vn(p*5.7+t*0.15)-0.5)*0.012; h+=ed*mix(0.5,1.0,sea);
	float ph=t*(0.115+0.03*gwind)+vn(p*0.035)*1.6+vn(p*0.11+9.0)*0.35; float n=floor(ph),f=ph-n; float up=f<0.30?1.0-pow(1.0-f/0.30,2.2):pow(1.0-(f-0.30)/0.70,1.5);
	float big=(0.09+0.13*hs(vec2(n,3.7))+0.07*gwind)*sea; float L=-0.035+big*up; float e=L-h; float film=smoothstep(0.0,0.05,e);
	float lace=vn(p*3.1+vec2(t*0.10,-t*0.07))*0.55+vn(p*7.7-t*0.06)*0.30+vn(p*17.0)*0.15; float age=smoothstep(0.30,1.0,f);
	float fr=smoothstep(0.0,0.012,e)*smoothstep(mix(0.055,0.022,age),0.004,e)*mix(1.0,0.45,age); // кромка пены
	float net=smoothstep(mix(0.50,0.70,age),mix(0.60,0.80,age),lace)*smoothstep(0.0,0.02,e)*smoothstep(0.24,0.03,e)*mix(0.85,0.30,age);
	float left=smoothstep(0.012,0.0,abs(h-(big-0.035)))*smoothstep(0.30,0.36,f)*(1.0-age)*smoothstep(0.42,0.62,lace)*0.6; // пена, что осталась на песке
	float tr=smoothstep(0.03,-0.05,h-(big-0.035))*(f<0.30?0.0:1.0)*(1.0-0.55*age); float old=smoothstep(0.05,-0.08,h-0.20*sea);
	return vec4(film,clamp(max(fr*(0.45+0.75*lace),net)+left,0.0,1.0)*mix(0.16,1.0,sea),max(max(tr,old*0.60),film),ph); }
global uniform vec2 gpud; // x: сколько набралось луж, y: идёт ли дождь сейчас
float pudn(vec2 w){ vec2 q=w+(vec2(vn(w*0.47+3.1),vn(w*0.47+17.7))-0.5)*3.0+(vec2(vn(w*1.31+5.3),vn(w*1.31+11.9))-0.5)*0.9; vec2 a=vec2(q.x*0.80-q.y*0.60,q.x*0.60+q.y*0.80); return vn(a*0.27+7.3)*0.62+vn(vec2(a.x*0.36+a.y*0.93,a.y*0.36-a.x*0.93)*0.71+2.1)*0.32+vn(w*2.3)*0.06; } // форма луж: без прямых краёв
float pudd(vec2 w,float cover){ if(gpud.x<0.01) return 0.0; float n=pudn(w); float lim=0.90-0.33*gpud.x; if(n<lim) return 0.0;
	vec2 q=w+(vec2(vn(w*0.9+31.0),vn(w*0.9+57.0))-0.5)*2.4; vec2 sl=vec2(hb(q+vec2(2.0,0.0))-hb(q-vec2(2.0,0.0)),hb(q+vec2(0.0,2.0))-hb(q-vec2(0.0,2.0)))*0.25; n-=smoothstep(0.05,0.30,length(sl))*0.42+smoothstep(0.0,0.8,cover)*0.45; return smoothstep(lim,lim+0.11,n); } // то же самое считает Land.pud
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
