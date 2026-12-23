shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform vec3 ppos; global uniform float gwind; global uniform float gwet;
uniform float sway=0.0; uniform float rough=0.9; uniform vec4 tint:source_color=vec4(1.0); uniform bool fade=true; uniform float backlight_amt=0.0;
void vertex(){
	if(sway>0.0){
		vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float h=max(0.0,VERTEX.y); float k=sway*h*h*0.012;
		float t=TIME*(1.1+gwind); float ph=MODEL_MATRIX[3].x*0.23+MODEL_MATRIX[3].z*0.19;
		vec3 o=vec3(sin(t+ph)+0.4*sin(t*2.7+ph*2.0),0.0,cos(t*0.8+ph)*0.6)*k*(0.35+gwind);
		o+=vec3(sin(t*4.3+w.x*2.1+w.y*1.7),sin(t*3.7+w.z*2.3),cos(t*4.1+w.z*1.9))*0.012*sway*min(h,3.0)*(0.3+gwind);
		VERTEX+=(inverse(mat3(MODEL_MATRIX))*o);
	}
}
void fragment(){
	if(fade && PROJECTION_MATRIX[3][3]<0.5){
		vec3 P=(VIEW_MATRIX*vec4(ppos+vec3(0.0,0.9,0.0),1.0)).xyz; float L=length(P); vec3 n=P/L; float a=dot(VERTEX,n); float d=length(VERTEX-n*a);
		if(a<L-1.3){ float f=smoothstep(1.5,3.6,d); float dz=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); if(f<dz*0.92+0.08 && f<0.999) discard; }
	}
	ALBEDO=COLOR.rgb*tint.rgb*(1.0-0.28*gwet); ROUGHNESS=mix(rough,0.45,gwet*0.7); SPECULAR=0.25; if(!FRONT_FACING && sway>0.0) NORMAL=-NORMAL;
	BACKLIGHT=vec3(backlight_amt)*COLOR.rgb;
}
