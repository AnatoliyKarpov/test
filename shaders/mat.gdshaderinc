// детали материалов: трипланарная проекция в покоящейся позе + рельеф через градиент поверхности
global uniform sampler2DArray mtA:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform sampler2DArray mtN:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float gdetail;
const float MS[24]=float[](1.0,0.8,0.95,0.42,0.42,0.9,2.2,2.6,1.7,2.6,1.3,0.55,0.45,1.8,1.5,1.2,0.7,0.7,0.55,0.8,5.5,7.0,3.2,0.6);
const float MB[24]=float[](0.4,1.0,1.5,1.25,1.2,0.6,1.0,0.8,1.0,0.7,0.6,0.8,0.8,0.9,1.1,1.0,1.0,0.16,0.35,0.3,1.1,0.55,0.9,0.10);
const float MM[24]=float[](0.0,0.0,0.0,0.0,0.0,0.55,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.3,0.72,0.0,0.0,0.6,0.0,0.6,0.88);
struct Det{ vec3 col; float rough; vec3 g; float h; float metal; };
Det detail(vec3 p, float mf, float sc){
	int m=int(mf+0.02); float fl=fract(mf+0.02); float s=MS[m]*sc;
	vec3 n=cross(dFdx(p),dFdy(p)); n=abs(n)/(length(n)+1e-9); vec3 w=pow(n,vec3(5.0)); w/=(w.x+w.y+w.z);
	vec2 ux=p.zy,uy=p.xz,uz=p.xy; bool sx=false,sz=false,sy=false;
	if(fl>0.4){ uy=p.zx; uz=p.yx; sy=true; sz=true; } else if(fl>0.15){ ux=p.yz; sx=true; }
	vec4 a=vec4(0.0); vec3 b=vec3(0.0); vec3 g=vec3(0.0); float L=(m==17||m==23)?5.0:(m==18?11.0:(m==19?3.0:(m>19?float(m-3):float(m))));
	if(w.x>0.03){ a+=texture(mtA,vec3(ux*s,L))*w.x; vec3 t=texture(mtN,vec3(ux*s,L)).rgb; vec2 q=(t.rg*2.0-1.0); if(sx) q=q.yx; g+=vec3(0.0,q.y,q.x)*w.x; b.z+=t.b*w.x; }
	if(w.y>0.03){ a+=texture(mtA,vec3(uy*s,L))*w.y; vec3 t=texture(mtN,vec3(uy*s,L)).rgb; vec2 q=(t.rg*2.0-1.0); if(sy) q=q.yx; g+=vec3(q.x,0.0,q.y)*w.y; b.z+=t.b*w.y; }
	if(w.z>0.03){ a+=texture(mtA,vec3(uz*s,L))*w.z; vec3 t=texture(mtN,vec3(uz*s,L)).rgb; vec2 q=(t.rg*2.0-1.0); if(sz) q=q.yx; g+=vec3(q.x,q.y,0.0)*w.z; b.z+=t.b*w.z; }
	float k=1.0/max(0.001,a.a>0.0?(w.x>0.03?w.x:0.0)+(w.y>0.03?w.y:0.0)+(w.z>0.03?w.z:0.0):1.0); a*=k;
	Det d; d.col=a.rgb; d.rough=a.a; d.g=g*k*MB[m]; d.h=b.z*k; d.metal=MM[m]; if(m>16&&m<20||m==23){ float q=m==23?0.24:m==17?0.22:(m==18?0.12:0.35); d.col=mix(vec3(0.464),d.col,q); d.h=mix(0.76,d.h,q); d.rough=m==23?0.36:m==17?0.3:(m==18?0.12:0.34); } return d;
}
// наклон нормали: g — градиент высоты в координатах покоя
vec3 bump(vec3 N, vec3 V, vec3 p, vec3 g){
	vec3 sx=dFdx(V),sy=dFdy(V); float hx=-dot(g,dFdx(p)),hy=-dot(g,dFdy(p)); vec3 r1=cross(sy,N),r2=cross(N,sx); float det=dot(sx,r1); if(abs(det)<1e-12) return N;
	return normalize(abs(det)*N-sign(det)*(hx*r1+hy*r2));
}
vec3 matcol(vec3 vc, vec3 d){ vec3 l=d*d*4.65; return vc*mix(vec3(1.0),l,0.92); }
