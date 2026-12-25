shader_type spatial;
// Круг возврата: кольца, руны и лучи на земле; k: 0..1 насколько разгорелся, beam: столб света
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float k=0.0; uniform float fl=0.0; uniform bool beam=false; uniform vec3 col=vec3(0.35,0.85,1.0);
float h1(float x){ return fract(sin(x*91.7)*4375.5); }
float ring(float l,float r,float w){ return smoothstep(w,0.0,abs(l-r)); }
void fragment(){
	float a=0.0;
	if(beam){ float y=1.0-UV.y; float s=0.55+0.45*sin(UV.x*44.0+TIME*3.0)*sin(UV.x*17.0-TIME*2.1); a=pow(1.0-y,1.7)*s*(0.10+0.9*k*k)*0.55; a*=smoothstep(0.0,0.04,y); a+=fl*fl*pow(1.0-y,1.6)*0.55; }
	else { vec2 p=(UV-0.5)*2.0; float l=length(p); float an=atan(p.y,p.x); float g=smoothstep(0.0,0.35,k);
		a+=ring(l,0.90,0.018)+ring(l,0.70,0.012)*smoothstep(0.1,0.3,k)+ring(l,0.34,0.014)*smoothstep(0.25,0.45,k);
		float n=16.0; float u=(an+TIME*0.35)/6.2832*n; float i=floor(u); vec2 q=vec2((fract(u)-0.5)*1.5,(l-0.80)/0.075); if(step(float(int(mod(i,n)))/n,k*1.3)>0.5&&abs(q.y)<1.0){ float r1=h1(mod(i,n)+3.0),r2=h1(mod(i,n)+7.0); float st=smoothstep(0.10,0.0,abs(q.x)); float d1=smoothstep(0.12,0.0,abs(q.x-(q.y-0.3)*(r1-0.5)*1.1))*step(-0.2,q.y); float d2=smoothstep(0.12,0.0,abs(q.x+(q.y+0.2)*(r2-0.5)*1.3))*step(q.y,0.4); a+=max(st,max(d1,d2))*0.95; }
		for(int j=0;j<3;j++){ float b=float(j)*2.0944-TIME*0.5; vec2 A=vec2(cos(b),sin(b))*0.70; vec2 B=vec2(cos(b+2.0944),sin(b+2.0944))*0.70; vec2 e=B-A; vec2 w=p-A; float t=clamp(dot(w,e)/dot(e,e),0.0,1.0); a+=smoothstep(0.014,0.0,length(w-e*t))*smoothstep(0.35,0.7,k)*0.8; }
		a*=g; a+=exp(-l*l*3.2)*(0.10+0.35*k)*k; a+=fl*0.7*exp(-l*l*3.0); a*=smoothstep(1.0,0.94,l); }
	ALBEDO=mix(col,vec3(1.0),clamp(a*0.35+fl*0.5,0.0,0.8))*(1.0+1.2*k+2.0*fl); ALPHA=clamp(a,0.0,1.0);
}
