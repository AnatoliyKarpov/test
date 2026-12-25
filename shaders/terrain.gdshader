shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/rip.gdshaderinc"
global uniform sampler2DArray grA:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform sampler2DArray grN:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 wp; varying vec3 gn; global uniform sampler2D ntex:filter_linear,repeat_enable;
float nt(vec2 p){ return textureLod(ntex,p/64.0,0.0).r; }
float hum(vec2 p){ return nt(p*0.85)*0.60+nt(p*2.2+9.0)*0.30+nt(p*5.3+4.0)*0.10; } // кочки
const float TS[10]=float[](0.42,0.30,0.30,0.30,0.22,0.15,0.17,0.17,0.24,0.13);
const float TB[10]=float[](0.55,1.0,1.0,1.3,1.0,1.7,1.0,1.5,1.2,0.5);
const float TT[10]=float[](0.75,0.68,0.30,0.42,0.75,0.45,0.95,0.55,0.6,0.35); // сколько цвета берём с карты
const vec3 TM[10]=vec3[](vec3(0.046,0.084,0.028),vec3(0.063,0.076,0.015),vec3(0.156,0.069,0.034),vec3(0.294,0.205,0.148),vec3(0.277,0.226,0.151),vec3(0.212,0.218,0.224),vec3(0.194,0.213,0.231),vec3(0.213,0.222,0.23),vec3(0.296,0.24,0.176),vec3(0.167,0.221,0.268));
const vec3 TC[10]=vec3[](vec3(0.115,0.17,0.04),vec3(0.10,0.135,0.045),vec3(0.115,0.078,0.043),vec3(0.20,0.155,0.10),vec3(0.46,0.385,0.245),vec3(0.17,0.17,0.17),vec3(0.70,0.77,0.85),vec3(0.115,0.098,0.092),vec3(0.085,0.075,0.045),vec3(0.24,0.40,0.50));
float hh(vec2 p){return texelFetch(hmap,clamp(ivec2(floor((p+1024.0)/2.0)),ivec2(0),ivec2(1023)),0).r;}
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float h=hh(w.xz); VERTEX.y=h;
	NORMAL=normalize(vec3(hh(w.xz-vec2(2,0))-hh(w.xz+vec2(2,0)),4.0,hh(w.xz-vec2(0,2))-hh(w.xz+vec2(0,2)))); gn=NORMAL; wp=vec3(w.x,h,w.z);
}
float caus(vec2 p){float t=TIME*0.45; vec2 q=p+vec2(vn(p*0.7+t),vn(p*0.7-t+9.0))*1.3; float a=abs(vn(q*1.5+t)-0.5),b=abs(vn(q*1.5-t+4.0)-0.5); return pow(1.0-min(1.0,(a+b)*3.2),3.0);}
void fragment(){
	vec3 GN=normalize(gn); vec3 FN=normalize(cross(dFdy(wp),dFdx(wp))); float fy=abs(FN.y); float side=1.0-smoothstep(0.70,0.88,mix(GN.y,fy,0.35)); float ps=1.0-smoothstep(0.52,0.76,fy+(vn(wp.xz*2.3+wp.y*1.7)-0.5)*0.12); // отвес: материал кладём сбоку, а не сверху
	vec3 wn3=wp; vec2 uv=(wp.xz+1024.0)/2048.0; uv-=GN.xz*side*0.0006; vec2 sj=wp.xz+vec2(wp.y*1.3,wp.y*0.9)*side; vec2 j=(vec2(vn(sj*0.8),vn(sj.yx*0.8+7.0))-0.5)*0.0013+(vec2(vn(sj*3.1),vn(sj.yx*3.1+5.0))-0.5)*0.0005; vec4 g=texture(gmap,uv+j*0.6);
	vec4 a0=texture(spl0,uv+j),a1=texture(spl1,uv+j),a2=texture(spl2,uv+j);
	float w[10]=float[](a0.r,a0.g,a0.b,a0.a,a1.r,a1.g,a1.b,a1.a,a2.r,a2.g);
	float ice_=w[9]; float mv_=0.0; for(int i=0;i<10;i++){ if(i==5||i==9||i==6) continue; mv_+=w[i]*side; w[i]*=1.0-side; } mv_+=w[6]*side*0.75; w[6]*=1.0-side*0.75; w[5]+=mv_;
	vec3 N=normalize(gn); vec2 p=sj; vec3 an=abs(normalize(mix(N,FN,0.9*ps))); float bx=an.x/(an.x+an.z+1e-4); bx=smoothstep(0.35,0.65,bx+(vn(sj*1.7)-0.5)*0.3); p=wp.xz; vec2 dx=dFdx(p),dy=dFdy(p); float mac=vn(sj*0.11)*0.6+vn(sj*0.37)*0.4;
	vec2 ga=vec2(dFdx(wp.z),dFdx(wp.y)*1.15),gb=vec2(dFdy(wp.z),dFdy(wp.y)*1.15),gc=vec2(dFdx(wp.x),dFdx(wp.y)*1.15),gd=vec2(dFdy(wp.x),dFdy(wp.y)*1.15);
	vec4 S[10]; vec3 T[10]; float top=0.0;
	vec3 TV=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz); vec2 pv=TV.xz/max(TV.y,0.35)*(1.0-ps)*smoothstep(26.0,12.0,-VERTEX.z); float ri=nt(p*0.55)*9.0; float ii=floor(ri); float rf=smoothstep(0.25,0.75,fract(ri)); vec2 oa=sin(vec2(3.0,7.0)*ii)*3.7,ob=sin(vec2(3.0,7.0)*(ii+1.0))*3.7; // каждому клочку земли свой кусок снимка: повторов не видно
	for(int i=0;i<10;i++){ if(w[i]<0.05){w[i]=0.0;continue;}
		float s=TS[i]; vec2 q=p; vec2 qx=dx,qy=dy;
		bool rk=(i==5||i==9||i==6); float pk=rk?ps:0.0;
		if(i<4||i==8){ vec2 qs=q*s; vec2 sx=qx*s,sy=qy*s; float h0=textureGrad(grN,vec3(qs+(rf<0.5?oa:ob),float(i)),sx,sy).b; qs+=pv*(h0-0.55)*0.10*s; float h1=textureGrad(grN,vec3(qs+(rf<0.5?oa:ob),float(i)),sx,sy).b; qs+=pv*(h1-h0)*0.05*s;
			vec3 A=vec3(qs+oa,float(i)),B=vec3(qs+ob,float(i)); if(rf<0.02){ S[i]=textureGrad(grA,A,sx,sy); T[i]=textureGrad(grN,A,sx,sy).rgb; } else if(rf>0.98){ S[i]=textureGrad(grA,B,sx,sy); T[i]=textureGrad(grN,B,sx,sy).rgb; } else { vec3 ta=textureGrad(grN,A,sx,sy).rgb,tb=textureGrad(grN,B,sx,sy).rgb; float k=clamp((rf-0.5)*2.0+0.5+(tb.b-ta.b)*0.9,0.0,1.0); S[i]=mix(textureGrad(grA,A,sx,sy),textureGrad(grA,B,sx,sy),k); T[i]=mix(ta,tb,k); }
			w[i]=w[i]*(0.35+T[i].b)+w[i]*w[i]*0.4; top=max(top,w[i]); continue; }
		if(pk<0.98){ S[i]=textureGrad(grA,vec3(q*s,float(i)),qx*s,qy*s); T[i]=textureGrad(grN,vec3(q*s,float(i)),qx*s,qy*s).rgb;
			if(pk<0.5){ vec2 q2=mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*q*0.29; vec3 far=textureGrad(grA,vec3(q2*s,float(i)),qx*0.29*s,qy*0.29*s).rgb; S[i].rgb=mix(S[i].rgb,far,0.38*(1.0-2.0*pk)); } }
		if(pk>0.02){ // камень, лёд и снег на стенах: боковая проекция, две сразу только на стыке
			vec4 SA=vec4(0.0); vec3 TA=vec3(0.0);
			if(bx>0.03){ vec3 a1_=vec3(vec2(wp.z,wp.y*1.15)*s,float(i)); SA+=textureGrad(grA,a1_,ga*s,gb*s)*bx; TA+=textureGrad(grN,a1_,ga*s,gb*s).rgb*bx; }
			if(bx<0.97){ vec3 b1_=vec3(vec2(wp.x,wp.y*1.15)*s,float(i)); SA+=textureGrad(grA,b1_,gc*s,gd*s)*(1.0-bx); TA+=textureGrad(grN,b1_,gc*s,gd*s).rgb*(1.0-bx); }
			float nb=(bx>0.03?bx:0.0)+(bx<0.97?1.0-bx:0.0); SA/=nb; TA/=nb;
			if(pk<0.98){ S[i]=mix(S[i],SA,pk); T[i]=mix(T[i],TA,pk); } else { S[i]=SA; T[i]=TA; } }
		w[i]=w[i]*(0.35+T[i].b)+w[i]*w[i]*0.4; top=max(top,w[i]); }
	vec3 col=vec3(0.0); float rough=0.0; vec2 bn=vec2(0.0); float hgt=0.0; float sum=0.0; float grassy=0.0;
	for(int i=0;i<10;i++){ if(w[i]<=0.0) continue; float k=max(0.0,w[i]-top+0.16); if(k<=0.0) continue;
		vec3 d=S[i].rgb/TM[i]; d=mix(vec3(1.0),d,i==6?0.5:(i==0?0.80:i<4?0.85:1.0)); vec3 c=mix(TC[i],g.rgb*(i==6?1.0:0.92),TT[i])*d;
		col+=c*k; rough+=S[i].a*k; bn+=(T[i].rg*2.0-1.0)*TB[i]*k; hgt+=T[i].b*k; sum+=k; if(i<2) grassy+=k; }
	col/=sum; rough/=sum; bn/=sum; hgt/=sum; grassy/=sum; float sn=w[6]>0.0?max(0.0,w[6]-top+0.16)/sum:0.0; float ic=w[9]>0.0?max(0.0,w[9]-top+0.16)/sum:0.0;
	rough=mix(clamp(rough+0.25,0.0,1.0),0.92,grassy); rough=mix(rough,0.16+0.25*(1.0-hgt),ic);
	{ float soft=clamp(grassy+0.45*(1.0-sn-ic),0.0,1.0)*(1.0-side); float e=0.16; float m0=hum(p); vec2 hg=vec2(hum(p+vec2(e,0.0))-m0,hum(p+vec2(0.0,e))-m0)/e; bn+=vec2(hg.x,-hg.y)*0.62*soft*vec2(1.0,1.0); col*=mix(1.0,0.66+0.68*smoothstep(0.22,0.78,m0),soft); }
	{ float dg=dug(p+(vec2(nt(p*2.3),nt(p*2.3+17.0))-0.5)*0.55); if(dg>0.02){ float a=nt(p*6.5+3.0)*0.55+nt(p*15.0)*0.30+nt(p*33.0+5.0)*0.15; float e=0.05; vec2 q=vec2(nt((p+vec2(e,0.0))*6.5+3.0)-nt(p*6.5+3.0),nt((p+vec2(0.0,e))*6.5+3.0)-nt(p*6.5+3.0))/e; float k=smoothstep(0.25,0.55,dg+(a-0.5)*0.45); col=mix(col,vec3(0.105,0.066,0.038)*(0.35+1.35*smoothstep(0.25,0.75,a)),k); bn=mix(bn,vec2(q.x,-q.y)*0.16,k); rough=mix(rough,0.93,k); grassy*=1.0-k; } }
	col*=0.80+0.40*mac; col*=0.62+0.60*hgt;
	vec4 sw=vec4(0.0); if(wp.y<0.62&&wp.y>-0.9) sw=swash(p,hsm(p),TIME); float shore=max(smoothstep(0.30,0.02,wp.y)*0.55,sw.z); float cov=cutm(p).y; float wet=max(gwet*(1.0-sn)*(1.0-0.85*cov),shore*(1.0-sn*0.6)); float pd=pudd(p,cov)*(1.0-sn);
	float pud=max(gwet*(1.0-sn)*(1.0-cov)*(1.0-grassy*0.6)*smoothstep(0.50,0.36,hgt*0.55+mac*0.45),0.0)*step(0.85,N.y); pud=max(pud*0.7,pd); wet=max(wet,smoothstep(0.0,0.35,pd));
	col*=1.0-0.45*wet; rough=mix(rough,rough*0.55,wet); col=mix(col,col*0.42+vec3(0.010,0.018,0.026),pud); rough=mix(rough,0.035,pud); bn*=1.0-0.92*pd;
	if(gpud.y>0.03&&pd<0.5&&sw.x<0.5){ vec2 q=p*7.5; vec2 i=floor(q); float tt=TIME*3.2+hs(i)*7.0; float sd=hs(i+floor(tt)*1.7); vec2 c=vec2(hs(i+floor(tt)),hs(i.yx+floor(tt)*2.3))*0.6+0.2; float a=fract(tt); float l=length(fract(q)-c); float hit=step(1.0-gpud.y*0.20*(1.0-cov),sd)*smoothstep(0.05,0.0,abs(l-0.03-a*0.16))*pow(1.0-a,2.0); col+=(col*0.9+vec3(0.012))*hit*(1.0-grassy*0.7); rough=mix(rough,0.25,hit*0.5); } // капля оставляет крошечный мокрый след
	if(pd>0.03){ vec3 rg=ripg(p); float pw=smoothstep(0.10,0.55,pd); bn+=clamp(rg.xy*17.0,vec2(-0.7),vec2(0.7))*pw; float li=dot(rg.xy,vec2(-0.55,-0.83)); col*=1.0+clamp(li*7.0,-0.25,0.45)*pw; rough=mix(rough,0.06,pw); } // рябь считает ripple.gdshader
	if(sw.x>0.0){ // волна на песке: тонкая прозрачная плёнка и кружево пены
		float th=sw.x*(1.0-smoothstep(0.0,0.6,sn)); col=mix(col,col*vec3(0.62,0.80,0.82)+vec3(0.004,0.022,0.026),th*0.75); rough=mix(rough,0.06,th); bn=mix(bn,vec2(vn(p*3.0+TIME*0.6)-0.5,vn(p*3.0-TIME*0.6+7.0)-0.5)*0.35,th); }
	float fo=sw.y*(wp.y>-0.05?1.0:0.0); col=mix(col,vec3(0.60,0.67,0.68),fo*0.88); rough=mix(rough,0.75,fo);
	if(wp.y<0.0) col+=vec3(0.55,0.75,0.65)*caus(p)*smoothstep(0.0,-0.35,wp.y)*smoothstep(-3.0,-0.4,wp.y)*0.22;
	float bu=texture(bmap,uv).r; if(bu>0.01){ float bk=smoothstep(0.12,0.62,bu+(vn(p*1.9)-0.5)*0.5)*(1.0-wet*0.2); col=mix(col,vec3(0.016,0.014,0.013)*(0.7+0.9*vn(p*5.0))+col*0.05,bk*0.92); rough=mix(rough,0.95,bk); }
	if(p.x>778.0&&abs(p.y)>778.0){ float dk=1.0-smoothstep(3.4,6.4,wp.y+(vn(wp.xz*0.9+wp.y*0.7)-0.5)*1.6); dk*=dk; col*=mix(0.0,1.0,dk); rough=mix(1.0,rough,dk); } // над стенами пещеры только тьма
	col*=1.0-cloudsh(p,TIME)*0.38*gcloud;
	vec3 wn=normalize(vec3(N.x-bn.x*0.9,N.y,N.z+bn.y*0.9*-1.0)); NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	ALBEDO=col; ROUGHNESS=rough; SPECULAR=mix(0.35,0.6,max(max(pud,ic),sw.x*0.8)); AO=mix(1.0,0.55+0.45*hgt,0.7); AO_LIGHT_AFFECT=0.25;
	if(pd>0.25){ vec3 VW=(INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz; vec3 RR=reflect(-VW,normalize(vec3(-bn.x*0.5,1.0,-bn.y*0.5))); EMISSION+=skyrefl(RR,TIME,0.10)*smoothstep(0.35,0.8,pd)*0.45; }
	if(sn>0.4){ float e=hs(floor(p*22.0)); if(e>0.992) EMISSION=vec3(0.55,0.6,0.7)*pow(fract(e*577.0+dot(CAMERA_POSITION_WORLD.xz,vec2(0.13,0.17))+TIME*0.05),6.0); }
}
