shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never,depth_test_disabled;
// звук, ставший видимым: воздух дрожит (преломление) и чуть светится по гребню
uniform sampler2D dpt:hint_depth_texture,filter_nearest; uniform sampler2D scr:hint_screen_texture,filter_linear_mipmap; uniform int kind=0; uniform float p=0.0; uniform float r=1.0; uniform float ang=0.3; uniform float amp=1.0; uniform float hgt=1.0;
void vertex(){
	if(kind==0){ float a=VERTEX.x*ang*1.25; float h=(0.85+r*0.12)*hgt; float lean=-VERTEX.y*0.62; VERTEX=vec3(sin(a)*(r+lean),VERTEX.y*h,cos(a)*(r+lean)); NORMAL=vec3(sin(a),0.0,cos(a)); }
	else { float w=mix(0.10,1.0,pow(UV.y,0.6))*(0.75+0.35*sin(UV.y*16.0-p*26.0))*(1.0+p*0.5); VERTEX.xy*=w; }
}
void fragment(){
	vec4 dq=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,texture(dpt,SCREEN_UV).r,1.0); float seen=1.0-smoothstep(0.9,1.7,dq.z/dq.w-VERTEX.z); // трава волну не прячет, стена прячет
	vec2 u=SCREEN_UV; float a; float k;
	if(kind==0){
		float e=smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x); float y=abs(UV.y-0.5)*2.0; float ln=0.55+0.45*cos((UV.y-0.5)*18.0); // тонкие нити по высоте, как струны
		float body=(1.0-y*y); float life=smoothstep(0.0,0.10,p)*pow(1.0-p,1.35); k=e*body*life*amp; float crest=smoothstep(0.30,0.02,abs(UV.y-0.5)); a=k*(0.16+0.42*pow(ln,3.0))+e*life*amp*crest*0.30;
		u+=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xy+vec2(0.001))*k*0.030*sin(UV.y*9.0);
	} else {
		float tw=UV.x*3.0+UV.y*5.0-p*3.2; float s=pow(0.5+0.5*cos(tw*6.28318),6.0); float front=smoothstep(p*2.6,p*2.6-0.25,UV.y); float life=pow(1.0-p,1.6); k=front*life*(1.0-0.5*UV.y); float rim=1.0-abs(dot(normalize(NORMAL),VIEW)); a=k*(0.08+0.80*s+0.40*rim*rim); u+=NORMAL.xy*k*0.020;
	}
	vec3 bg=textureLod(scr,u,0.0).rgb; vec3 c=mix(vec3(0.55,1.05,0.92),vec3(0.90,0.86,1.10),kind==0?UV.y:UV.y*0.8);
	ALBEDO=mix(bg,c*(0.95+0.35*k),clamp(a*0.95,0.0,0.92)*seen); ALPHA=clamp(k*3.0,0.0,1.0)*seen;
}
