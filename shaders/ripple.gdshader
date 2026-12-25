shader_type canvas_item;
// Настоящее волновое уравнение на поверхности воды вокруг героя: шаг толкает воду, волна бежит, отражается от берега лужи и затухает
render_mode blend_disabled, unshaded;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D prev:filter_nearest,repeat_disable; uniform vec2 shift=vec2(0.0); uniform vec2 org=vec2(0.0); uniform float W=24.0; uniform int cnt=0; uniform vec4 sp[32];
const float N=256.0;
vec4 at(ivec2 i){ if(i.x<0||i.y<0||i.x>255||i.y>255) return vec4(0.0); return texelFetch(prev,i,0); }
void fragment(){
	ivec2 i=ivec2(floor(UV*N))+ivec2(shift); vec4 c=at(i); vec2 w=org+(floor(UV*N)+0.5)/N*W;
	float deep=-hb(w); float m=max(smoothstep(0.03,0.30,pudd(w,cutm(w).y)),smoothstep(-0.02,0.04,deep)); // где вода
	float s=0.0; ivec2 D[4]=ivec2[](ivec2(1,0),ivec2(-1,0),ivec2(0,1),ivec2(0,-1)); for(int k=0;k<4;k++){ vec4 q=at(i+D[k]); s+=q.b>0.25?q.r:c.r; } // берег отражает волну
	float s2=0.0; ivec2 E_[4]=ivec2[](ivec2(1,1),ivec2(-1,1),ivec2(1,-1),ivec2(-1,-1)); for(int k=0;k<4;k++){ vec4 q=at(i+E_[k]); s2+=q.b>0.25?q.r:c.r; }
	float lap=(4.0*s+s2-20.0*c.r)/6.0; float h=c.r+(c.r-c.g)*mix(0.984,0.992,smoothstep(0.0,0.5,deep))+lap*0.26; h*=0.9985;
	for(int k=0;k<cnt;k++){ float d=length(w-sp[k].xy)/sp[k].z; if(d<2.4) h+=sp[k].w*(1.0-d*d*0.9)*exp(-d*d*1.4); }
	vec2 e=min(UV,1.0-UV); h*=smoothstep(0.0,0.05,min(e.x,e.y)); h=clamp(h,-0.25,0.25)*step(0.02,m); COLOR=vec4(h,c.r*step(0.02,m),m,1.0);
}
