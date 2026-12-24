shader_type spatial;
render_mode cull_back, diffuse_burley;
// кожа лица и рук: рассеяние света под кожей, поры, влажный блеск
uniform sampler2D ta:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D tn:hint_normal,filter_linear_mipmap_anisotropic; uniform sampler2D tr:hint_default_white,filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0); uniform vec4 tone : source_color = vec4(1.0);
uniform float flash = 0.0; uniform float rim_amt = 0.25; uniform float wetb = 0.0; uniform float rot = 0.0; uniform float scl = 1.0; uniform float coldb = 0.0;
void fragment(){
	vec3 c=texture(ta,UV).rgb*COLOR.rgb*tone.rgb; vec3 r=texture(tr,UV).rgb; NORMAL_MAP=texture(tn,UV).rgb; NORMAL_MAP_DEPTH=1.1;
	c=mix(c,c*vec3(0.88,0.80,0.92)+vec3(0.05,0.0,0.01)*r.b,coldb);
	ALBEDO=c*(1.0-0.12*wetb); ROUGHNESS=mix(r.g,0.24,wetb*0.75); SPECULAR=0.42; SSS_STRENGTH=0.32; SSS_TRANSMITTANCE_COLOR=vec4(0.75,0.16,0.08,1.0); SSS_TRANSMITTANCE_DEPTH=0.018; RIM=0.10; RIM_TINT=0.7;
	EMISSION=vec3(1.0,0.55,0.4)*flash;
}
