shader_type spatial;
// Звук, ветер, мороз, вода и лучи в воздухе: полупрозрачные полосы на развёртке конуса, стены или луча
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform int kind=0; uniform float a=1.0; uniform vec4 col:source_color=vec4(1.0); uniform float rate=1.0; varying float fl;
float h1(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 v){return vn(v)*.55+vn(v*2.1+7.0)*.3+vn(v*4.3+3.0)*.15;}
void fragment(){
	vec2 u=UV;float t=TIME*rate,o=0.0;vec3 c=col.rgb; // u.y вдоль полёта от источника, u.x поперёк
	float ends=smoothstep(0.0,.10,u.y)*smoothstep(1.0,.55,u.y);
	if(kind==0){float w=fract(u.y*5.0-t*3.0);o=smoothstep(.70,.94,w)*smoothstep(1.0,.94,w)*.75*ends;c*=1.3;} // звук: дуги
	else if(kind==1){float n=fb(vec2(u.x*9.0,u.y*2.0-t*2.6));o=smoothstep(.56,.80,n)*.55*ends;} // ветер
	else if(kind==2){float n=fb(vec2(u.x*6.0,u.y*3.0-t*2.2));float m=fb(vec2(u.x*22.0,u.y*9.0-t*5.0));o=(smoothstep(.36,.75,n)*.55+smoothstep(.70,.85,m)*.6)*ends;} // мороз
	else if(kind==3){float n=fb(vec2(u.x*7.0,u.y*3.0+t*1.2));float cr=smoothstep(.80,.97,u.y+n*.18);o=mix(.72,.96,cr)*smoothstep(0.0,.05,u.y)*smoothstep(1.0,.90,u.y+n*.05);c=mix(col.rgb*(.55+.7*n),vec3(.86,.96,.95),cr+smoothstep(.62,.80,n)*.45);} // вода стеной
	else if(kind==4){float d=abs(u.x-.5)*2.0;o=smoothstep(1.0,.0,d)*.55+smoothstep(.35,.0,d);c=mix(col.rgb,vec3(1.0),smoothstep(.30,.0,d))*2.2;} // луч
	else if(kind==5){float n=abs(fb(vec2(u.y*7.0+floor(t*14.0)*3.7,1.0))-.5+u.x-.5);float n2=abs(fb(vec2(u.y*13.0-floor(t*17.0)*5.1,9.0))-.5+u.x-.5);o=smoothstep(.10,.0,n)+smoothstep(.06,.0,n2)*.7;c=mix(col.rgb,vec3(1.0),smoothstep(.04,.0,n))*2.4;} // молния
	else {float an=u.x*6.2832;float w=fract(u.y*3.0+u.x*2.0-t);o=smoothstep(.45,.9,w)*smoothstep(1.0,.9,w)*.8*smoothstep(0.0,.2,u.y)*smoothstep(1.0,.8,u.y);} // водоворот
	ALBEDO=c;ALPHA=clamp(o,0.0,1.0)*a*col.a;
}
