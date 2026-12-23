shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, shadows_disabled;
uniform vec4 col:source_color=vec4(1.0,0.25,0.12,1.0); uniform int shape=1; uniform float p=0.0; uniform float arc=1.0; uniform float asp=1.0;
void fragment(){
	vec2 q=UV*2.0-1.0; float a=0.0;
	if(shape==2){ float e=max(abs(q.x),abs(q.y)); a=(q.y*0.5+0.5<p?0.4:0.13)+smoothstep(0.88,1.0,e)*0.6; }
	else { float r=length(q); if(r>1.0) discard; if(shape==0){ float an=abs(atan(q.x,q.y)); if(an>arc) discard; a+=smoothstep(arc-0.07,arc,an)*0.4; }
		if(shape==3){ a=smoothstep(0.10,0.0,abs(r-p))*1.1; } else a+=(r<p?0.38:0.12)+smoothstep(0.93,0.99,r)*0.6; }
	ALBEDO=col.rgb; ALPHA=a*col.a;
}
