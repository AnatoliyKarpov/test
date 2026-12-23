# Мини-библиотека: процедурные low-poly модели, риг и анимации в Blender (bpy)
import bpy, numpy as np, math, os
from mathutils import Matrix, Vector, Quaternion, Euler, noise
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models')
rng=np.random.default_rng(7)
def lin(h):
    if isinstance(h,(tuple,list,np.ndarray)): return np.array(h[:3],float)
    h=h.lstrip('#'); h=''.join(x*2 for x in h) if len(h)==3 else h; c=np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def rotm(r): return np.array(Euler([math.radians(a) for a in r]).to_matrix())
class Part:
    def __init__(s,v,f,c,bone=None,smooth=True,glow=False,n=None,jit=.06):
        s.v=np.asarray(v,float); s.f=f; s.bone=bone; s.smooth=smooth; s.glow=glow; s.n=n
        base=lin(c); s.c=np.clip(base[None]*(1+rng.uniform(-jit,jit,(len(s.v),1))),0,1)
    def tr(s,loc=(0,0,0),rot=(0,0,0),sc=1):
        R=rotm(rot); s.v=(s.v*np.asarray(sc))@R.T+np.asarray(loc)
        if s.n is not None: s.n=s.n@R.T
        return s
    def grad(s,c2,z0,z1,axis=2):
        t=np.clip((s.v[:,axis]-z0)/(z1-z0),0,1)[:,None]; s.c=s.c*(1-t)+lin(c2)*t; return s
    def noise(s,amp,fr=2.,seed=0):
        for i,p in enumerate(s.v):
            q=Vector(p*fr+seed); s.v[i]=p+np.array(noise.noise_vector(q))*amp
        return s
    def speck(s,c2,p=.2):
        m=rng.random(len(s.v))<p; s.c[m]=lin(c2); return s
def lathe(prof,seg=8,c='#888',cap=True,**k):
    v=[];f=[]
    for r,z in prof:
        for i in range(seg):
            a=2*math.pi*i/seg; v.append((r*math.cos(a),r*math.sin(a),z))
    for j in range(len(prof)-1):
        for i in range(seg):
            a=j*seg+i;b=j*seg+(i+1)%seg; f.append((a,b,b+seg,a+seg))
    if cap:
        f.append(tuple(range(seg))[::-1]); o=(len(prof)-1)*seg; f.append(tuple(range(o,o+seg)))
    return Part(v,f,c,**k)
def cyl(r,h,seg=8,c='#888',r2=None,**k): return lathe([(r,0),(r if r2 is None else r2,h)],seg,c,**k)
def ell(r,c='#888',seg=12,rings=8,**k):
    r=np.array([r]*3 if np.isscalar(r) else r,float)
    v=[(0,0,-1)];f=[]
    for j in range(1,rings):
        t=math.pi*j/rings-math.pi/2
        for i in range(seg):
            a=2*math.pi*i/seg; v.append((math.cos(t)*math.cos(a),math.cos(t)*math.sin(a),math.sin(t)))
    v.append((0,0,1)); n=len(v)-1
    for i in range(seg): f.append((0,1+(i+1)%seg,1+i)); f.append((n,n-seg+i,n-seg+(i+1)%seg))
    for j in range(rings-2):
        for i in range(seg):
            a=1+j*seg+i;b=1+j*seg+(i+1)%seg; f.append((a,b,b+seg,a+seg))
    return Part(np.array(v)*r,f,c,**k)
def box(s,c='#888',bev=.0,**k):
    x,y,z=[a/2 for a in s]; k.setdefault('smooth',False)
    if bev<=0:
        v=[(a*x,b*y,d*z) for a in(-1,1) for b in(-1,1) for d in(-1,1)]
        return Part(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],c,**k)
    b=min(bev,x*.9,y*.9,z*.9); v=[];idx={}
    for sx in(-1,1):
        for sy in(-1,1):
            for sz in(-1,1):
                for ax in range(3):
                    p=[sx*(x-b),sy*(y-b),sz*(z-b)]; p[ax]=[sx*x,sy*y,sz*z][ax]; idx[(sx,sy,sz,ax)]=len(v); v.append(p)
    f=[]
    I=lambda a,b,c_,ax: idx[(a,b,c_,ax)]
    for s1 in(-1,1):
        f+=[(I(s1,-1,-1,0),I(s1,1,-1,0),I(s1,1,1,0),I(s1,-1,1,0)),(I(-1,s1,-1,1),I(1,s1,-1,1),I(1,s1,1,1),I(-1,s1,1,1)),(I(-1,-1,s1,2),I(1,-1,s1,2),I(1,1,s1,2),I(-1,1,s1,2))]
        for s2 in(-1,1):
            f+=[(I(s1,s2,-1,0),I(s1,s2,1,0),I(s1,s2,1,1),I(s1,s2,-1,1)),(I(s1,-1,s2,0),I(s1,1,s2,0),I(s1,1,s2,2),I(s1,-1,s2,2)),(I(-1,s1,s2,1),I(1,s1,s2,1),I(1,s1,s2,2),I(-1,s1,s2,2))]
            for s3 in(-1,1): f.append((I(s1,s2,s3,0),I(s1,s2,s3,1),I(s1,s2,s3,2)))
    v=np.array(v); g=[]
    for q in f:
        P=v[list(q)]; n=np.cross(P[1]-P[0],P[2]-P[0]); g.append(q if n@P.mean(0)>0 else q[::-1])
    return Part(v,g,c,**k)
def limb(a,b,r1,r2,c='#888',seg=9,**k):
    a=np.array(a,float);b=np.array(b,float);d=b-a;L=np.linalg.norm(d)
    pr=[(r1*.45,-r1*.8),(r1*.85,-r1*.45),(r1,0)]+[(r1+(r2-r1)*t,L*t) for t in(.33,.66)]+[(r2,L),(r2*.85,L+r2*.45),(r2*.45,L+r2*.8)]
    p=lathe(pr,seg,c,**k); q=Vector((0,0,1)).rotation_difference(Vector(d/L)); p.v=p.v@np.array(q.to_matrix()).T+a; return p
def tube(pts,rs,c='#888',seg=7,**k):
    pts=[np.array(p,float) for p in pts]; v=[];f=[]; up=np.array([.13,.21,.97])
    for i,p in enumerate(pts):
        d=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d)+1e-9
        u=np.cross(d,up); 
        if np.linalg.norm(u)<.1: u=np.cross(d,[1,0,0])
        u/=np.linalg.norm(u); w=np.cross(d,u); up=np.cross(u,d)*1.0 if False else up
        for j in range(seg):
            a=2*math.pi*j/seg; v.append(p+rs[i]*(math.cos(a)*u+math.sin(a)*w))
    for i in range(len(pts)-1):
        for j in range(seg):
            a=i*seg+j;b=i*seg+(j+1)%seg; f.append((a,b,b+seg,a+seg))
    f.append(tuple(range(seg))[::-1]);o=(len(pts)-1)*seg;f.append(tuple(range(o,o+seg)))
    return Part(v,f,c,**k)
def cone(r,h,c='#888',seg=7,**k): return lathe([(r,0),(r*.5,h*.55),(.004,h)],seg,c,**k)
def rock(r,c='#777',sub=2,amp=.25,sq=(1,1,.75),seed=0,moss=None,**k):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); v=np.array([x.co[:] for x in bm.verts]);f=[tuple(l.vert.index for l in q.loops) for q in bm.faces]; bm.free()
    for i,p in enumerate(v):
        n=noise.noise(Vector(p*1.1+seed*3.7))+.5*noise.noise(Vector(p*2.6+seed)); v[i]=p*(1+amp*n)
        v[i]=np.sign(v[i])*np.minimum(abs(v[i]),.86)
    k.setdefault('smooth',False); P=Part(v*r*np.array(sq),f,c,jit=.1,**k)
    if moss:
        m=np.clip((v[:,2]-.35)*2.2,0,1)[:,None]; P.c=P.c*(1-m)+lin(moss)*m
    return P
def leaves(cen,rad,n,size,c1,c2,seed=0,droop=0.):
    """облако листвы со сферическими нормалями"""
    r=np.random.default_rng(seed); cen=np.array(cen,float); rad=np.array([rad]*3 if np.isscalar(rad) else rad,float)
    v=[];f=[];nn=[];cc=[];c1=lin(c1);c2=lin(c2)
    for i in range(n):
        d=r.normal(size=3); d/=np.linalg.norm(d); p=cen+d*rad*r.uniform(.72,1.05)
        t=np.cross(d,r.normal(size=3)); t/=np.linalg.norm(t); b=np.cross(d,t); t=t+d*r.uniform(-.5,.5); b=b+d*r.uniform(-.5,.2); b[2]-=droop
        s=size*r.uniform(.7,1.3); o=len(v)
        for q in((-.55,-.1),(0,-.62),(.55,-.1),(.3,.6),(-.3,.6)): v.append(p+(t*q[0]+b*q[1])*s); nn.append(d*.8+np.array([0,0,.35]))
        k=np.clip(.5+.5*d[2]+r.uniform(-.25,.25),0,1); cc+= [c1*(1-k)+c2*k]*5; f.append((o,o+1,o+2,o+3,o+4))
    P=Part(v,f,'#fff',n=np.array(nn)); P.c=np.array(cc); return P
def to_mesh(parts,name='m',ao=True,aorays=20,aodist=1.2):
    V=np.concatenate([p.v for p in parts]);C=np.concatenate([p.c for p in parts]);F=[];S=[];G=[];o=0;N=[];anyn=any(p.n is not None for p in parts)
    for p in parts:
        F+=[tuple(i+o for i in f) for f in p.f];S+=[p.smooth]*len(p.f);G+=[1 if p.glow else 0]*len(p.f);o+=len(p.v)
    me=bpy.data.meshes.new(name);me.from_pydata(V.tolist(),[],F);me.update()
    me.polygons.foreach_set('use_smooth',S);me.polygons.foreach_set('material_index',G)
    if ao:
        bvh=BVHTree.FromPolygons([tuple(x) for x in V],F); vn=np.zeros((len(V),3));me.vertices.foreach_get('normal',vn.ravel() if False else (tmp:=np.zeros(len(V)*3)));vn=tmp.reshape(-1,3)
        i=0
        for p in parts:
            if p.n is not None: vn[i:i+len(p.v)]=p.n
            i+=len(p.v)
        dirs=np.random.default_rng(1).normal(size=(aorays,3));dirs/=np.linalg.norm(dirs,axis=1)[:,None]
        glow=np.concatenate([np.full(len(p.v),p.glow) for p in parts])
        for i in range(len(V)):
            if glow[i]: continue
            n=vn[i];d=dirs*np.sign(dirs@n+1e-9)[:,None];org=Vector(V[i]+n*.015);h=0.
            for q in d:
                r=bvh.ray_cast(org,Vector(q),aodist)
                if r[0] is not None: h+=1-r[3]/aodist*.6
            C[i]*=1-.62*h/aorays
    a=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.ones(len(C))].ravel()); me.color_attributes.active_color=a; me.color_attributes.render_color_index=0
    for n_,e in(('vc',0),('glow',1)):
        m=bpy.data.materials.get(n_)
        if not m:
            m=bpy.data.materials.new(n_)
        me.materials.append(m)
    if anyn:
        nv=np.zeros((len(V),3));vn=np.zeros(len(V)*3);me.vertices.foreach_get('normal',vn);nv=vn.reshape(-1,3).copy();i=0
        flat={}
        ln=[]
        starts=np.cumsum([0]+[len(p.v) for p in parts]); 
        for p,s in zip(parts,starts):
            if p.n is not None: nn=p.n/np.linalg.norm(p.n,axis=1)[:,None]; nv[s:s+len(p.v)]=nn
        for pl in me.polygons:
            for l in pl.loop_indices:
                vi=me.loops[l].vertex_index; ln.append(nv[vi] if pl.use_smooth else pl.normal[:])
        me.normals_split_custom_set([tuple(x) for x in ln])
    ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob);return ob
def fuse(parts,vox=.035,ratio=.35,smooth=4):
    """сплавляет объёмы в единое тело, перенося цвет и веса"""
    ob=to_mesh(parts,'tmpf',ao=False); m=ob.modifiers.new('r','REMESH');m.mode='VOXEL';m.voxel_size=vox;m.use_smooth_shade=True
    s=ob.modifiers.new('s','SMOOTH');s.iterations=smooth;s.factor=.5
    d=ob.modifiers.new('d','DECIMATE');d.ratio=ratio
    me=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V=np.array([v.co[:] for v in me.vertices]);F=[tuple(p.vertices) for p in me.polygons]
    PV=[];PC=[];PB=[]
    for p in parts:
        # уплотняем выборку серединами граней
        fc=np.array([p.v[list(f)].mean(0) for f in p.f]);cc=np.array([p.c[list(f)].mean(0) for f in p.f])
        PV+=[p.v,fc];PC+=[p.c,cc];PB+=[p.bone]*(len(p.v)+len(fc))
    PV=np.concatenate(PV);PC=np.concatenate(PC);t=cKDTree(PV);dd,ii=t.query(V,k=10);w=1/(dd+.012)**2;w/=w.sum(1)[:,None]
    P=Part(V,F,'#fff');w3=w[:,:4]/w[:,:4].sum(1)[:,None];P.c=(PC[ii[:,:4]]*w3[:,:,None]).sum(1)
    P.w=[]
    for i in range(len(V)):
        q={}
        for j,x in zip(ii[i],w[i]): q[PB[j]]=q.get(PB[j],0)+x
        P.w.append(q)
    bpy.data.objects.remove(ob);return P
class Rig:
    def __init__(s,bones):
        # bones: name:(parent,head,tail)
        s.b=bones;ad=bpy.data.armatures.new('Rig');s.o=bpy.data.objects.new('Rig',ad);bpy.context.scene.collection.objects.link(s.o)
        bpy.context.view_layer.objects.active=s.o;bpy.ops.object.mode_set(mode='EDIT')
        for n,(p,h,t) in bones.items():
            e=ad.edit_bones.new(n);e.head=h;e.tail=t
            if p:e.parent=ad.edit_bones[p]
        bpy.ops.object.mode_set(mode='OBJECT')
        for pb in s.o.pose.bones: pb.rotation_mode='QUATERNION'
        s.R={b.name:b.matrix_local.to_3x3() for b in ad.bones}
        s.o.animation_data_create()
    def skin(s,parts,name,ao=True):
        ob=to_mesh(parts,name,ao,aodist=.6); i=0;gs={n:ob.vertex_groups.new(name=n) for n in s.b}
        for p in parts:
            if hasattr(p,'w'):
                for k,q in enumerate(p.w):
                    for b,x in q.items():
                        if x>.03: gs[b].add([i+k],x,'REPLACE')
            else: gs[p.bone].add(list(range(i,i+len(p.v))),1.,'REPLACE')
            i+=len(p.v)
        ob.parent=s.o;m=ob.modifiers.new('a','ARMATURE');m.object=s.o;return ob
    def anim(s,name,length,fn,keys=None,fps=30):
        """fn(t 0..1)->{bone:(rx,ry,rz) | bone:(rx,ry,rz,x,y,z)} повороты в осях модели"""
        act=bpy.data.actions.new(name);act.use_fake_user=True;s.o.animation_data.action=act;n=max(2,int(length*fps/2))
        ts=keys if keys else [i/n for i in range(n+1)]
        for t in ts:
            P=fn(t);fr=1+t*length*fps
            for bn in s.b:
                v=P.get(bn,(0,0,0));pb=s.o.pose.bones[bn];R=s.R[bn]
                Q=Euler([math.radians(a) for a in v[:3]],'XYZ').to_matrix()
                pb.rotation_quaternion=(R.inverted()@Q@R).to_quaternion();pb.keyframe_insert('rotation_quaternion',frame=fr)
                if len(v)>3 or bn==list(s.b)[0]:
                    l=v[3:] if len(v)>3 else (0,0,0);pb.location=R.inverted()@Vector(l);pb.keyframe_insert('location',frame=fr)
        s.o.animation_data.action=None
        for pb in s.o.pose.bones: pb.rotation_quaternion=(1,0,0,0);pb.location=(0,0,0)
def export(name,anim=False):
    bpy.context.scene.render.fps=30
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name+'.glb'),export_format='GLB',export_yup=True,export_apply=not anim,export_animations=anim,export_animation_mode='ACTIONS',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_materials='EXPORT',export_force_sampling=True,export_optimize_animation_size=True,export_skins=True,export_morph=False,export_tangents=False)
def lerpk(t,ks):
    """ks: [(t,pose)...] плавная интерполяция поз"""
    for (a,p),(b,q) in zip(ks,ks[1:]):
        if t<=b+1e-6:
            u=(t-a)/(b-a) if b>a else 1;u=max(0,min(1,u));u=u*u*(3-2*u);r={}
            for k in set(p)|set(q):
                x=np.zeros(6);y=np.zeros(6);pv=p.get(k,());qv=q.get(k,());x[:len(pv)]=pv;y[:len(qv)]=qv;r[k]=tuple(x+(y-x)*u)
            return r
    return ks[-1][1]
