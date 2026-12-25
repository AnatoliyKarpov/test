shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/ground.gdshaderinc"
// клок тумана: всегда лицом к камере и мягко тает у земли и воды, поэтому никогда не режет их прямой линией
varying vec3 wp; varying vec4 co; varying float dc; uniform vec3 lit=vec3(1.0);
void vertex(){ vec3 c=MODEL_MATRIX[3].xyz; float s=length(MODEL_MATRIX[0].xyz); wp=c+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*s; VERTEX=(VIEW_MATRIX*vec4(wp,1.0)).xyz; NORMAL=vec3(0.0,0.0,1.0); co=COLOR; dc=length(VERTEX); }
void fragment(){ float l=length(UV-0.5)*2.0; float a=smoothstep(1.0,0.0,l); a*=a; float g=max(hb(wp.xz),0.0); a*=smoothstep(0.0,2.2,wp.y-g)*smoothstep(3.0,9.0,dc); a*=0.7+0.6*vn(wp.xz*0.35+TIME*0.05); ALBEDO=co.rgb*lit; ALPHA=a*co.a; if(ALPHA<0.003) discard; }
