shader_type spatial;
// Предупреждение на земле: ложится на рельеф, у каждого хранителя своя природа следа
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://shaders/ground.gdshaderinc"
varying vec2 lp; varying vec3 wp;
// сетка ложится на рельеф и чуть выдвинута к камере: трава её не прячет, а герой и камни стоят поверх
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; w.y=max(hb(w.xz),0.0)+.06; lp=VERTEX.xz; wp=w; vec3 v=(VIEW_MATRIX*vec4(w,1.0)).xyz; VERTEX=v*(1.0-.85/length(v)); NORMAL=vec3(0.0,1.0,0.0); }
uniform int shape=1; uniform int style=0; uniform float prog=0.0; uniform float rad=3.0; uniform float arg=3.2; uniform float inner=0.0; uniform float fade=1.0; uniform float seed=0.0; uniform float quiet=0.0;
float mkh1(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
vec2 mkh2(vec2 v){return fract(sin(vec2(dot(v,vec2(127.1,311.7)),dot(v,vec2(269.5,183.3))))*43758.5453);}
float mkvn(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);return mix(mix(mkh1(i),mkh1(i+vec2(1,0)),f.x),mix(mkh1(i+vec2(0,1)),mkh1(i+vec2(1,1)),f.x),f.y);}
float mkfb(vec2 v){return mkvn(v)*.55+mkvn(v*2.1+7.0)*.3+mkvn(v*4.3+3.0)*.15;}
float crk(vec2 v){ // расстояние до края ячейки: трещины
	vec2 i=floor(v),f=fract(v);float a=8.0,b=8.0;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(float(x),float(y));float d=length(g+mkh2(i+g)-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
void fragment(){
	float p=prog,r=rad; vec2 q=lp;float e,k,rr=length(q);vec2 s=wp.xz+seed; // e: сколько метров до границы, k: доля пути от хозяина
	if(shape==2){q.y+=r*.5;e=min(arg-abs(q.x),min(q.y,r-q.y));k=q.y/r;}
	else if(shape==3){e=min(r-rr,rr-inner);k=(rr-inner)/(r-inner);}
	else{e=r-rr;k=rr/r;if(shape==0){float an=abs(atan(q.x,q.y));float da=(arg-an)*rr;if(quiet>.5)da=-da;e=min(e,an>arg+1.57&&quiet<.5?-1.0:da);}}
	e+=(mkfb(s*1.3)-.5)*.35;if(e<0.0)discard;
	float on=smoothstep(k-.10,k+.02,p*1.08),ew=shape==2?min(.22,arg*.28):.22,ed=smoothstep(ew,ew*.25,e),hot=smoothstep(.80,1.0,p),t=TIME;vec3 c=vec3(0.0);float a=0.0;
	if(style==0){vec2 sj=s+vec2(mkfb(s*1.9),mkfb(s*1.9+11.0))*1.1;float wd=.02+.10*mkfb(s*.9+5.0)*p;float cr=smoothstep(wd,.0,crk(sj*.62));float c2=smoothstep(.035,.0,crk(sj*1.9))*step(.42,mkfb(s*1.1));a=on*(.30+.65*max(cr,c2*.5))+ed*.55+.10;c=mix(vec3(.10,.07,.045),vec3(1.0,.50,.16)*(1.0+1.4*hot),cr*on*(.35+.65*p)+ed*.5);}
	else if(style==1){float an=atan(q.x,q.y);float wv=an*2.6+sin(rr*1.7+seed)*.55+mkfb(s)*1.6;float rt=smoothstep(.16,.02,abs(fract(wv)-.5)*rr*.36);a=on*(.26+.70*rt)+ed*.45+.10;c=mix(vec3(.05,.055,.03),vec3(.46,.62,.18)*(1.0+hot),ed*.6+rt*on*.35);}
	else if(style==2){float so=smoothstep(0.0,shape==2?arg*.8:r*.55,e);a=so*(.30+.52*p)+ed*.18;c=mix(vec3(.01,.012,.02),vec3(.9,.45,.12),ed*.35*hot);}
	else if(style==3){float cr=smoothstep(.07,.0,crk(s*1.6));float fz=mkfb(s*3.0);float rim=smoothstep(.62,.30,e)*(1.0-ed);a=on*(.40+.22*fz+.3*cr)+ed*.65+rim*.35+.20;c=mix(vec3(.035,.17,.40),vec3(.72,.95,1.0)*(1.0+.8*hot),clamp(cr*.8+ed*.9,0.0,1.0));}
	else if(style==4){float an=sin(rr*5.0-t*7.0+mkfb(s*1.2)*5.0);float fo=smoothstep(.72,.98,an)*mkfb(s*5.0+t);a=on*(.38+.6*fo)+ed*.6+.12;c=mix(vec3(.04,.12,.13),vec3(.78,.95,.92),clamp(fo*1.6+ed*.7,0.0,1.0));}
	else if(style==5){float an=fract(rr*.55-t*2.4);float wv=smoothstep(.72,.95,an)*smoothstep(1.0,.95,an);a=on*(.10+.55*wv)+ed*.45+.08;c=vec3(1.0,.68,.26)*(.9+.9*wv+hot);}
	else if(style==6){float b=mkfb(s*1.1+vec2(t*.15,-t*.1));a=on*(.55+.35*b)+ed*.5+.16;c=mix(vec3(.012,.015,.03),vec3(.62,.86,1.0)*(1.0+hot),smoothstep(.60,.72,b)*.35*on+ed*.8);}
	else if(style==7){float g=smoothstep(.05,.0,min(abs(fract(s.x*.9)-.5),abs(fract(s.y*.9)-.5)));a=on*(.14+.45*g)+ed*.7+.06;c=vec3(.25,1.0,.90)*(1.0+hot);}
	else if(style==8){float an=mkfb(vec2(k*2.0-t*1.8,(shape==2?q.x:atan(q.x,q.y)*3.0)*3.0));a=on*(.05+.42*smoothstep(.52,.75,an))+ed*.22+.03;c=vec3(.82,.84,.80);}
	else{float b=mkfb(s*1.8+t*.3);float bu=smoothstep(.10,.0,abs(length(fract(s*1.4+floor(t*2.0)*.37)-.5)-.22));a=on*(.40+.30*b+.3*bu)+ed*.45+.12;c=mix(vec3(.16,.24,.05),vec3(.62,.86,.22),b*.8+bu*.5+ed*.4);}
	ALBEDO=c;ALPHA=clamp(a,0.0,.94)*fade;
}
