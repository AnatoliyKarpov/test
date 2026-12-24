shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ground.gdshaderinc"
global uniform sampler2DArray grA:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform sampler2DArray grN:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 wp; varying vec3 gn;
const float TS[10]=float[](0.42,0.30,0.30,0.30,0.22,0.15,0.17,0.17,0.24,0.13);
const float TB[10]=float[](0.55,1.0,1.0,1.3,1.0,1.7,1.0,1.5,1.2,0.5);
const float TT[10]=float[](0.75,0.72,0.55,0.6,0.75,0.45,0.95,0.55,0.6,0.35); // сколько цвета берём с карты
const vec3 TM[10]=vec3[](vec3(0.29,0.357,0.101),vec3(0.298,0.281,0.125),vec3(0.31,0.228,0.144),vec3(0.277,0.225,0.161),vec3(0.277,0.226,0.151),vec3(0.212,0.218,0.224),vec3(0.194,0.213,0.231),vec3(0.213,0.222,0.23),vec3(0.296,0.24,0.176),vec3(0.167,0.221,0.268));
const vec3 TC[10]=vec3[](vec3(0.115,0.17,0.04),vec3(0.10,0.135,0.045),vec3(0.115,0.078,0.043),vec3(0.20,0.155,0.10),vec3(0.52,0.44,0.28),vec3(0.17,0.17,0.17),vec3(0.70,0.77,0.85),vec3(0.115,0.098,0.092),vec3(0.085,0.075,0.045),vec3(0.24,0.40,0.50));
float hh(vec2 p){return texelFetch(hmap,clamp(ivec2(floor((p+1024.0)/2.0)),ivec2(0),ivec2(1023)),0).r;}
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float h=hh(w.xz); VERTEX.y=h;
	NORMAL=normalize(vec3(hh(w.xz-vec2(2,0))-hh(w.xz+vec2(2,0)),4.0,hh(w.xz-vec2(0,2))-hh(w.xz+vec2(0,2)))); gn=NORMAL; wp=vec3(w.x,h,w.z);
}
float caus(vec2 p){float t=TIME*0.45; vec2 q=p+vec2(vn(p*0.7+t),vn(p*0.7-t+9.0))*1.3; float a=abs(vn(q*1.5+t)-0.5),b=abs(vn(q*1.5-t+4.0)-0.5); return pow(1.0-min(1.0,(a+b)*3.2),3.0);}
void fragment(){
	vec2 uv=(wp.xz+1024.0)/2048.0; vec2 j=(vec2(vn(wp.xz*0.8),vn(wp.zx*0.8+7.0))-0.5)*0.0013+(vec2(vn(wp.xz*3.1),vn(wp.zx*3.1+5.0))-0.5)*0.0005; vec4 g=texture(gmap,uv+j*0.6);
	vec4 a0=texture(spl0,uv+j),a1=texture(spl1,uv+j),a2=texture(spl2,uv+j);
	float w[10]=float[](a0.r,a0.g,a0.b,a0.a,a1.r,a1.g,a1.b,a1.a,a2.r,a2.g);
	vec3 N=normalize(gn); vec2 p=wp.xz; vec2 dx=dFdx(p),dy=dFdy(p); float mac=vn(p*0.11)*0.6+vn(p*0.37)*0.4;
	vec4 S[10]; vec3 T[10]; float top=0.0;
	for(int i=0;i<10;i++){ if(w[i]<0.02){w[i]=0.0;continue;}
		float s=TS[i]; vec2 q=p; vec2 qx=dx,qy=dy; if(i==5){ vec3 an=abs(N); if(an.y<0.80){ if(an.x>an.z){q=vec2(wp.z,wp.y*1.6);}else{q=vec2(wp.x,wp.y*1.6);} qx=dFdx(q);qy=dFdy(q);} }
		S[i]=textureGrad(grA,vec3(q*s,float(i)),qx*s,qy*s); T[i]=textureGrad(grN,vec3(q*s,float(i)),qx*s,qy*s).rgb;
		vec2 q2=mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*q*0.29; vec3 far=textureGrad(grA,vec3(q2*s,float(i)),qx*0.29*s,qy*0.29*s).rgb; S[i].rgb=mix(S[i].rgb,far,0.38);
		w[i]=w[i]*(0.35+T[i].b)+w[i]*w[i]*0.4; top=max(top,w[i]); }
	vec3 col=vec3(0.0); float rough=0.0; vec2 bn=vec2(0.0); float hgt=0.0; float sum=0.0; float grassy=0.0;
	for(int i=0;i<10;i++){ if(w[i]<=0.0) continue; float k=max(0.0,w[i]-top+0.16); if(k<=0.0) continue;
		vec3 d=S[i].rgb/TM[i]; d=mix(vec3(1.0),d,i==6?0.5:(i==0?0.75:1.0)); vec3 c=mix(TC[i],g.rgb*(i==6?1.0:0.92),TT[i])*d;
		col+=c*k; rough+=S[i].a*k; bn+=(T[i].rg*2.0-1.0)*TB[i]*k; hgt+=T[i].b*k; sum+=k; if(i<2) grassy+=k; }
	col/=sum; rough/=sum; bn/=sum; hgt/=sum; grassy/=sum; float sn=w[6]>0.0?max(0.0,w[6]-top+0.16)/sum:0.0; float ic=w[9]>0.0?max(0.0,w[9]-top+0.16)/sum:0.0;
	rough=mix(clamp(rough+0.25,0.0,1.0),0.92,grassy); rough=mix(rough,0.16+0.25*(1.0-hgt),ic);
	col*=0.80+0.40*mac; col*=0.72+0.42*hgt;
	float shore=smoothstep(0.5,0.02,wp.y); float wet=max(gwet*(1.0-sn),shore*(1.0-sn*0.6));
	float pud=max(gwet*(1.0-sn)*(1.0-grassy*0.6)*smoothstep(0.50,0.36,hgt*0.55+mac*0.45),0.0)*step(0.85,N.y);
	col*=1.0-0.45*wet; rough=mix(rough,rough*0.55,wet); col=mix(col,col*0.55+vec3(0.012,0.02,0.028),pud); rough=mix(rough,0.04,pud);
	if(pud>0.05){ vec2 q=p*1.7; vec2 i=floor(q); vec2 f=fract(q)-0.5; float ph=fract(TIME*0.9+hs(i)); bn=mix(bn,normalize(f+0.001)*smoothstep(0.06,0.0,abs(length(f)-ph*0.5))*(1.0-ph)*0.8,pud); }
	if(wp.y<0.0) col+=vec3(0.55,0.75,0.65)*caus(p)*smoothstep(0.0,-0.35,wp.y)*smoothstep(-3.0,-0.4,wp.y)*0.22;
	col*=1.0-cloudsh(p,TIME)*0.38*gcloud;
	vec3 wn=normalize(vec3(N.x-bn.x*0.9,N.y,N.z+bn.y*0.9*-1.0)); NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	ALBEDO=col; ROUGHNESS=rough; SPECULAR=mix(0.35,0.6,max(pud,ic)); AO=mix(1.0,0.55+0.45*hgt,0.7); AO_LIGHT_AFFECT=0.25;
	if(sn>0.4){ float e=hs(floor(p*22.0)); if(e>0.992) EMISSION=vec3(0.55,0.6,0.7)*pow(fract(e*577.0+dot(CAMERA_POSITION_WORLD.xz,vec2(0.13,0.17))+TIME*0.05),6.0); }
}
