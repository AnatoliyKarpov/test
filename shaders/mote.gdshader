shader_type spatial;
// Всё, что летает в воздухе: пыльца, пух, светлячки, мотыльки, снежинки, пепел, лучи солнца, порывы ветра. Мягкие формы вместо кубиков
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform vec3 ppos;
uniform int kind=0; uniform float gain=1.0; uniform vec3 ax=vec3(0.0,1.0,0.0); uniform vec2 sz=vec2(0.1); uniform vec4 tint=vec4(1.0); uniform float ph0=0.0;
varying float ph; varying float fa; varying vec4 co;
void vertex(){
	ph=INSTANCE_CUSTOM.x*6.283+INSTANCE_CUSTOM.y*5.0+float(INSTANCE_ID)*2.399+ph0; vec3 c=MODEL_MATRIX[3].xyz; vec3 cam=INV_VIEW_MATRIX[3].xyz; float s=length(MODEL_MATRIX[0].xyz); float dc=distance(cam,c);
	vec3 r,u;
	if(kind==5||kind==6){ u=normalize(ax); r=normalize(cross(u,cam-c)); } // лучи и порывы вытянуты вдоль оси
	else { r=INV_VIEW_MATRIX[0].xyz; u=INV_VIEW_MATRIX[1].xyz; float a=kind==3?sin(TIME*1.3+ph)*1.2+ph:(kind==1?0.0:ph+TIME*(0.4+0.3*sin(ph))); vec3 r1=r*cos(a)+u*sin(a); u=u*cos(a)-r*sin(a); r=r1; }
	VERTEX=(VIEW_MATRIX*vec4(c+(r*VERTEX.x*sz.x+u*VERTEX.y*sz.y)*s,1.0)).xyz; NORMAL=vec3(0.0,0.0,1.0);
	fa=smoothstep(3.0,8.0,dc); // у самой камеры ничего крупного
	if(kind==1||kind==0||kind==2||kind==3){ vec3 h=ppos+vec3(0.0,0.9,0.0); vec3 d=normalize(h-cam); float al=dot(c-cam,d); fa*=al>length(h-cam)+0.6?1.0:smoothstep(0.55,1.15,length(c-cam-d*al)); } // между камерой и героем не летают
	co=COLOR*tint;
}
void fragment(){
	vec2 p=(UV-0.5)*2.0; float l=length(p); float a=0.0; vec3 c=co.rgb; vec3 e=vec3(0.0);
	if(kind==0){ a=smoothstep(1.0,0.0,l); a*=a; float tw=0.65+0.35*sin(TIME*2.1+ph); c*=tw; }
	else if(kind==1){ float b=pow(0.5+0.5*sin(TIME*1.35+ph),2.5); b=0.10+0.90*b; float core=smoothstep(0.17,0.05,l); float halo=exp(-l*l*7.0)*(1.0-smoothstep(0.7,1.0,l)); vec2 w=vec2(abs(p.x)-0.13,p.y-0.05); w.x/=0.35+0.65*abs(sin(TIME*38.0+ph)); float wing=smoothstep(0.13,0.06,length(w*vec2(1.0,1.9)))*0.18; a=clamp(core*(0.25+0.75*b)+halo*0.42*b+wing,0.0,1.0); c=mix(co.rgb*vec3(0.8,1.0,0.35),vec3(1.35,1.45,0.75),core*b)*(0.35+1.1*b)+vec3(0.35,0.36,0.30)*wing; }
	else if(kind==2){ float an=atan(p.y,p.x); float ray=pow(abs(cos(an*6.0)),14.0)*smoothstep(1.0,0.1,l)*smoothstep(0.02,0.2,l); a=clamp(ray*0.75+smoothstep(0.16,0.05,l)*0.9+smoothstep(0.9,0.5,l)*0.10,0.0,1.0); }
	else if(kind==3){ float fl=0.22+0.78*abs(sin(TIME*17.0+ph)); vec2 w=vec2((abs(p.x)-0.06)/fl,p.y); float up=smoothstep(1.0,0.86,length((w-vec2(0.36,0.20))/vec2(0.40,0.34))); float lo=smoothstep(1.0,0.86,length((w-vec2(0.26,-0.30))/vec2(0.28,0.26))); float bd=smoothstep(0.07,0.04,abs(p.x))*smoothstep(0.52,0.42,abs(p.y)); a=max(max(up,lo),bd); c=mix(c*(0.72+0.4*fl),c*0.35,bd); c*=1.0-0.35*smoothstep(0.08,0.0,length(w-vec2(0.40,0.24))-0.05); }
	else if(kind==4){ float an=atan(p.y,p.x); a=smoothstep(1.0,0.15,l*(0.82+0.18*cos(an*6.0))); }
	else if(kind==5){ float w=exp(-p.x*p.x*4.5)*(0.75+0.25*sin(p.x*9.0+ph+TIME*0.35)); a=w*smoothstep(0.0,0.35,UV.y)*smoothstep(1.0,0.45,UV.y)*(1.0-smoothstep(0.8,1.0,abs(p.x))); }
	else { float bend=sin(p.y*2.2+ph)*0.45; a=smoothstep(0.30,0.0,abs(p.x-bend))*pow(max(0.0,1.0-p.y*p.y),1.5); }
	ALBEDO=c*gain; ALPHA=a*co.a*fa; if(ALPHA<0.004) discard;
}
