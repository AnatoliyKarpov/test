shader_type spatial;
// Только тень от земли: тот же рельеф без раскраски. Раньше ради тени считалась вся раскраска земли
render_mode unshaded;
global uniform sampler2D hmap:filter_nearest,repeat_disable;
void vertex(){ vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; VERTEX.y=texelFetch(hmap,clamp(ivec2(floor((w+1024.0)/2.0)),ivec2(0),ivec2(1023)),0).r; }
