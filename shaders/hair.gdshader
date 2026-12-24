shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_draw_opaque, alpha_to_coverage;
// волосы, борода, мех: пряди-карточки. Нормали взяты с головы, блик тянется поперёк пряди
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic;
uniform float flash = 0.0; uniform float wetb = 0.0; uniform float rot = 0.0; uniform float rim_amt = 0.25; uniform vec4 tint : source_color = vec4(1.0); uniform vec4 tone : source_color = vec4(1.0);
void fragment(){
	vec4 t=texture(ta,UV); vec2 q=UV*vec2(textureSize(ta,0)); float l=max(0.0,0.5*log2(max(dot(dFdx(q),dFdx(q)),dot(dFdy(q),dFdy(q)))));
	float a=t.a*(1.0+l*0.42); ALPHA=clamp(a,0.0,1.0); ALPHA_SCISSOR_THRESHOLD=0.38; ALPHA_ANTIALIASING_EDGE=0.32; ALPHA_TEXTURE_COORDINATE=q;
	float s=dot(t.rgb,vec3(0.333)); vec3 c=COLOR.rgb*tone.rgb*(0.22+1.9*s); ALBEDO=c*(1.0-0.35*wetb); ROUGHNESS=mix(0.62,0.34,wetb); SPECULAR=0.16; NORMAL=normalize(FRONT_FACING?NORMAL:-NORMAL);
	ANISOTROPY=0.55; ANISOTROPY_FLOW=vec2(0.0,1.0); BACKLIGHT=c*0.22; RIM=0.08; RIM_TINT=0.8; EMISSION=vec3(1.0,0.55,0.4)*flash;
}
