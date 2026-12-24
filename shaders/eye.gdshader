shader_type spatial;
// глаз: радужка из картинки, влажная роговица сверху
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic; uniform float flash = 0.0; uniform float wetb = 0.0; uniform float rot = 0.0; uniform vec4 tint : source_color = vec4(1.0);
void fragment(){ vec3 c=texture(ta,vec2(UV.x,1.0-UV.y)).rgb; ALBEDO=c*0.92; ROUGHNESS=0.32; SPECULAR=0.5; CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=0.03; EMISSION=vec3(1.0,0.55,0.4)*flash*0.4; }
