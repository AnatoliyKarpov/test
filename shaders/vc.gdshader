shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float rough = 0.85;
uniform float rim_amt = 0.25;
void fragment(){
	ALBEDO = COLOR.rgb * tint.rgb;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	RIM = rim_amt; RIM_TINT = 0.6;
	EMISSION = vec3(1.0,0.55,0.4) * flash;
}
