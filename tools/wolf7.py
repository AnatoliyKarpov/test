# Волк заново: чистое тело поверх эскиза, пасть с зубами, развёртка, краска, скелет, веса
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,bmesh,numpy as np,math,cv2
from scipy.spatial import cKDTree
import ailook
HW=float(os.environ.get('HW','.9'));HF=float(os.environ.get('HF','.0035'));OUTD='/tmp/w/';ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def mkmesh(V,F,name='m'):
    me=bpy.data.meshes.new(name);me.from_pydata(np.asarray(V).tolist(),[],[tuple(int(i) for i in f) for f in F]);me.update();o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o);return o
def evald(o):
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=e.to_mesh();me.calc_loop_triangles();V=np.array([v.co for v in me.vertices]);T=np.array([t.vertices for t in me.loop_triangles]);e.to_mesh_clear();return V,T
def vnorm(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N=np.zeros_like(V)
    for k in range(3):np.add.at(N,T[:,k],n)
    return N/(np.linalg.norm(N,axis=1)[:,None]+1e-12)
def lap(V,T,k,it,mu=0.):
    from scipy.sparse import coo_matrix
    n=len(V);i=np.r_[T[:,0],T[:,1],T[:,2],T[:,1],T[:,2],T[:,0]];j=np.r_[T[:,1],T[:,2],T[:,0],T[:,0],T[:,1],T[:,2]];A=coo_matrix((np.ones(len(i)),(i,j)),(n,n)).tocsr();A.data[:]=1;d=np.array(A.sum(1)).ravel()+1e-9
    for _ in range(it):
        V=V+(A@V/d[:,None]-V)*k[:,None]
        if mu:V=V-(A@V/d[:,None]-V)*(k*mu)[:,None]
    return V
LIP=lambda y:np.interp(y,[-.50,-.475,-.45,-.425,-.402,-.38],[.158,.1585,.160,.1645,.177,.19])   # линия губ
MC=-.402 # угол рта
def straighten(P):
    P=P.copy();k=ss(-.24,-.345,P[:,1])*ss(-.02,.08,P[:,2]);a=math.radians(12.2)*k;x,y=P[:,0].copy(),P[:,1]+.30;P[:,0]=x*np.cos(a)+y*np.sin(a);P[:,1]=-.30-x*np.sin(a)+y*np.cos(a)
    ys=np.arange(-.50,-.33,.012);c=[]
    for q in ys:
        m=(np.abs(P[:,1]-q)<.012)&(P[:,2]>.13)&(P[:,2]<.24);c.append((P[m,0].min()+P[m,0].max())/2 if m.sum()>8 else np.nan)
    c=np.array(c);g=np.isfinite(c);f=np.polyfit(ys[g],c[g],2);print('середина морды',np.round(c,4));P[:,0]-=np.polyval(f,np.clip(P[:,1],-.5,-.33))*ss(-.24,-.34,P[:,1])*ss(-.02,.08,P[:,2]);return P
def warp(P):
    """пропорции: выше ноги, глубже грудь, подтянутый живот, шире лоб воротника"""
    P=P.copy();x,y,z=P[:,0].copy(),P[:,1].copy(),P[:,2].copy()
    g=ss(-.05,-.12,z);P[:,2]=z+np.minimum(0,z+.09)*.13                                # ноги длиннее
    bel=ss(-.10,-.02,-np.abs(y+.10)+.03)*0
    ch=np.exp(-((y+.10)/.10)**2)*ss(.02,-.06,z)*ss(.075,.03,np.abs(x))*ss(-.14,-.09,z);P[:,2]-=.022*ch     # грудь ниже
    tk=np.exp(-((y-.17)/.09)**2)*ss(.03,-.05,z)*ss(.09,.05,np.abs(x))*ss(-.13,-.08,z);P[:,2]+=.024*tk      # подтянутый живот
    b=ss(-.17,-.05,y)*ss(.36,.22,y)*ss(-.09,-.03,z);P[:,0]*=1-.07*b
    w=np.exp(-((y+.12)/.06)**2)*ss(.08,.12,z);P[:,2]+=.010*w                             # холка
    leg=ss(-.12,-.2,z)*ss(-.35,-.3,z);P[:,0]=np.where(True,P[:,0],0);return P
def hw(P):
    """голова волка: покатый лоб без провала, плавный переход в морду, скулы, тяжёлая челюсть, небольшие стоячие уши, раскосые глаза"""
    P=np.array(P,float);x,y,z=P[:,0].copy(),P[:,1].copy(),P[:,2].copy();ax=np.abs(x);sx=np.sign(x);hd=ss(-.29,-.36,y)*ss(.07,.14,z);G=lambda v,c,w:np.exp(-((v-c)/w)**2)
    # уши: меняется только сама раковина, череп под ней не трогаем
    e=ss(.298,.322,z)*ss(.030,.052,ax)*ss(-.42,-.39,y);h=np.maximum(0,z-.298);cx=np.interp(h,[0,.03,.07],[.066,.063,.054]);P[:,2]=z-e*h*.16;P[:,0]=np.where(e>0,sx*(ax+e*(cx+(ax-cx)*(1+.16*np.clip(h/.06,0,1))-ax)),x)
    # морда: шире и глубже оригинала, но сужается к носу
    m=ss(-.375,-.445,y)*hd;zc=np.interp(y,[-.50,-.46,-.42,-.38],[.178,.180,.186,.198]);nar=ss(-.455,-.505,y);P[:,0]*=1+(.27-.13*nar)*m+.07*G(y,-.385,.030)*G(z,.195,.05)*hd
    up=z>zc;P[:,2]+=(z-zc)*m*np.where(up,.05,.26)
    # лоб: заполнен провал между глаз, спинка носа ровная
    P[:,2]+=(.0085*G(y,-.398,.030)*G(ax,0,.034)+.0060*G(y,-.372,.030)*G(ax,0,.030)+.0050*G(y,-.432,.022)*G(ax,0,.020))*ss(.205,.235,z)*(1-e)
    P[:,1]-=.0045*G(y,-.400,.022)*G(ax,0,.032)*ss(.215,.24,z)
    # надбровья и скулы
    P[:,2]+=.0035*G(ax,.044,.014)*G(y,-.398,.016)*G(z,.262,.010);P[:,0]+=sx*.0075*G(y,-.372,.026)*G(z,.215,.024)*ss(.03,.05,ax)*hd
    P[:,0]*=1+.15*G(y,-.350,.032)*G(z,.175,.05)                                                    # щёки
    tip=ss(-.478,-.507,y)*hd;P[:,1]+=.008*tip
    ey=np.exp(-((ax-.048)/.018)**2-((y+.406)/.026)**2-((z-.247)/.013)**2);P[:,2]+=ey*(ax-.047)*.34;P[:,0]-=sx*.003*ey
    s_=1+.13*hd;c=np.array([0,-.325,.205]);P=c+(P-c)*s_[:,None];return P
def skull(V0,F):
    """после лепки лоб и спинка носа сглаживаются, глаза, губы, нос и уши остаются чёткими"""
    V=hw(V0);ax,y,z=np.abs(V0[:,0]),V0[:,1],V0[:,2];ey=np.exp(-(((ax-.048)/.017)**2+((y+.406)/.024)**2+((z-.247)/.012)**2)**1.5)
    k=.6*ss(-.485,-.470,y)*ss(-.30,-.335,y)*ss(.205,.225,z)*(1-ey)*(1-ss(.292,.312,z)*ss(.036,.052,ax));return lap(V,F,k,22)
def sculpt():
    bpy.ops.wm.read_factory_settings(use_empty=True);o,V,T,TL,uv,N,im=ailook.load('/home/claude/src/fal/m3/305_model_glb.glb');A=ailook.img(im[('Base Color','BSDF_PRINCIPLED')])[:,:,:3].copy()
    Q=np.array([[0,-1,0],[1,0,0],[0,0,1]]);V=V@Q.T;S=straighten(V);r=np.random.default_rng(0);P=S[T];ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);ar=ar*(1+6*(P.mean(1)[:,1]<-.3));n=2600000;t=r.choice(len(T),n,p=ar/ar.sum());b=r.random((n,2));q=b.sum(1)>1;b[q]=1-b[q];w=np.c_[1-b.sum(1),b]
    pt=(P[t]*w[:,:,None]).sum(1);u=(uv[TL[t]]*w[:,:,None]).sum(1);h,wd=A.shape[:2];c=A[(u[:,1]%1*h).astype(int)%h,(u[:,0]%1*wd).astype(int)%wd];fn=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]);fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-12
    return S,T,pt,c,fn[t]
def body(S,T,pt,cn):
    """единая гладкая поверхность: вокселизация, сглаживание, симметрия, прореживание"""
    from scipy import ndimage as nd;from skimage.measure import marching_cubes
    vox=.0032;pt=warp(pt);side=pt[:,0]<.002;pt=pt[side];cn=cn[side];pt=np.r_[pt,pt*[-1,1,1]];cn=np.r_[cn,cn*[-1,1,1]]
    lo=pt.min(0)-vox*8;n=np.ceil((pt.max(0)+vox*8-lo)/vox).astype(int);n[0]+=1-n[0]%2;lo[0]=-(n[0]//2+.0)*vox;ix=np.round((pt-lo)/vox).astype(int);G=np.zeros(n,bool);G[tuple(ix.T)]=True
    r=4;st=nd.generate_binary_structure(3,1);D=nd.binary_dilation(G,st,iterations=r);lb,k=nd.label(~D);out=lb==lb[0,0,0];F=~out;F=nd.binary_erosion(F,st,iterations=r)|G
    f=nd.gaussian_filter(F.astype(np.float32),.9);V,T,_,_=marching_cubes(f,.5);V=V*vox+lo;T=T[:,::-1];print('объём',len(V))
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components
    c=connected_components(coo_matrix((np.ones(len(T)*2),(np.r_[T[:,0],T[:,1]],np.r_[T[:,1],T[:,2]])),(len(V),)*2),False)[1];b=np.bincount(c).argmax();k=c==b;ix=np.cumsum(k)-1;T=ix[T[k[T[:,0]]]];V=V[k]
    # знак обхода: нормали наружу
    vol=np.einsum('ij,ij->i',V[T[:,0]],np.cross(V[T[:,1]],V[T[:,2]])).sum();T=T if vol>0 else T[:,::-1]
    V=lap(V,T,np.full(len(V),.5),4,1.02);tr=cKDTree(pt)
    for it in range(3): # вернуть рельеф головы и лап по эскизу
        N=vnorm(V,T);d,i=tr.query(V,k=24,distance_upper_bound=.012);ok=np.isfinite(d);i=np.where(ok,i,0);dt=np.einsum('nkj,nj->nk',cn[i],N)>.35;w=np.where(ok&dt,np.exp(-(np.where(ok,d,1)/.0035)**2),0);sw=w.sum(1);tg=np.where(sw[:,None]>1e-6,(pt[i]*w[:,:,None]).sum(1)/(sw[:,None]+1e-12),V);V=V+N*np.einsum('nj,nj->n',tg-V,N)[:,None]*.8;V=lap(V,T,np.full(len(V),.4),1,1.0)
    y,z=V[:,1],V[:,2];hd=ss(-.30,-.36,y)*ss(.02,.09,z);paw=ss(-.36,-.39,z)
    leg=ss(-.10,-.16,z)*(1-paw);k=np.clip(.62*(1-hd)*(1-paw)*(1-.62*leg)+.02,0,.62);V=lap(V,T,k,40,.0);y,z=V[:,1],V[:,2];nb=.62*ss(-.375,-.335,y)*ss(-.10,-.17,y)*ss(-.06,.0,z)*(1-ss(.24,.27,z)*ss(-.30,-.33,y));V=lap(V,T,nb,150,.0);V[:,0]=np.where(np.abs(V[:,0])<1e-4,0,V[:,0])
    # симметрия по чистой стороне (x<0)
    o=mkmesh(V,T,'b');me=o.data;bm=bmesh.new();bm.from_mesh(me);bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],dist=1e-5,plane_co=(0,0,0),plane_no=(1,0,0),clear_outer=True)
    for v in bm.verts:
        if abs(v.co.x)<2e-4:v.co.x=0
    bm.to_mesh(me);bm.free();g=o.vertex_groups.new(name='k')
    for v in me.vertices:
        y,z=v.co.y,v.co.z;h=float(ss(-.29,-.37,y)*ss(.05,.1,z));p=float(ss(-.36,-.39,z));g.add([v.index],float(np.clip(1-(.0+HW*h+.25*HW*p),0,1)),'REPLACE')
    m=o.modifiers.new('d','DECIMATE');m.ratio=6600/(2*len(me.polygons))*2;m.vertex_group='k';m.vertex_group_factor=HF;m2=o.modifiers.new('m','MIRROR');m2.merge_threshold=1e-4;m2.use_clip=True
    V,T=evald(o);q=V[T].mean(1);print('сетка',len(V),len(T),'голова',int(((q[:,1]<-.33)&(q[:,2]>.08)).sum()),'лапы',int((q[:,2]<-.37).sum()));return V,T
def cut(V,T):
    """разрез по линии губ: верхняя и нижняя челюсть расходятся, в углах рта общие вершины"""
    s=np.where(V[:,1]<MC+.004,V[:,2]-LIP(V[:,1]),1.);inr=(V[:,1]<MC)&(V[:,2]>.10);s=np.where(inr,s,np.where(V[:,1]<-.33,np.abs(V[:,2]-.18)+1.,1.))
    V=list(map(np.array,V));F=[];E={};up=lambda i:s[i]>=0;tag=[]
    f=lambda p:p[2]-float(LIP(p[1]))
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in E:
            A,B=V[a],V[b];lo,hi=0.,1.;fa=f(A)>0 if A[1]<MC else True;fb=f(B)>0 if B[1]<MC else True
            for _ in range(26):
                m=(lo+hi)/2;p=A+(B-A)*m;q=(f(p)>0) if p[1]<MC else True
                if q==fa:lo=m
                else:hi=m
            V.append(A+(B-A)*(lo+hi)/2);E[k]=len(V)-1
        return E[k]
    low=[]
    for t in T:
        u=[up(i) for i in t]
        if all(u):F.append(tuple(t));low.append(0);continue
        if not any(u):F.append(tuple(t));low.append(1);continue
        k=[i for i in range(3) if u[i]!=(sum(u)>=2)][0];a,b,c=t[k],t[(k+1)%3],t[(k+2)%3];ab,ac=mid(a,b),mid(a,c);F+=[(a,ab,ac),(ab,b,c),(ab,c,ac)];l=int(not u[k]);low+=[l,1-l,1-l]
    F=np.array(F);low=np.array(low);cutv=np.array(sorted(set(E.values())));V=np.array(V)
    # петля разреза: рёбра между верхними и нижними треугольниками
    nx={}
    es={}
    for t,l in zip(F,low):
        for i in range(3):es.setdefault((min(t[i],t[(i+1)%3]),max(t[i],t[(i+1)%3])),set()).add(int(l))
    ed=[e for e,l in es.items() if len(l)==2 and not(max(V[e[0]][1],V[e[1]][1])>MC-.0025 and min(V[e[0]][2],V[e[1]][2])<float(LIP(MC))-.0035)];adj={}
    for a,b in ed:adj.setdefault(a,[]).append(b);adj.setdefault(b,[]).append(a)
    ends=[v for v,q in adj.items() if len(q)==1];print('разрез: рёбер',len(ed),'концов',len(ends),V[ends].round(3).tolist())
    # самая длинная цепь
    best=[]
    for s0 in(ends or list(adj)[:1]):
        ch=[s0];pr=None
        while True:
            q=[w for w in adj[ch[-1]] if w!=pr and w not in ch]
            if not q:break
            pr=ch[-1];ch.append(q[0])
        if len(ch)>len(best):best=ch
    if V[best[0]][0]>0:best=best[::-1]
    print('цепь',len(best),V[best[0]].round(3),V[best[-1]].round(3));dup={};V=list(V)
    for v in best[1:-1]:V.append(V[v].copy());dup[v]=len(V)-1
    F2=[tuple(dup.get(i,i) for i in t) if l else tuple(t) for t,l in zip(F,low)];return np.array(V),np.array(F2),low,best,[dup.get(v,v) for v in best]
if __name__=='__main__':
    S,T,pt,c,cn=sculpt();V,F=body(S,T,pt,cn);V,F,low,lu,ll=cut(V,F);np.savez(OUTD+'body.npz',V=V,F=F,low=low,lu=lu,ll=ll,pt=pt.astype(np.float32),c=c.astype(np.float32),cn=cn.astype(np.float32));print(V.min(0),V.max(0))
