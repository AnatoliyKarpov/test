shader_type canvas_item;
uniform sampler2D scr:hint_screen_texture,filter_linear; uniform float hush=0.0; uniform float hurt=0.0; uniform float cold=0.0; uniform float hum=0.0; uniform float vig=0.3; uniform vec3 gw=vec3(1.0); uniform vec3 gc=vec3(1.0);
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void fragment(){
	vec2 u=SCREEN_UV; vec2 q=u-0.5; float r=length(q*vec2(1.0,0.8)); if(hum>0.0){ u+=vec2(sin(u.y*42.0+TIME*9.0),cos(u.x*38.0+TIME*9.0))*0.0035*hum; }
	vec3 c=texture(scr,u).rgb; float ca=0.004*(hum+hush*0.6)*r; if(ca>0.0){ c.r=texture(scr,u+q*ca*2.0).r; c.b=texture(scr,u-q*ca*2.0).b; }
	vec2 px=SCREEN_PIXEL_SIZE; vec3 bl=(texture(scr,u+vec2(px.x,0)).rgb+texture(scr,u-vec2(px.x,0)).rgb+texture(scr,u+vec2(0,px.y)).rgb+texture(scr,u-vec2(0,px.y)).rgb)*0.25; c=max(vec3(0.0),c+clamp(c-bl,-0.06,0.06)*0.45);
	float l=dot(c,vec3(0.3,0.59,0.11)); c*=mix(gc,gw,smoothstep(0.08,0.6,l)); c=mix(c,c*c*(3.0-2.0*c),0.22); c=mix(c,vec3(l)*vec3(0.78,0.86,0.98)*0.8,hush*0.88); c*=1.0-smoothstep(0.32,0.82,r)*(vig+hush*0.45);
	c=mix(c,vec3(0.42,0.02,0.01),hurt*smoothstep(0.25,0.75,r)*0.75); float fr=smoothstep(0.34,0.72,r+hs(floor(u*vec2(240.0,135.0)))*0.12); c=mix(c,vec3(0.78,0.9,1.0),cold*fr*0.6);
	c+=(hs(u+fract(TIME))-0.5)*(0.014+hush*0.05); COLOR=vec4(c,1.0);
}
