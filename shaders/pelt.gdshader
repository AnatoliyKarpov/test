shader_type spatial;
render_mode cull_back, diffuse_burley, depth_draw_opaque;
// шерсть слоями: один и тот же меш рисуется несколько раз, каждый слой чуть дальше от кожи и сдвинут по ворсу.
// UV2 и CUSTOM0 несут точку покоя и длину, касательная — направление ворса
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic;
global uniform sampler2D ntex : filter_linear, repeat_enable; global uniform float gwind;
uniform float h = 0.0; uniform float lenk = 1.0; uniform float flash = 0.0; uniform float rim_amt = 0.25; uniform float wetb = 0.0; uniform float rot = 0.0; uniform float hack = 0.0; uniform float snow = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float recol = 0.0; uniform vec4 c0 : source_color = vec4(0.05,0.05,0.06,1.0); uniform vec4 c1 : source_color = vec4(0.4,0.36,0.3,1.0); uniform vec4 c2 : source_color = vec4(0.9,0.88,0.84,1.0); uniform float lum = 1.0;
uniform vec3 eye = vec3(0.06,-0.5,1.0); uniform float eglow = 0.0; uniform vec4 ecol : source_color = vec4(1.0,0.75,0.25,1.0);
uniform vec3 sway[4]; uniform vec4 zones = vec4(0.72,0.30,-0.28,-0.62);
varying vec3 rp; varying float ln; varying vec3 fd;
vec3 octd(vec2 e){ vec3 v=vec3(e,1.0-abs(e.x)-abs(e.y)); if(v.z<0.0) v.xy=(1.0-abs(v.yx))*vec2(v.x>=0.0?1.0:-1.0,v.y>=0.0?1.0:-1.0); return normalize(v); }
float h13(vec3 p){ p=fract(p*0.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
vec3 h33(vec3 p){ p=fract(p*vec3(0.1031,0.1030,0.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx); }
void vertex(){
	rp=vec3(UV2.x,UV2.y,CUSTOM0.x); ln=CUSTOM0.y*lenk; fd=octd(CUSTOM0.zw);
	if(IN_SHADOW_PASS&&h>0.0){ VERTEX=vec3(0.0); }
	else if(h>0.0){
		// ворс приглажен по направлению роста, пружинит от движения тела, клонится ветром и провисает
		float w=1.0-0.45*wetb; vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float g=textureLod(ntex,wp.xz*0.09-vec2(TIME*0.35,TIME*0.12)*(0.4+gwind),0.0).r-0.5;
		float y=rp.y; vec3 sw=y>zones.y?mix(sway[1],sway[0],clamp((y-zones.y)/(zones.x-zones.y),0.0,1.0)):y>zones.z?mix(sway[2],sway[1],(y-zones.z)/(zones.y-zones.z)):mix(sway[3],sway[2],clamp((y-zones.w)/(zones.z-zones.w),0.0,1.0));
		float lift=0.52+0.40*hack; vec3 off=NORMAL*h*lift*(1.0-0.25*h)+TANGENT*pow(h,1.35)*(0.80-0.42*hack)+(sw+vec3(g*0.7,-0.16,g*0.5)*(0.3+gwind*0.6))*h*h;
		float m=length(off); off*=min(1.0,1.25/max(m,1e-3)); float dn=dot(off,NORMAL); off+=NORMAL*max(0.0,0.10*h-dn); VERTEX+=off*ln*w;
	}
}
void fragment(){
	float a=1.0; float shade=1.0; float vr=0.5; float ao=1.0;
	float lk=clamp(ln/0.05,0.0,1.0); float clump=0.5;
	if(h>0.0){
		if(ln<0.0022) discard;
		float fw=length(fwidth(rp));
		// пряди вытянуты вдоль роста шерсти и сходятся к кончику; внутри прядей — отдельные волоски
		vec3 f=normalize(fd); vec3 sp=rp-f*dot(rp,f)*mix(0.40,0.72,lk); float best=-1.0; float D=mix(260.0,78.0,sqrt(lk));
		vec3 q=sp*D+(textureLod(ntex,rp.yz*3.0+rp.x*2.0,0.0).rgr-0.5)*1.6; vec3 c=floor(q); vec3 fr=fract(q)-0.5; float bl=0.0;
		for(int i=0;i<8;i++){ vec3 o=vec3((i&1)!=0?sign(fr.x):0.0,(i&2)!=0?sign(fr.y):0.0,(i&4)!=0?sign(fr.z):0.0); vec3 k=c+o; vec3 r=h33(k); vec3 d=q-(k+0.5+(r-0.5)*0.8); float s=1.0-length(d)*0.95; if(s>best){ best=s; vr=r.y; bl=r.x; } }
		float fine=0.5; float ff=smoothstep(1.4,0.5,fw*430.0); if(ff>0.0){ vec3 q2=sp*vec3(430.0); fine=mix(0.5,h13(floor(q2)),ff); }
		clump=clamp(best*1.3,0.0,1.0); float top=mix(0.62,1.0,bl)*mix(1.0,clamp(0.10+1.35*best+0.30*(fine-0.5),0.0,1.0),mix(0.55,0.95,lk)); if(h>top) discard;
		vr=mix(vr,fine,0.45);
		shade=mix(0.42,1.12,pow(h,0.75)); ao=mix(0.35,1.0,h);
	} else { shade=mix(1.0,0.40,smoothstep(0.004,0.02,ln)); ao=mix(1.0,0.45,smoothstep(0.004,0.02,ln)); }
	vec3 t=textureLod(ta,UV,mix(0.0,1.7,smoothstep(0.012,0.05,ln))+max(0.0,log2(max(length(dFdx(UV)),length(dFdy(UV)))*float(textureSize(ta,0).x)))).rgb;
	float l=dot(t,vec3(0.3,0.55,0.15)); 
	if(recol>0.0){ float k=clamp(pow(l,0.45)*lum,0.0,1.0); vec3 rc=k<0.5?mix(c0.rgb,c1.rgb,smoothstep(0.08,0.5,k)):mix(c1.rgb,c2.rgb,smoothstep(0.5,0.92,k)); float ek=smoothstep(0.022,0.014,distance(vec3(abs(rp.x),rp.yz),eye)); float ns=smoothstep(0.03,0.012,l); t=mix(t,rc,recol*(1.0-ek)*(1.0-0.7*ns)); }
	// кончики светлее, местами тёмная ость
	float tip=smoothstep(0.45,1.0,h); t*=mix(1.0,0.80+0.40*vr,lk)*mix(1.0,0.60+0.62*clump,lk*h); t=mix(t,t*0.42,tip*lk*step(0.72,vr)*0.8); t=mix(t,t*1.22,tip*lk*step(vr,0.35));
	vec3 col=t*shade*tint.rgb*mix(1.0,0.55,wetb*0.8);
	col=mix(col,col*vec3(0.42,0.40,0.26)+vec3(0.012,0.010,0.004),rot);
	col=mix(col,vec3(0.75,0.80,0.88),snow*smoothstep(0.3,0.9,(INV_VIEW_MATRIX*vec4(NORMAL,0.0)).y)*smoothstep(0.35,0.9,h)*0.8);
	float ed=distance(vec3(abs(rp.x),rp.yz),eye); float em=smoothstep(0.013,0.009,ed);
	ALBEDO=col; ROUGHNESS=mix(mix(0.78,0.42,wetb*0.7),0.12,em); SPECULAR=mix(0.22,0.6,em); AO=ao; AO_LIGHT_AFFECT=0.55; RIM=rim_amt*0.35*lk; RIM_TINT=0.8;
	EMISSION=vec3(1.0,0.55,0.4)*flash*0.6;
}
