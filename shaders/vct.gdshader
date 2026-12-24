shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D ta:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D tn:hint_normal,filter_linear_mipmap_anisotropic; uniform sampler2D tr:hint_default_white,filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0; uniform float rim_amt = 0.25; uniform float wetb = 0.0; uniform float rot = 0.0; uniform float scl = 1.0;
void fragment(){
	vec3 c=texture(ta,UV).rgb*tint.rgb; vec3 r=texture(tr,UV).rgb; NORMAL_MAP=texture(tn,UV).rgb; NORMAL_MAP_DEPTH=1.25;
	c=mix(c,c*vec3(0.42,0.40,0.26)+vec3(0.012,0.010,0.004),rot);
	ALBEDO=c*(1.0-0.25*wetb); ROUGHNESS=mix(clamp(r.g,0.25,1.0),0.35,wetb*0.6); METALLIC=r.b*0.7; SPECULAR=0.4; RIM=rim_amt; RIM_TINT=0.6;
	EMISSION=vec3(1.0,0.55,0.4)*flash;
}
