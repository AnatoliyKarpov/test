# Герой: анатомическая основа MakeHuman (CC0), своя кожа, волосы, одежда и броня, снятые с тела
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from creatures import *
import json as J_,cv2
MH=os.environ.get('MH','/home/claude/makehumancommunity/makehuman/makehuman/data/')
H_M=1.71   # рост: на 5% меньше прежнего
def nz_(v):v=np.array(v,float);return v/(np.linalg.norm(v)+1e-12)
def rotb(a,b):return np.array(Vector(a.tolist()).rotation_difference(Vector(b.tolist())).to_matrix())
class O:pass
def flat(L):
    o=[]
    for x in L:o+=flat(x) if isinstance(x,(list,tuple)) else [x]
    return o
def load():
    V=[];VT=[];F=[];FT=[];G=[];g=''
    for l in open(MH+'3dobjs/base.obj'):
        a=l.split()
        if not a:continue
        if a[0]=='v':V.append([float(x) for x in a[1:4]])
        elif a[0]=='vt':VT.append([float(x) for x in a[1:3]])
        elif a[0]=='g':g=a[1]
        elif a[0]=='f':q=[x.split('/') for x in a[1:]];F.append([int(x[0])-1 for x in q]);FT.append([int(x[1])-1 for x in q]);G.append(g)
    V=np.array(V)
    def tg(n,k):
        for l in open(MH+'targets/'+n+'.target'):
            a=l.split()
            if len(a)==4 and a[0]!='#':V[int(a[0])]+=k*np.array([float(x) for x in a[1:]])
    for n,k in(('macrodetails/caucasian-male-young',.72),('macrodetails/caucasian-male-old',.28),('macrodetails/universal-male-young-averagemuscle-averageweight',.32),('macrodetails/universal-male-young-maxmuscle-averageweight',.42),('macrodetails/universal-male-old-averagemuscle-averageweight',.26),
        ('nose/nose-hump-incr',.35),('nose/nose-scale-horiz-incr',.12),('chin/chin-width-incr',.3),('chin/chin-prominent-incr',.25),('eyebrows/eyebrows-trans-forward',.35),('eyebrows/eyebrows-trans-down',.3),('head/head-rectangular',.25),('mouth/mouth-scale-horiz-incr',.1),*[('expression/units/caucasian/eye-%s-closure'%q,.42) for q in('left','right')],*[('expression/units/caucasian/eyebrows-%s-down'%q,.45) for q in('left','right')],('expression/units/caucasian/mouth-compression',.15)):tg(n,k)
    m=O();m.V=np.c_[V[:,0],-V[:,2],V[:,1]]*.1;m.VT=np.array(VT);m.F=F;m.FT=FT;m.G=G
    sk=J_.load(open(MH+'rigs/default.mhskel'));m.jn={k:m.V[v].mean(0) for k,v in sk['joints'].items()};m.bn=sk['bones'];m.wt=J_.load(open(MH+'rigs/default_weights.mhw'))['weights'];return m
def bmap(m,b):
    n=b
    s=b[-1] if b[-2:] in('.L','.R') else ''
    q=b
    while q:
        if q=='jaw' or q.startswith('tongue'):return 'jaw'
        if q=='head':return 'head'
        q=m.bn[q]['parent'] if q in m.bn else None
    if b.startswith('finger'):return 'f%s%s.%s'%(b[6],b[8],s)
    if b.startswith('metacarpal') or b.startswith('wrist'):return 'hand.'+s
    if b.startswith('toe'):return 'toe.'+s
    for a,c in(('foot','foot.'),('lowerleg','legL.'),('upperleg','legU.'),('lowerarm02','twist.'),('lowerarm01','armL.'),('upperarm','armU.'),('clavicle','clav.'),('shoulder','clav.')):
        if b.startswith(a):return c+s
    if b.startswith('neck'):return 'neck'
    if b in('spine01','spine02') or b.startswith('breast'):return 'chest'
    if b in('spine03','spine04'):return 'spine'
    return 'hips'
def body():
    """тело в позе покоя (руки вниз), кости с именами из rig.py"""
    m=load();idx=sorted({i for f,g in zip(m.F,m.G) if g=='body' for i in f});rm={v:i for i,v in enumerate(idx)};V=m.V[idx];z0=V[:,2].min();s=H_M/(V[:,2].max()-z0);jj={k:(v-[0,0,z0])*s for k,v in m.jn.items()};V=(V-[0,0,z0])*s
    F=[[rm[i] for i in f] for f,g in zip(m.F,m.G) if g=='body'];FT=[f for f,g in zip(m.FT,m.G) if g=='body'];names=[];W=np.zeros((len(V),60))
    for b,L in m.wt.items():
        n=bmap(m,b)
        if n not in names:names.append(n)
        j=names.index(n)
        for v,w in L:
            if v in rm:W[rm[v],j]+=w
    W=W[:,:len(names)];W[W.sum(1)<1e-5,names.index('hips')]=1;W/=W.sum(1)[:,None]
    h=lambda b:jj[b+'____head'];t=lambda b:jj[b+'____tail'];mid=lambda v:np.array([0,v[1],v[2]])
    P=dict(hips=mid((h('upperleg01.L')+h('upperleg01.R'))/2)+[0,0,.03],spine=mid(h('spine04')),chest=mid(h('spine02')),neck=mid(h('neck01')),head=mid(h('head')),top=np.array([0,mid(h('head'))[1],H_M]))
    for a in'LR':
        P.update({'clav.'+a:h('clavicle.'+a),'armU.'+a:h('upperarm01.'+a),'armL.'+a:h('lowerarm01.'+a),'twist.'+a:h('lowerarm02.'+a),'hand.'+a:h('wrist.'+a),'fing.'+a:(h('finger3-1.'+a)+h('finger4-1.'+a))/2,'tip.'+a:t('finger3-3.'+a),'legU.'+a:h('upperleg01.'+a),'legL.'+a:h('lowerleg01.'+a),'foot.'+a:h('foot.'+a),'toe.'+a:h('toe2-1.'+a),'toee.'+a:t('toe2-3.'+a)})
        for f in'12345':
            for k in'123':P[f'f{f}{k}.{a}']=h(f'finger{f}-{k}.{a}')
            P[f'f{f}4.{a}']=t(f'finger{f}-3.{a}')
    # поза покоя
    I=np.eye(3);M={n:(I,np.zeros(3),np.zeros(3)) for n in('root','hips','spine','chest','neck','head','jaw')};Q=dict(P)
    def seg(n,a,b,par,tgt=None):
        r0,p,o=M[par];o_=r0@(P[a]-p)+o;d=r0@nz_(P[b]-P[a]);r=rotb(d,nz_(tgt(d)))@r0 if tgt else r0;M[n]=(r,P[a],o_);Q[a]=o_;Q[b]=r@(P[b]-P[a])+o_
    for a,x in(('L',1),('R',-1)):
        seg('clav.'+a,'clav.'+a,'armU.'+a,'chest',lambda d:d+np.array([0,0,-.10]));seg('armU.'+a,'armU.'+a,'armL.'+a,'clav.'+a,lambda d:[x*.17,.03,-1]);seg('armL.'+a,'armL.'+a,'hand.'+a,'armU.'+a,lambda d:[x*.075,-.13,-1]);M['twist.'+a]=(M['armL.'+a][0],P['twist.'+a],M['armL.'+a][0]@(P['twist.'+a]-P['armL.'+a])+Q['armL.'+a]);Q['twist.'+a]=M['twist.'+a][2]
        seg('hand.'+a,'hand.'+a,'fing.'+a,'armL.'+a,lambda d:[x*.02,-.15,-1]);seg('fing.'+a,'fing.'+a,'tip.'+a,'hand.'+a)
        for f in'12345':
            for k in'123':seg(f'f{f}{k}.{a}',f'f{f}{k}.{a}',f'f{f}{int(k)+1}.{a}','hand.'+a if k=='1' else f'f{f}{int(k)-1}.{a}')
        lx=lambda d:[d[0]*.35,d[1],d[2]];seg('legU.'+a,'legU.'+a,'legL.'+a,'hips',lx);seg('legL.'+a,'legL.'+a,'foot.'+a,'legU.'+a,lambda d:[x*.03,nz_(P['foot.'+a]-P['legL.'+a])[1],nz_(P['foot.'+a]-P['legL.'+a])[2]]);seg('foot.'+a,'foot.'+a,'toe.'+a,'legL.'+a,lambda d:nz_(P['toe.'+a]-P['foot.'+a])*[.35,1,1]);seg('toe.'+a,'toe.'+a,'toee.'+a,'foot.'+a,lambda d:nz_(P['toee.'+a]-P['toe.'+a])*[.3,1,1])
    VN=np.zeros_like(V)
    for j,n in enumerate(names):r,p,q=M[n];VN+=W[:,j:j+1]*((V-p)@r.T+q)
    dz=VN[:,2].min();cy=Q['hips'][1];VN-=[0,cy,dz];Q={k:np.array(v)-[0,cy,dz] for k,v in Q.items()}
    B={'root':(None,(0,0,0),(0,0,.2))};tt=lambda n,p,a,b:B.__setitem__(n,(p,tuple(Q[a]),tuple(Q[b])))
    tt('hips','root','hips','spine');tt('spine','hips','spine','chest');tt('chest','spine','chest','neck');tt('neck','chest','neck','head');tt('head','neck','head','top');jh=h('jaw')-[0,cy,dz];B['jaw']=('head',(0,*jh[1:]),(0,jh[1]-.09,jh[2]-.03))
    for a in'LR':
        tt('clav.'+a,'chest','clav.'+a,'armU.'+a);tt('armU.'+a,'clav.'+a,'armU.'+a,'armL.'+a);tt('armL.'+a,'armU.'+a,'armL.'+a,'hand.'+a);tt('twist.'+a,'armL.'+a,'twist.'+a,'hand.'+a);tt('hand.'+a,'armL.'+a,'hand.'+a,'fing.'+a);tt('fing.'+a,'hand.'+a,'fing.'+a,'tip.'+a)
        for f in'12345':
            for k in'123':tt(f'f{f}{k}.{a}','hand.'+a if k=='1' else f'f{f}{int(k)-1}.{a}',f'f{f}{k}.{a}',f'f{f}{int(k)+1}.{a}')
        tt('legU.'+a,'hips','legU.'+a,'legL.'+a);tt('legL.'+a,'legU.'+a,'legL.'+a,'foot.'+a);tt('foot.'+a,'legL.'+a,'foot.'+a,'toe.'+a);tt('toe.'+a,'foot.'+a,'toe.'+a,'toee.'+a)
    o=O();o.V=VN;o.V0=V;o.F=F;o.FT=FT;o.VT=m.VT;o.names=names;o.W=W;o.B=B;o.P=Q;o.M=M;o.m=m;off=np.array([0,cy,dz]);o.eye={a:(jj['eye.%s____head'%a]-off) for a in'LR'};o.mouth=(m.V[[i for f,g in zip(m.F,m.G) if g=='joint-mouth' for i in f]].mean(0)-[0,0,z0])*s-off
    tri=[];
    for f in F:tri+=[(f[0],f[1],f[2]),(f[0],f[2],f[3])] if len(f)==4 else [tuple(f)]
    o.T=np.array(tri);n=np.cross(VN[o.T[:,1]]-VN[o.T[:,0]],VN[o.T[:,2]]-VN[o.T[:,0]]);N=np.zeros_like(VN)
    for k in range(3):np.add.at(N,o.T[:,k],n)
    o.N=N/(np.linalg.norm(N,axis=1)[:,None]+1e-12);o.dom=np.array(names)[W.argmax(1)];o.bvh=BVHTree.FromPolygons([tuple(p) for p in VN],[tuple(t) for t in o.T.tolist()])
    nb=[set() for _ in VN]
    for f in F:
        for a,b in zip(f,f[1:]+f[:1]):nb[a].add(b);nb[b].add(a)
    o.nb=[np.array(list(q)) for q in nb];o.WD=[{names[j]:float(w[j]) for j in np.argsort(-w)[:5] if w[j]>.02} for w in W];return o
def tpar(b,n,p):
    a,c=np.array(b.B[n][1]),np.array(b.B[n][2]);return ((p-a)@(c-a))/((c-a)@(c-a))
def lapl(b,P,use,it,k=.5):
    I=np.nonzero(use)[0];L=[[j for j in b.nb[i] if use[j]] for i in I]
    for _ in range(it):
        Q=P.copy()
        for i,l in zip(I,L):
            if l:Q[i]=P[i]*(1-k)+P[l].mean(0)*k
        P=Q
    return P
def shell(b,sel,off,it,c,mat,rim=.004,mn=.75,fold=0,fs=1.,jit=.03,ss=None):
    """одежда снятая с тела: sel(i,p)->bool по вершинам, отступ off(p) или число, сглаживание it"""
    V=b.V;u=np.array([bool(sel(i,p)) for i,p in enumerate(V)]);fc=[f for f in b.F if all(u[i] for i in f)];use=np.zeros(len(V),bool)
    for f in fc:use[f]=True
    of=np.array([off(p) if callable(off) else off for p in V]);S=lapl(b,V,use,it) if it else V.copy();P=S+b.N*of[:,None]
    if it: # не проваливаемся внутрь тела
        d=np.einsum('ij,ij->i',P-V,b.N);P+=b.N*np.maximum(0,of*mn-d)[:,None];P=lapl(b,P,use,2,.4)
    if fold:
        for i in np.nonzero(use)[0]:p=V[i];w=noise.noise(Vector((p[0]*9*fs,p[1]*9*fs,p[2]*15*fs)))+.6*noise.noise(Vector((p[0]*22*fs,p[1]*22*fs+3,p[2]*34*fs)));P[i]+=b.N[i]*fold*(w+.25)
    E={}
    for f in fc:
        for a,d in zip(f,f[1:]+f[:1]):E[(a,d)]=1
    bd=[(a,d) for a,d in E if (d,a) not in E];I=np.nonzero(use)[0];rm={v:i for i,v in enumerate(I)};v=list(P[I]);f=[tuple(rm[i] for i in q) for q in fc];w=[b.WD[i] for i in I];n=len(v);rr={}
    if rim: # кромка с толщиной
        for a,d in bd:
            for q in(a,d):
                if q not in rr:rr[q]=len(v);v.append(P[q]-b.N[q]*max(rim,of[q]*.8));w.append(b.WD[q])
        f+=[(rm[d],rm[a],rr[a],rr[d]) for a,d in bd]
    R_=Part(np.array(v),f,c,mat=mat,jit=.006 if mat=='linen' else jit);R_.w=w;R_.edge=[(P[a],P[d],b.N[a],b.WD[a]) for a,d in bd];return R_
def trim(sh,r,c,mat='polish',lift=.3,sel=None):
    """бортик по краю оболочки"""
    v=[];f=[];w=[]
    for a,d,n,wd in sh.edge:
        if sel and not sel(a):continue
        t=nz_(d-a);s=np.cross(n,t);o=len(v)
        for p in(a-t*.001,d+t*.001):
            for k in range(6):an=k*1.047;v.append(p+n*r*lift+(n*math.cos(an)+s*math.sin(an))*r);w.append(wd)
        f+=[(o+k,o+(k+1)%6,o+6+(k+1)%6,o+6+k) for k in range(6)]
    if not v:return []
    P=Part(np.array(v),f,c,mat=mat);P.w=w;return [P]
def near(b,P):
    if not hasattr(b,'kt'):b.kt=cKDTree(b.V)
    return b.kt.query(P)[1]
def near_t(b,P):
    if not hasattr(b,'ktt'):b.ti=np.nonzero(np.isin(b.dom,['hips','spine','chest','legU.L','legU.R']))[0];b.ktt=cKDTree(b.V[b.ti])
    return b.ti[b.ktt.query(P)[1]]
def ray(b,o,d,out=True):
    """точка на поверхности тела по лучу из центра"""
    r=None;o=Vector(o.tolist());d=Vector(d.tolist());h=b.bvh.ray_cast(o,d,.6);last=None;c=0
    while h[0] is not None and c<6:last=h;o2=h[0]+d*.002;h=b.bvh.ray_cast(o2,d,.6-(o2-o).length);c+=1
    if last is None:return None
    return np.array(last[0]),np.array(last[1])
def loop(b,cen,ax,n=36,mx=.4,skip=()):
    ax=nz_(ax);u=nz_(np.cross(ax,[0,1,.01]));v=np.cross(ax,u);o=[]
    for i in range(n):
        a=i/n*6.2832;d=-v*math.cos(a)+u*math.sin(a);h=b.bvh.ray_cast(Vector(cen.tolist()),Vector(d.tolist()),mx);o.append((np.array(h[0]) if h[0] is not None else cen+d*.1,d))
    return o
def band(b,cen,ax,h,off,th,c,mat,n=36,bone=None,wv=0):
    """ремень или обруч: точный обхват тела"""
    ax=nz_(ax);A=loop(b,cen-ax*h/2,ax,n);C=loop(b,cen+ax*h/2,ax,n);v=[]
    for (p,d),(q,e) in zip(A,C):
        r1=max(np.linalg.norm(p-(cen-ax*h/2)),np.linalg.norm(q-(cen+ax*h/2)))+off;p0=cen-ax*h/2+d*r1;q0=cen+ax*h/2+d*r1;v+=[p0-d*th*.3,p0+d*th,q0+d*th,q0-d*th*.3]
    f=[]
    for i in range(n):
        j=(i+1)%n
        for k in range(3):f.append((i*4+k,j*4+k,j*4+k+1,i*4+k+1))
    P=Part(np.array(v),f,c,mat=mat,bone=bone);
    if bone is None:P.w=[b.WD[i] for i in (near_t if abs(cen[0])<.03 and cen[2]<1.25 else near)(b,P.v)]
    return P
def rig_w(P,b,k=1):P.w=[b.WD[i] for i in (near_t if abs(P.v[:,0].mean())<.16 and .7<P.v[:,2].mean()<1.15 else near)(b,P.v)];return P
def strands(b,pts,L,w,c1,c2,flow,lift=.012,seg=4,seed=0,curl=.2,mat='plain',tip=.25):
    """пряди, лежащие по поверхности"""
    q=np.random.default_rng(seed);v=[];f=[];cc=[];ww=[];a1,a2=lin(c1),lin(c2)
    for i,p0 in pts:
        n=b.N[i];p=np.array(p0);l=(L(p) if callable(L) else L)*q.uniform(.7,1.25);W_=w*q.uniform(.7,1.3);k=q.uniform(0,1);col=a1*(1-k)+a2*k;o=len(v);d=nz_(np.array(flow(p,n),float)+q.normal(size=3)*curl);lf=lift*q.uniform(.3,1.2);wd=b.WD[i]
        for j in range(seg+1):
            t=j/seg;h=b.bvh.find_nearest(Vector(p.tolist()));hp,hn=np.array(h[0]),np.array(h[1]);s=nz_(np.cross(hn,d));wj=W_*(1-t**2*(1-tip));pp=hp+hn*(lf*(.25+math.sin(min(1,t*1.3)*2.2))+.001);v+=[pp-s*wj,pp+hn*wj*.5,pp+s*wj];g_=.42+.75*t;cc+=[col*g_*.72,col*g_*1.25,col*g_*.72];ww+=[wd]*3
            d=nz_(np.array(flow(p,hn),float)*.35+d*.65);d=nz_(d-hn*(d@hn));p=hp+d*l/seg
        for j in range(seg):
            for u in(0,1):f.append((o+j*3+u,o+j*3+u+1,o+j*3+u+4,o+j*3+u+3))
    P=Part(np.array(v),f,'#fff',mat=mat);P.c=np.clip(np.array(cc),0,1);P.w=ww;return P
def pick(b,sel,n,seed=0):
    q=np.random.default_rng(seed);T=b.T;C=b.V[T].mean(1);m=np.array([bool(sel(p)) for p in C]);a=np.linalg.norm(np.cross(b.V[T[:,1]]-b.V[T[:,0]],b.V[T[:,2]]-b.V[T[:,0]]),axis=1)*m
    if a.sum()==0:return []
    k=q.choice(len(T),n,p=a/a.sum());r=q.random((n,2));z=r.sum(1)>1;r[z]=1-r[z];p=b.V[T[k,0]]*(1-r.sum(1))[:,None]+b.V[T[k,1]]*r[:,:1]+b.V[T[k,2]]*r[:,1:];return list(zip(T[k,0],p))
# ================= кожа =================
def skin_tex(b,S=2048):
    V0=b.V;uv=b.VT;pos=np.zeros((S,S,3),np.float32);nr=np.zeros((S,S,3),np.float32);hit=np.zeros((S,S),bool)
    keep=[i for i,f in enumerate(b.F) if any(b.dom[j] in('head','jaw','neck','chest') or b.dom[j][:2] in('ha','tw') or b.dom[j][0]=='f' and b.dom[j][1].isdigit() for j in f)]
    for i in keep:
        f=b.F[i];t=b.FT[i];tr=[(0,1,2),(0,2,3)] if len(f)==4 else [(0,1,2)]
        for q in tr:
            P=np.array([uv[t[k]] for k in q])*S;P[:,1]=S-P[:,1];x0,y0=np.floor(P.min(0)).astype(int)-1;x1,y1=np.ceil(P.max(0)).astype(int)+2;x0=max(0,x0);y0=max(0,y0);x1=min(S,x1);y1=min(S,y1)
            if x1<=x0 or y1<=y0:continue
            yy,xx=np.mgrid[y0:y1,x0:x1];d=(P[1,1]-P[2,1])*(P[0,0]-P[2,0])+(P[2,0]-P[1,0])*(P[0,1]-P[2,1])
            if abs(d)<1e-9:continue
            a=((P[1,1]-P[2,1])*(xx+.5-P[2,0])+(P[2,0]-P[1,0])*(yy+.5-P[2,1]))/d;c=((P[2,1]-P[0,1])*(xx+.5-P[2,0])+(P[0,0]-P[2,0])*(yy+.5-P[2,1]))/d;g=1-a-c;m=(a>-.04)&(c>-.04)&(g>-.04)
            if not m.any():continue
            w=np.stack([a[m],c[m],g[m]],1);ids=[f[k] for k in q];pos[y0:y1,x0:x1][m]=w@V0[ids];nr[y0:y1,x0:x1][m]=w@b.N[ids];hit[y0:y1,x0:x1][m]=True
    p=pos;X,Y,Z=p[...,0],p[...,1],p[...,2];q=np.random.default_rng(2);ns=lambda s,sd:cv2.GaussianBlur(np.random.default_rng(sd).normal(size=(S,S)).astype(np.float32),(0,0),s)/(.28/s)
    G=lambda c,r:np.exp(-(((X-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2));eL,eR=b.eye['L'],b.eye['R'];mo=b.mouth;hz=eL[2]
    face=V0[np.isin(b.dom,['head','jaw'])];mid=face[abs(face[:,0])<.012];nt=mid[(mid[:,2]<hz-.012)&(mid[:,2]>mo[2]+.012)];nt=nt[nt[:,1].argmin()];mz=mid[(mid[:,2]>nt[2]-.05)&(mid[:,2]<nt[2]-.018)];b.nose=nt;lip=mid[(mid[:,2]<nt[2]-.016)&(mid[:,2]>nt[2]-.055)];mo=np.array([0,nt[1]+.019,nt[2]-.0305]);b.mouth=mo;b.lipz=mo[2];b.chin=mid[mid[:,1]<nt[1]+.045][:,2].min();b.fy=nt[1]
    base=np.array([.83,.625,.51]);C=np.ones((S,S,3),np.float32)*base;C*=(1+.035*ns(26,1)+.03*ns(7,2)+.022*ns(2.2,3))[...,None]
    red=np.zeros((S,S),np.float32)
    for c,r,a in((nt+[0,.01,0],(.022,.03,.022),.75),(eL+[.012,-.0,-.042],(.026,.05,.022),.62),(eR+[-.012,-.0,-.042],(.026,.05,.022),.62),((.079,eL[1]+.1,hz-.02),(.014,.05,.04),.7),((-.079,eL[1]+.1,hz-.02),(.014,.05,.04),.7),((0,nt[1]+.02,b.chin+.01),(.025,.03,.016),.25),((0,nt[1]+.02,hz+.055),(.05,.04,.025),.2)):red+=a*G(c,r)
    red+=np.isfinite(red)*.0;red*=1+.25*ns(5,5);kn=np.zeros((S,S),np.float32)
    for a in'LR':
        for f in'2345':
            for k in'12':kn+=.8*G(b.P[f'f{f}{k}.{a}'],(.011,.011,.011))
    red+=np.clip(kn,0,1);C*=1-np.clip(red,0,1.2)[...,None]*np.array([.03,.21,.235])
    C*=1-.10*np.clip(ns(9,6)*G((0,nt[1]+.05,hz-.01),(.07,.07,.09)),0,1)[...,None]  # пигмент
    fk=(np.random.default_rng(7).random((S,S))>.99965).astype(np.float32);fk=np.clip(cv2.GaussianBlur(fk,(0,0),1.7)*14,0,1);C*=1-(.22*fk*np.clip(G((0,nt[1]+.04,hz-.02),(.09,.07,.06))+.25,0,1))[...,None]*np.array([.6,.9,1.])
    # глазницы, губы, щетина
    for e in(eL,eR):C*=1-.30*G(e+[0,-.012,.0],(.021,.025,.0125))[...,None]*np.array([.75,1.,.92]);C*=1-.20*G(e+[0,-.01,-.019],(.017,.025,.006))[...,None]*np.array([.8,1.,.85]);C*=1-.5*np.exp(-((np.hypot((X-e[0])/.0148,(Z-e[2]-.001)/.0068)-1)/.16)**2)[...,None]*(Y<e[1]+.004)[...,None]*np.array([.8,1.,1.])
    lw=.0255;u=np.clip(X/lw,-1,1);lipc=mo[2]+0*u;up=.0078*(1-u**2)**.7*(1-.22*np.exp(-(X/.0035)**2));lo=.0098*(1-u**2)**.62;dz=Z-lipc;lm=np.where(dz>0,1-dz/np.maximum(up,1e-4),1+dz/np.maximum(lo,1e-4));lm=np.clip(lm*3.5,0,1)*(np.abs(X)<lw)*(Y<nt[1]+.05);C=C*(1-lm[...,None])+C*lm[...,None]*np.array([.80,.56,.56]);C*=1-.62*np.exp(-(dz/.0011)**2)[...,None]*((np.abs(X)<lw*1.02)&(Y<nt[1]+.05))[...,None]
    jawm=np.clip((nt[2]-.012-Z)/.012,0,1)*np.clip((Z-(b.chin-.045))/.02,0,1)*np.clip((nt[1]+.105-Y)/.02,0,1);stub=np.clip(np.random.default_rng(8).random((S,S))*1.0-.35,0,1);stub=cv2.GaussianBlur(stub.astype(np.float32),(0,0),.7);b_=jawm*(1-lm)*(.34+.4*stub);C*=1-b_[...,None]*np.array([.62,.66,.7])
    sc=np.clip((Z-(hz+.062)-.25*np.maximum(0,Y-(nt[1]+.03))*-1.3)/.008,0,1)*0+np.clip(((Z-hz)*1.0+(Y-nt[1])*.95-.099)/.009,0,1)*(Z>hz-.045);C=C*(1-.78*sc[...,None]*np.array([.85,.95,1.]))
    # складки: лоб, уголки глаз, от носа ко рту
    H_=np.zeros((S,S),np.float32)
    for k,zz in enumerate((.040,.049,.058)):H_-=.9*np.exp(-((Z-hz-zz-.004*np.cos(X*38+k))/.0011)**2)*np.exp(-(X/.036)**4)*(Y<nt[1]+.06)
    for sg in(1,-1):
        H_-=1.0*np.exp(-((X*sg-(.006+.0*Z))/.0011)**2)*np.exp(-((Z-hz-.02)/.009)**2)*(Y<nt[1]+.05)
        a=X*sg;t=(nt[2]-Z)/.045;ln=.0195+.013*np.clip(t,0,1);H_-=1.6*np.exp(-((a-ln)/.0019)**2)*np.clip(t*4,0,1)*np.clip((1.05-t)*3,0,1)*(Y<nt[1]+.06)
        for k in(-1,0,1):H_-=.7*np.exp(-((Z-hz+.003-(a-.047)*k*.55)/.0010)**2)*np.exp(-((a-.053)/.0055)**2)*(Y<nt[1]+.09)
        for zz in(-.017,-.021):H_-=.7*np.exp(-((Z-hz-zz-((a-.032)/.02)**2*.004)/.0011)**2)*np.exp(-((a-.032)/.014)**2)*(Y<nt[1]+.07)
    H_*=1+.4*ns(3,9);C*=(1+.13*np.clip(H_,-1.6,0))[...,None]
    # поры и мелкий рельеф
    a,c_=np.random.default_rng(10).normal(size=(2,S,S)).astype(np.float32);po=cv2.GaussianBlur(a,(0,0),1.15)*3.2;po=-np.clip(-po-.55,0,2);hh=H_*2.2+po*.35+ns(2.,11)*.05+ns(6,12)*.03-(1-lm)*0+lm*np.sin(X*2600+ns(6,13))*.16;hh=cv2.GaussianBlur(hh.astype(np.float32),(0,0),.8);C*=(1+.06*np.clip(po,-1,0))[...,None]
    gx=cv2.Sobel(hh,cv2.CV_32F,1,0,ksize=3)*.42;gy=cv2.Sobel(hh,cv2.CV_32F,0,1,ksize=3)*.42;N=np.dstack([-gx,gy,np.ones_like(gx)]);N/=np.linalg.norm(N,axis=2,keepdims=True)
    # затенение впадин
    vt=np.zeros(len(b.V));dirs=np.random.default_rng(1).normal(size=(48,3));dirs/=np.linalg.norm(dirs,axis=1)[:,None]
    for i in np.unique([j for k in keep for j in b.F[k]]):
        n=b.N[i];h=0.;o_=Vector((b.V[i]+n*.0012).tolist())
        for d in dirs:
            d=d*np.sign(d@n+1e-9);r=b.bvh.ray_cast(o_,Vector(d.tolist()),.05)
            if r[0] is not None:h+=1-r[3]/.05*.7
        vt[i]=h/48
    ao=np.zeros((S,S),np.float32)
    for i in keep:
        f=b.F[i];P=np.array([b.VT[t] for t in b.FT[i]])*S;P[:,1]=S-P[:,1];cv2.fillConvexPoly(ao,np.round(P).astype(np.int32),float(vt[f].mean()))
    ao=cv2.GaussianBlur(ao,(0,0),5);C*=(1-.55*np.clip(ao,0,1))[...,None]*np.array([1,.97,.95])+np.array([.0,.0,.0])
    C[~hit]=base*.85;d=cv2.distanceTransform((~hit).astype(np.uint8),cv2.DIST_L2,5);I=cv2.inpaint((np.clip(C,0,1)*255).astype(np.uint8),((~hit)&(d<14)).astype(np.uint8),3,cv2.INPAINT_TELEA);rough=np.clip(.58+.05*ns(8,14)-.12*G(nt,(.02,.03,.03))-.14*lm+.1*b_-.05*G((0,nt[1]+.03,hz+.05),(.04,.03,.02)),.25,.95)
    os.makedirs('/tmp/s',exist_ok=True);D_=OUT+'/';cv2.imwrite(D_+'player_a.webp',I[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,92]);cv2.imwrite(D_+'player_n.webp',((N*.5+.5)[...,::-1]*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,92]);R3=np.dstack([np.ones_like(rough)*.0,rough,np.clip(red,0,1)]);cv2.imwrite(D_+'player_r.webp',cv2.resize((R3*255).astype(np.uint8),(1024,1024),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,90])
# ================= движение: пальцы, предплечье =================
class RigF(Rig):
    def skin(s,parts,name,ao=True):
        parts=[p for p in flat(parts) if p is not None and len(p.v)]
        for p in parts:
            if not hasattr(p,'w') and p.bone is None:rig_w(p,s.bd)
        return super().skin(parts,name,ao)
    def anim(s,name,length,fn,keys=None,fps=30):
        ax={a:nz_(np.array(s.b['hand.'+a][1])-np.array(s.b['twist.'+a][1])) for a in'LR'}
        def g(t):
            P=dict(fn(t))
            for a,x in(('L',1),('R',-1)):
                v=np.zeros(3);q=P.get('fing.'+a,());v[:min(3,len(q))]=q[:3];c=abs(v[1])
                for f,sp in(('2',5),('3',1.5),('4',-1.5),('5',-5)):
                    o=max(0,1-c/40)
                    for k,m in(('1',1.12),('2',1.45),('3',1.)):P[f'f{f}{k}.{a}']=(v[0]*(.35)+(sp*o if k=='1' else 0),v[1]*m*(1+.03*(int(f)-3)),0)
                for k,m in(('1',.34),('2',.5),('3',.55)):P[f'f1{k}.{a}']=(-c*.28 if k=='1' else 0,v[1]*m,-x*c*.32 if k=='1' else 0)
                h=P.get('hand.'+a)
                if h is not None:
                    Q=Euler([math.radians(z) for z in h[:3]],'XYZ').to_quaternion();tw=2*math.atan2(np.array([Q.x,Q.y,Q.z])@ax[a],Q.w);tw=(tw+math.pi)%(2*math.pi)-math.pi;P['twist.'+a]=m2e(np.array(Matrix.Rotation(tw*.55,3,Vector(ax[a].tolist()))))
            return P
        super().anim(name,length,g,keys,fps)
from rig import m2e,rx,ry,rz
def player():
    reset();b=body();skin_tex(b);B=b.B;V=b.V;dom=b.dom;NM=b.names;hd=np.isin(dom,['head','jaw']);hz=b.eye['L'][2];HC=V[hd];hc=np.array([0,(HC[:,1].min()+HC[:,1].max())/2+.006,hz+.02]);zw=B['spine'][1][2]+.035;zs=B['armU.L'][1][2];zh=B['legU.L'][1][2]
    # кости подола и плаща
    n8=8
    for i in range(n8):
        a=i/n8*6.2832;d=np.array([math.sin(a),-math.cos(a)*.82,0]);p0=np.array([0,.0,zh+.03])+d*.155;p1=p0+d*.03+[0,0,-.17];p2=p1+d*.02+[0,0,-.17];B[f'sk{i}a']=('hips',tuple(p0),tuple(p1));B[f'sk{i}b']=(f'sk{i}a',tuple(p1),tuple(p2))
    cy=V[(dom=='chest')&(V[:,2]>zs-.12)][:,1].max()+.03
    for i,x in enumerate((-.12,0,.12)):
        p=np.array([x*.7,cy,zs+.045])
        for k in'abcd':q=p+[x*.12,.022,-.27 if k!='a' else -.2];B[f'cp{i}{k}']=('chest' if k=='a' else f'cp{i}{chr(ord(k)-1)}',tuple(p),tuple(q));p=q
    R=RigF(B);R.bd=b;SK=lambda P,n:R.skin([p for p in flat(P) if p],n)
    L_=lambda n:np.isin(dom,[n+'.L',n+'.R']);arm=L_('armU')|L_('armL')|L_('twist');hand=L_('hand')|np.array([d[0]=='f' and d[1].isdigit() for d in dom]);leg=L_('legU')|L_('legL');foot=L_('foot')|L_('toe');tors=np.isin(dom,['hips','spine','chest'])|L_('clav')
    each=lambda f:flat([f(a,x) for a,x in(('L',1),('R',-1))]);at_=lambda n,t=0,o=(0,0,0):at(B,n,o,t);sd=lambda i:'L' if V[i][0]>0 else 'R'
    ta=lambda i:tpar(b,'armU.'+sd(i),V[i]);tl=lambda i:tpar(b,'armL.'+sd(i),V[i]);tu=lambda i:tpar(b,'legU.'+sd(i),V[i]);ts=lambda i:tpar(b,'legL.'+sd(i),V[i])
    # ---- кожа ----
    vis=[k for k,f in enumerate(b.F) if any(hd[j] or dom[j]=='neck' or hand[j] or dom[j][:5]=='twist' or dom[j]=='chest' and V[j][2]>zs+.0 for j in f)];ids=sorted({j for k in vis for j in b.F[k]});rm={v:i for i,v in enumerate(ids)};sk=Part(V[ids],[tuple(rm[j] for j in b.F[k]) for k in vis],'#ffffff',jit=0,mat='plain');sk.w=[b.WD[i] for i in ids];sk.uvl=np.array([b.VT[t]*1. for k in vis for t in b.FT[k]])
    ey=[]
    for a in'LR':
        e=b.eye[a];front=V[hd&(np.hypot(V[:,0]-e[0],V[:,2]-e[2])<.012)][:,1].min();r=.0122;c=np.array([e[0],front+r+.0046,e[2]])
        s_=ell(r,'#c9bdb4',24,20,bone='head',mat='gloss',jit=0);s_.v=s_.v[:,[0,2,1]]*[1,-1,1];u=np.hypot(s_.v[:,0],s_.v[:,2])/r;fr=s_.v[:,1]<0
        for k in range(len(s_.v)):
            if fr[k]:s_.c[k]=lin('#050404') if u[k]<.18 else lin('#4f6f7d') if u[k]<.44 else lin('#15242b') if u[k]<.55 else lin('#d8cbc2')*(1-.75*max(0,u[k]-.55))
        ey+=[s_.tr(c),ell(.0017,'#ffffff',6,5,bone='head',glow=True).tr(c+[.0035,-r-.0002,.0042])]
    shirt=shell(b,lambda i,p:(tors[i] or arm[i] and (dom[i][:5]!='twist' or tpar(b,'twist.'+sd(i),p)<.8) or dom[i]=='neck' and p[2]<B['neck'][1][2]+.02) and p[2]>zh-.02,.0055,2,'#d9ceb8','linen',fold=.0012)
    trs=shell(b,lambda i,p:(leg[i] or dom[i]=='hips') and p[2]<zw+.04 and not(L_('legL')[i] and ts(i)>.72),lambda p:.010,4,'#57483a','linen',fold=.0045,fs=.8)
    boot=shell(b,lambda i,p:foot[i] or L_('legL')[i] and ts(i)>.42,.0125,9,'#4a3322','leather',fold=.0015);sole=[]
    for a in'LR':
        m=(np.isin(dom,['foot.'+a,'toe.'+a]))&(V[:,2]<.04);Q=V[m];y0,y1=Q[:,1].min()-.012,Q[:,1].max()+.012;xc=lambda y:(lambda q:((q[:,0].min()+q[:,0].max())/2,(q[:,0].max()-q[:,0].min())/2+.012))(Q[abs(Q[:,1]-y)<.03]);v=[];Y=np.linspace(y0,y1,13)
        for sg in(1,-1):
            for k,y in enumerate(Y if sg>0 else Y[::-1]):c,w=xc(np.clip(y,y0+.03,y1-.03));t=abs((y-(y0+y1)/2)/((y1-y0)/2));v.append((c+sg*w*max(0,1-t**5)**.5,y))
        n=len(v);S_=Part([(x,y,-.004) for x,y in v]+[(x,y,.016) for x,y in v],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],'#2a1d14',mat='leather',smooth=False);sole.append(rig_w(S_,b))
    wr=[]
    for a in'LR':
        wr+=[band(b,at_('legL.'+a,.45+.105*k),np.array(B['legL.'+a][2])-np.array(B['legL.'+a][1])+np.array([.03*(-1)**k,.05*(-1)**k,0]),.016,.0155,.005,'#7a5a3a','leather',22) for k in range(5)]+[band(b,at_('twist.'+a,.72),np.array(B['hand.'+a][1])-np.array(B['twist.'+a][1]),.022,.008,.004,'#6b4a2f','leather',20)]
    belt=[band(b,np.array([0,.01,zw-.015]),[0,0,1],.045,.0125,.006,'#4a2f1c','leather',44)]
    R.skin([sk]+ey+[shirt,trs,boot]+sole,'body',ao=True);R.skin(wr,'wraps')
    # ---- волосы, борода, брови ----
    up=lambda p,n:np.array([p[0]*2.2,.85,.18 if p[2]>hz+.06 else -.75]);sc=lambda p:(p[2]-hz)+(p[1]-b.fy)*.95>.103 and p[2]>hz-.055 and not(p[2]<hz+.012 and p[1]<hc[1]+.012) and p[1]>b.fy+.022
    jl=lambda p:p[2]<b.nose[2]-.010 and p[2]>b.chin-.022 and p[1]<b.fy+.100 and not(abs(p[2]-b.lipz+.0005)<.0095 and abs(p[0])<.027) and not (p[2]>b.lipz+.004 and .032<abs(p[0])<.055 and p[1]<b.fy+.06)
    hair=[shell(b,lambda i,p:hd[i] and sc(p),.0075,2,'#2a190e','plain',rim=.004)]+[strands(b,pick(b,sc,2500,1),lambda p:.075 if p[2]>hz+.03 else .055,.0026,'#38220f','#7a5230',up,.0125,4,1,.13),strands(b,pick(b,sc,900,2),.055,.0032,'#2a190e','#4a2f1a',up,.008,3,2,.12)]
    beard=[shell(b,lambda i,p:hd[i] and jl(p) and p[2]<b.lipz-.012,.0055,1,'#2e1b0e','plain',rim=.003),strands(b,pick(b,jl,2700,3),lambda p:.013+.026*max(0,min(1,(b.lipz-.012-p[2])/.03)),.00140,'#3a2210','#8a5a32',lambda p,n:np.array([p[0]*3,-.25,-1.]) if p[2]<b.lipz+.006 else np.array([np.sign(p[0])*.85,-.05,-.55]),.0062,3,3,.20),strands(b,pick(b,lambda p:jl(p) and p[2]>b.lipz+.007 and abs(p[0])<.034,900,8),.021,.0011,'#3a2210','#8a5a32',lambda p,n:np.array([np.sign(p[0])*.9,-.05,-.6]),.006,3,8,.12),strands(b,pick(b,lambda p:abs((p[2]-hz-.0205)-.0045*math.cos((abs(p[0])-.03)*95))<.0036 and .0125<abs(p[0])<.0475 and p[1]<b.fy+.055,330,4),.0125,.0011,'#2e1b0f','#5f3d22',lambda p,n:np.array([np.sign(p[0]),.1,.25]),.0022,2,4,.15)]
    R.skin(hair,'hair',ao=False);R.skin(beard,'beard',ao=False)
    # ---- подол ----
    def skirt(off,L,c,mat,cols=56,rows=8,flare=.05,fold=.017,nf=11,z0=None,edge=None,slit=False,jag=None):
        z0=z0 or zw-.016;A=loop(b,np.array([0,.008,z0]),[0,0,1],cols);RR=[];v=[]
        for j in range(rows+1):
            zz=z0-L*j/rows;rr_=np.array([np.linalg.norm(p-[0,.008,zz]) for p,_ in loop(b,np.array([0,.008,zz]),[0,0,1],cols)]) if zz>zh-.035 else RR[-1]
            rr_=np.max([np.roll(rr_,k) for k in(-2,-1,0,1,2)],0);rr_=(np.roll(rr_,1)+rr_+np.roll(rr_,-1))/3;RR.append(rr_ if not RR else np.maximum(RR[-1],np.minimum(rr_,.21)));w=[];f=[]
        for j in range(rows+1):
            t=j/rows
            for i,(p,d) in enumerate(A):
                a=i/cols*6.2832;r=RR[j][i];rr=r+off+.006*min(1,t*5)+flare*t*t+fold*t*(math.sin(a*nf)+.5*math.sin(a*nf*2.3+1));q=np.array([0,.008,z0])+d*rr;q[2]=z0-L*t*(1-.02*math.sin(a*nf+1))-(jag(i) if jag and j==rows else 0)
                # не резать бёдра
                for s_ in('LR' if t>.12 else ''):
                    c_=at_('legU.'+s_,np.clip((B['legU.'+s_][1][2]-q[2])/(B['legU.'+s_][1][2]-B['legU.'+s_][2][2]),0,1));e=q[:2]-c_[:2];l=np.linalg.norm(e)
                    if l<.100+off*.6:q[:2]+=e/(l+1e-6)*(.100+off*.6-l)*min(1,(t-.12)*3.5)
                v.append(q);k=(a/6.2832*n8)%n8;i0=int(k)%n8;u=k-int(k);W={}
                h_=max(0,1-t*2.4);l_=min(1-h_,(.90 if q[1]<.03 else .55)*min(1,t*2.2));s2=1-h_-l_;[W.__setitem__(kk,W.get(kk,0)+h_*vv) for kk,vv in b.WD[near_t(b,q[None])[0]].items()];lx=np.clip(q[0]/.11+.5,0,1)
                for lg,lw_ in(('legU.L',lx),('legU.R',1-lx)):W[lg]=W.get(lg,0)+l_*lw_
                for ii,uu in((i0,1-u),((i0+1)%n8,u)):
                    kb=np.clip((t-.45)/.35,0,1);W[f'sk{ii}a']=W.get(f'sk{ii}a',0)+s2*uu*(1-kb);W[f'sk{ii}b']=W.get(f'sk{ii}b',0)+s2*uu*kb
                w.append(W)
        for j in range(rows):
            for i in range(cols):
                if slit and j>0 and i in(cols//2,):continue
                q=(i+1)%cols;f.append((j*cols+i,j*cols+q,(j+1)*cols+q,(j+1)*cols+i))
        n_=np.cross(np.array(v[f[3][1]])-v[f[3][0]],np.array(v[f[3][2]])-v[f[3][0]]);f=f if n_[:2]@np.array(v[f[3][0]])[:2]>0 else [q[::-1] for q in f]
        P=Part(np.array(v),f,c,mat=mat,jit=.006);P.w=w;o=[P]
        if edge:
            for lo,hi in((rows-.55,rows+.02),):
                E_=Part([],[],edge[0]) if 0 else None
            vv=[];ww=[];ff=[]
            for jj in(rows-1,rows):
                for i in range(cols):
                    a_=np.array(v[(rows-1)*cols+i]);c_=np.array(v[rows*cols+i]);q=a_+(c_-a_)*(.62 if jj==rows-1 else 1.02);d=nz_(np.array([q[0],q[1],0]));vv.append(q+d*.0035);ww.append(w[rows*cols+i])
            ff=[(i,(i+1)%cols,cols+(i+1)%cols,cols+i) for i in range(cols)];E_=Part(np.array(vv),ff,edge[0],mat=edge[1]);E_.w=ww;o.append(E_)
        return o
    tn=shell(b,lambda i,p:(tors[i] and p[2]>zw-.045 and p[2]<B['neck'][1][2]-.035-.25*max(0,.075-abs(p[0]))*(1 if p[1]<0 else .15)) or L_('armU')[i] and ta(i)<.42,.0175,5,'#ffffff','linen',fold=.002);nk=lambda p:p[2]>zs+.01 and abs(p[0])<.13
    R.skin([tn]+trim(tn,.0045,'#caa352','cloth',sel=lambda p:p[2]>zw+.05)+skirt(.0105,.43,'#ffffff','linen',edge=('#caa352','cloth'))+belt+[box((.036,.012,.044),'#c9953c',.005,mat='polish').tr(np.array([0,ray_y(b,zw-.015)-.021,zw-.015]))]+[rig_w(ell((.036,.026,.042),'#6b4527',12,9,mat='leather').tr((.158,-.045,zw-.055)),b)],'tunic')
    # ---- шлемы: оболочка черепа ----
    hs=lambda i,p:hd[i]
    def cap(off,c,mat,brow=.045,nape=-.045,it=22,ear=-.01):return shell(b,lambda i,p:hd[i] and p[2]-hz>(brow if p[1]<hc[1]-.045 else brow+(ear-brow)*min(1,(p[1]-hc[1]+.045)/.05) if p[1]<hc[1]+.005 else ear+(nape-ear)*min(1,(p[1]-hc[1]-.005)/.05)),off,it,c,mat,mn=.95)
    def crest(off,w,h,c,mat='polish',ax=0,t0=0.,t1=1.,ped=None):
        o=[];n=20
        for i in range(n+1):
            a=math.radians(-28+(238)*(t0+(t1-t0)*i/n)) if ax==0 else math.radians(-8+196*i/n);d=np.array([0,-math.cos(a),math.sin(a)]) if ax==0 else np.array([math.cos(a),0,math.sin(a)]);r=ray(b,hc,d);o.append((r[0] if r else hc+d*.1)+d*off)
        return [tube(o,[w]*len(o),c,6,bone='head',mat=mat)]
    def cheek(off,c,mat,x0=.05,zb=-.105,fr=.035,edge=None):
        s_=shell(b,lambda i,p:hd[i] and abs(p[0])>x0 and p[2]<hz-.002 and p[2]>hz+zb and p[1]<hc[1]+.055 and p[1]>b.fy+fr,off,10,c,mat);return [s_]+(trim(s_,.0032,edge,'polish') if edge else [])
    def nasal(c,L=.055):y=b.fy;return [box((.017,.006,L),c,.0028,bone='head',mat='polish').tr((0,y+.012,hz+.012-L*.25),(-10,0,0)),box((.026,.008,.018),c,.003,bone='head',mat='polish').tr((0,y+.022,hz+.045),(-16,0,0))]
    riv=lambda off,c,z=.05,n=14:[ell(.0042,c,7,5,bone='head',mat='polish').tr((lambda r,d:(r[0] if r else hc+d*.1)+d*off)(ray(b,hc+[0,0,z-.02],np.array([math.sin(a),-math.cos(a),0])),np.array([math.sin(a),-math.cos(a),0]))) for a in np.linspace(0,6.283,n,endpoint=False)]
    rim=lambda c,z=.046,h=.016,off=.021,th=.006,tilt=.10:[band(b,hc+[0,0,z-.02],[0,tilt,1],h,off,th,c,'polish',40,bone='head')]
    fc=cap(.017,'#6d4a2c','leather',.052,-.06,14,-.055);qh=np.random.default_rng(3);hood=lambda p:(p[2]-hz)>.058 and p[1]<hc[1]+.12 or p[1]>hc[1]-.012 and p[2]>hz-.075 and abs(p[0])+max(0,p[1]-hc[1])>.02
    out_=lambda P,o:P if P is None else P
    def lift(P,o):
        for k,i in enumerate(near(b,P.v)):P.v[k]+=b.N[i]*o
        return P
    H1=[fc,lift(strands(b,pick(b,hood,900,5),.045,.0052,'#7a5430','#c49a66',up,.012,3,5,.3),.017),lift(strands(b,pick(b,lambda p:.05<(p[2]-hz)<.066 and p[1]<hc[1]-.03 or abs(p[0])>.05 and hc[1]-.05<p[1]<hc[1]-.02 and p[2]>hz-.07,260,6),.036,.005,'#a57f50','#dcbd8c',lambda p,n:n*1.2+np.array([0,-.1,.35]),.02,3,6,.3),.017)]+[lift(rig_w(cone(.018,.05,'#7a5430',7,mat='fur').tr((x*.058,hc[1]+.005,hz+.105),(6,x*26,0)),b),0.) for x in(-1,1)]
    H2=[cap(.019,'#b98436','polish')]+rim('#8f5f22')+crest(.0225,.0062,0,'#8f5f22')+crest(.0225,.0055,0,'#8f5f22',ax=1)+nasal('#8f5f22')+cheek(.013,'#b98436','polish',edge='#e0b04a')+riv(.030,'#f0cc78')+each(lambda a,x:[tube([np.array([x*.088,hc[1]-.004,hz+.055]),np.array([x*.128,hc[1]-.012,hz+.064]),np.array([x*.156,hc[1]-.028,hz+.098]),np.array([x*.160,hc[1]-.045,hz+.142]),np.array([x*.150,hc[1]-.052,hz+.168])],[.0185,.0165,.0125,.0075,.002],'#e6dabc',12,bone='head',mat='bone'),lathe([(.019,-.004),(.0225,.0),(.0225,.010),(.019,.013)],14,'#8f5f22',bone='head',mat='polish').tr((x*.093,hc[1]-.005,hz+.056),(0,x*78,0))])
    av=shell(b,lambda i,p:(hd[i] or dom[i]=='neck') and p[2]<hz+.0 and p[2]>B['neck'][1][2]-.0 and not(p[1]<hc[1]-.028 and abs(p[0])<.062) and not(p[1]<hc[1]-.05),.017,14,'#8a939c','mail')
    H3=[cap(.019,'#78838e','polish'),av]+rim('#59636d')+crest(.0225,.0062,0,'#59636d')+crest(.0225,.005,0,'#59636d',ax=1)+nasal('#59636d',.062)+riv(.030,'#b8c4d0')+each(lambda a,x:[tube([np.array([x*.010,b.fy+.004,hz+.020]),np.array([x*.034,b.fy+.006,hz+.024]),np.array([x*.056,b.fy+.022,hz+.014]),np.array([x*.056,b.fy+.022,hz-.010]),np.array([x*.036,b.fy+.008,hz-.022]),np.array([x*.014,b.fy+.0,hz-.012])],[.0042]*6,'#59636d',7,bone='head',mat='polish')])
    r4=.148;H4=[ell((.128,.150,.158),'#d6dbdd',26,18,bone='head',mat='gloss').tr(hc+[0,.004,-.022]),ell((.098,.062,.066),'#0c1216',20,13,bone='head',mat='gem').tr(hc+[0,-.103,-.020]),lathe([(.092,-.010),(.101,0),(.092,.010)],26,'#39474f',cap=False,bone='head',mat='polish').tr(hc+[0,-.103,-.020],(90,0,0),(1,1,.70)),lathe([(.106,-.022),(.124,-.012),(.124,.018),(.112,.028)],24,'#39474f',cap=False,bone='chest',mat='polish').tr(at_('neck',.55,(0,.018,0))),box((.05,.02,.016),'#7ff5e6',.004,bone='head',glow=True).tr(hc+[0,-.125,.070])]+each(lambda a,x:[cyl(.036,.028,16,'#39474f',bone='head',mat='polish').tr(hc+[x*.112,.012,-.02],(0,x*90,0)),cyl(.021,.034,12,'#7ff5e6',bone='head',glow=True).tr(hc+[x*.110,.012,-.02],(0,x*90,0))])
    H5=[cap(.019,'#c9d8e8','polish')]+rim('#c9953c')+crest(.0235,.0072,0,'#c9953c')+nasal('#c9953c')+cheek(.013,'#c9d8e8','polish',.040,-.118,.026,'#c9953c')+riv(.030,'#fff0c0')+[bell(.05,'#c9953c',bone='head').tr(hc+[0,.004,.105])]+each(lambda a,x:[Part([(x*.096,hc[1]-.02+.012*k,hz+.045-.006*k),(x*.104,hc[1]+.03+.012*k,hz+.03-.008*k),(x*(.150-.012*k),hc[1]+.105+.012*k,hz+.155-.034*k),(x*(.142-.010*k),hc[1]+.075+.01*k,hz+.155-.034*k),(x*.112,hc[1]+.015+.012*k,hz+.085-.014*k)],[(0,1,2,3,4)],['#f2f8ff','#d3e2f2','#b4c8de'][k],bone='head',mat='polish',smooth=False) for k in range(3)]+[ell((.004,.011,.011),'#8fdcff',10,8,bone='head',mat='gem',glow=True).tr((x*.105,hc[1]-.01,hz+.047))])
    # волосы и борода видны из-под открытых шлемов
    nap=lambda p:p[1]>hc[1]+.02 and hz-.058<p[2]<hz-.012
    tail_=lambda s_:strands(b,pick(b,nap,420,s_),.06,.0036,'#3a2414','#7a5230',lambda p,n:np.array([p[0]*1.5,.25,-1.]),.012,3,s_,.15)
    H2.append(tail_(12));H5.append(tail_(15))
    for i,h in enumerate((H1,H2,H3,H4,H5)):SK(h,'h%d'%(i+1))
    # ---- броня тела ----
    top=lambda i,p,z0,w=.0:tors[i] and p[2]>z0 and p[2]<B['neck'][1][2]-.022-.3*max(0,.07-abs(p[0]))*(1 if p[1]<0 else .1)
    vest=lambda z0,off,it,c,m,arm_=0.,f=0.,jit=.03:shell(b,lambda i,p:top(i,p,z0) or arm_ and L_('armU')[i] and ta(i)<arm_,off,it,c,m,fold=f,jit=jit)
    def noarm(z0,off,it,c,m,cut=.0,hi=.02,f=0):return shell(b,lambda i,p:np.isin(dom[i],['hips','spine','chest']) and p[2]>z0 and abs(p[0])<.158-cut and p[2]<B['neck'][1][2]-hi-.32*max(0,.08-abs(p[0]))*(1 if p[1]<0 else .15),off,it,c,m,fold=f)
    def paul(a,x,off,c,m,t0=-.30,t1=.33,it=9,e=None):
        s_=shell(b,lambda i,p:(dom[i]=='armU.'+a and tpar(b,'armU.'+a,p)<t1 or dom[i]=='clav.'+a and p[2]>zs-.01) and x*p[0]>.125,off,it,c,m,mn=.95);
        for k in range(len(s_.w)):s_.w[k]={'clav.'+a:.62,'armU.'+a:.38}
        s_.edge=[(p,q,n,{'clav.'+a:.62,'armU.'+a:.38}) for p,q,n,_ in s_.edge];return [s_]+(trim(s_,.0045,e) if e else [])
    def lames(a,x,c,e,n=3,o0=.034,m='polish'):
        o=[]
        for k in range(n):
            t=.20+.13*k;ax=np.array(B['armU.'+a][2])-np.array(B['armU.'+a][1]);P=band(b,at_('armU.'+a,t),ax,.046,o0-.004*k,.004,c,m,26);P.w=[{'armU.'+a:1.}]*len(P.v);E=band(b,at_('armU.'+a,t+.085),ax,.007,o0+.002-.004*k,.005,e,'polish',26);E.w=[{'armU.'+a:1.}]*len(E.v);
            for Q_ in(P,E):   # подмышкой обхват не должен уходить на грудь
                u_=ax/np.linalg.norm(ax);c_=np.array(B['armU.'+a][1])
                for i_ in range(len(Q_.v)):
                    d_=Q_.v[i_]-c_;l_=u_*(d_@u_);r_=d_-l_;m_=np.linalg.norm(r_);mx_=.058+o0
                    if m_>mx_:Q_.v[i_]=c_+l_+r_/m_*mx_
            o+=[P,E]
        return o
    def brac(a,x,off,c,m,e=None,t0=.30,t1=.9):
        s_=shell(b,lambda i,p:dom[i] in('armL.'+a,'twist.'+a) and t0<tpar(b,'armL.'+a,p)<t1,off,7,c,m,mn=.9);return [s_]+(trim(s_,.0036,e) if e else [])
    glov=lambda a,c,m,off=.0042:[shell(b,lambda i,p:hand[i] and sd(i)==a or dom[i]=='twist.'+a and tpar(b,'twist.'+a,p)>.55,off,1,c,m,mn=.9)]
    fur=lambda sel,n,L,w,c1,c2,fl,o,sd_,cu=.35,lf=.02:[lift(strands(b,pick(b,sel,n,sd_),L,w,c1,c2,fl,lf,4,sd_,cu),o)]
    col=lambda p:p[2]>zs-.035 and p[2]<B['neck'][1][2]+.01 and abs(p[0])<.175;cf=lambda p,n:np.array([p[0]*2.4,n[1]*.6,-.55])
    out=lambda p,n:n+np.array([0,0,-.9])
    vs=noarm(zw-.05,.022,10,'#7d5733','leather',.0,.03)
    lace=[tube([(x*.022,ray_y(b,z,x*.022)-.027,z),(0,ray_y(b,z-.012)-.031,z-.012),(-x*.022,ray_y(b,z-.024,x*.022)-.027,z-.024)],[.0028]*3,'#e3cfa2',5,mat='cloth',bone='chest') for z in np.linspace(zs-.07,zw+.02,8) for x in(-1,)]
    b1=[vs]+fur(col,760,.075,.0066,'#7a5430','#d0a672',cf,.022,21)+fur(lambda p:zh-.0<p[2]<zh+.05 and np.hypot(p[0],p[1])<.24 and abs(p[0])<.175,520,.06,.0056,'#7a5430','#c49a66',out,.050,22)+lace+belt_(b,zw,.030,'#3a2414')+each(lambda a,x:brac(a,x,.013,'#6d4a2c','leather')+[band(b,at_('armL.'+a,t),np.array(B['hand.'+a][1])-np.array(B['armL.'+a][1]),.009,.0165,.004,'#caa87a','leather',20) for t in(.40,.56,.72)]+fur(lambda p,a=a,x=x:x*p[0]>.15 and p[2]>zs-.10 and abs(p[2]-zs+.02)<.075,300,.06,.006,'#7a5430','#d0a672',cf,.012,23)+fur(lambda p,a=a,x=x:x*p[0]>.17 and abs(tpar(b,'armL.'+a,p)-.32)<.05,120,.03,.0045,'#8a6238','#d8b684',lambda p,n:n+np.array([0,0,.5]),.012,24))
    pter=lambda c,mat,n,L,e,off,w=.021:flat([[(lambda P:P)(sk_part(b,n8,i/n*6.2832,c,mat,L,w,off,zh+.055,e))] for i in range(n)])
    s2=vest(zh+.03,.025,9,'#c08a35','scale',.0);y2=shell(b,lambda i,p:(top(i,p,zs-.075)) and p[2]>zs-.075-.0,.032,14,'#5d3a22','leather')
    b2=[vest(zh+.02,.0155,7,'#5d3a22','leather',.46),s2]+trim(s2,.0045,'#e0b04a')+[y2]+trim(y2,.0042,'#e0b04a')+pter('#6b4326','leather',18,.17,('#e0b04a','polish'),.030)+belt_(b,zw,.034,'#5d3a22','#e0b04a')+each(lambda a,x:paul(a,x,.031,'#c08a35','polish',t1=.24,e='#e0b04a')+lames(a,x,'#c08a35','#e0b04a',2,.030)+brac(a,x,.0135,'#c08a35','polish','#e0b04a'))
    def cuir(c,e,off=.031,lo=None):
        z_=lo or zw-.01;p=noarm(z_,off,34,c,'polish',.016,.034);return [p]+trim(p,.0055,e)+[tube([(0,ray_y(b,z)-off-.0045,z) for z in np.linspace(zs-.045,z_+.02,7)],[.003,.006,.007,.007,.006,.005,.003],e,6,bone='chest',mat='polish')]
    ml=vest(zh+.02,.0175,7,'#8b949d','mail',.60);b3=[ml]+trim(ml,.003,'#6b747d','mail')+skirt(.021,.24,'#8b949d','mail',flare=.045,fold=.007,nf=13)+cuir('#7f8b97','#59636d')+belt_(b,zw-.02,.037,'#3b2a1e','#b8c4d0')+fur(col,900,.085,.0072,'#40352c','#9c8a74',cf,.030,31)+each(lambda a,x:paul(a,x,.036,'#7f8b97','polish',t1=.22,e='#59636d')+lames(a,x,'#7f8b97','#59636d',3,.034)+brac(a,x,.0145,'#7f8b97','polish','#59636d')+glov(a,'#4a3a2c','leather'))
    st=vest(zh+.0,.030,12,'#d2d7d8','linen',2.,.003);b4=[st]+each(lambda a,x:[shell(b,lambda i,p:dom[i] in('armU.'+a,'armL.'+a,'twist.'+a) and not(dom[i]=='twist.'+a and tpar(b,'twist.'+a,p)>.75),.023,8,'#d2d7d8','linen',fold=.004)]+paul(a,x,.041,'#39474f','polish',t1=.12)+[band(b,at_('twist.'+a,.55),np.array(B['hand.'+a][1])-np.array(B['twist.'+a][1]),.03,.026,.008,'#39474f','polish',24),band(b,at_('armU.'+a,.62),np.array(B['armL.'+a][1])-np.array(B['armU.'+a][1]),.02,.027,.006,'#e08a2a','gloss',24)]+glov(a,'#2a2d31','leather',.0075))+belt_(b,zw-.01,.040,'#39474f','#7ff5e6')+[box((.24,.12,.31),'#39474f',.03,bone='chest',mat='polish').tr(at_('chest',.5,(0,.175,-.02))),box((.045,.016,.19),'#7ff5e6',.005,bone='chest',glow=True).tr(at_('chest',.5,(0,.238,-.02))),box((.14,.045,.11),'#39474f',.016,bone='chest',mat='polish').tr((0,ray_y(b,zs-.12)-.045,zs-.13)),box((.085,.012,.032),'#7ff5e6',.004,bone='chest',glow=True).tr((0,ray_y(b,zs-.12)-.070,zs-.115))]+[cyl(.04,.31,16,'#aab4b9',bone='chest',mat='polish').tr(at_('chest',.5,(x*.085,.245,-.18))) for x in(-1,1)]+[tube([np.array([x*.055,ray_y(b,zs-.12)-.055,zs-.15]),np.array([x*.165,-.12,zs-.20]),np.array([x*.185,.05,zs-.21]),np.array([x*.10,.15,zs-.2])],[.0125]*4,'#26292d',9,bone='chest',mat='leather') for x in(-1,1)]
    m5=vest(zh+.02,.0175,7,'#b9c6d6','mail',.6);b5=[m5]+cuir('#cfdeee','#c9953c',.032)+pter('#cfdeee','polish',14,.16,('#c9953c','polish'),.034,.030)+belt_(b,zw-.02,.038,'#4a3a5a','#c9953c')+fur(col,1000,.10,.0082,'#c4ccd2','#ffffff',cf,.031,51)+fur(lambda p:p[1]>.05 and p[2]>zs-.13 and abs(p[0])<.16,520,.13,.009,'#c4ccd2','#ffffff',lambda p,n:np.array([p[0]*.8,.35,-1]),.034,52)+[box((.006,.004,.045),'#8fdcff',0,bone='chest',glow=True).tr((x*.045,ray_y(b,zs-.13,x*.045)-.036,zs-.13+.018*abs(x)),(0,x*28,0)) for x in(-1.5,-.5,.5,1.5)]+each(lambda a,x:paul(a,x,.038,'#cfdeee','polish',t1=.24,e='#c9953c')+lames(a,x,'#cfdeee','#c9953c',3,.036)+brac(a,x,.0145,'#cfdeee','polish','#c9953c')+glov(a,'#3a4456','leather')+[bell(.035,'#c9953c',bone='clav.'+a).tr(at_('armU.'+a,0,(x*.035,-.085,-.02)))])
    for i,p in enumerate((b1,b2,b3,b4,b5)):
        for q in flat(p):
            if q and not hasattr(q,'w') and q.bone is None:rig_w(q,b)
        SK(p,'b%d'%(i+1))
    # ---- ноги ----
    def thigh(off,it,c,m,t0=-.02,t1=.93,f=0):return [shell(b,lambda i,p:(L_('legU')[i] and tu(i)<t1 and tu(i)>t0) or np.isin(dom[i],['hips','spine']) and t0<0 and p[2]<zw+.03,off,it,c,m,fold=f)]
    def shin(off,it,c,m,t0=.04,t1=.93,e=None,f=0):s_=shell(b,lambda i,p:L_('legL')[i] and t0<ts(i)<t1,off,it,c,m,fold=f,mn=.9);return [s_]+(trim(s_,.0042,e) if e else [])
    def knee(off,c,e):
        o=[]
        for a in'LR':
            k=np.array(B['legL.'+a][1]);r=ray(b,k,np.array([0,-1,0]));p=r[0]+[0,-off+.006,.004];o+=[ell((.056,.030,.060),c,16,11,bone='legL.'+a,mat='polish').tr(p),ell((.020,.010,.020),e,10,8,bone='legL.'+a,mat='polish').tr(p+[0,-.026,0]),lathe([(.055,-.004),(.062,0),(.055,.004)],20,e,cap=False,bone='legL.'+a,mat='polish').tr(p+[0,.004,0],(90,0,0))]
        return o
    def sab(off,c,m,it=24):return [shell(b,lambda i,p:foot[i] or L_('legL')[i] and ts(i)>.86,off+.007,max(it,24),c,m,mn=.9)]
    lgs=lambda n:[band(b,at_('legL.'+a,t),np.array(B['foot.'+a][1])-np.array(B['legL.'+a][1])+np.array([0,.04*(-1)**k,0]),.011,.0205,.004,'#caa87a','leather',22) for a in'LR' for k,t in enumerate(np.linspace(.2,.86,n))]
    cuff=lambda c1,c2,s_:fur(lambda p:abs(p[2]-(B['legL.L'][1][2]-.045))<.028 and abs(p[0])<.26,420,.05,.0058,c1,c2,lambda p,n:n*.7+np.array([0,0,-.8]),.017,s_)
    l1=thigh(.017,6,'#6d4a2c','leather',f=.002)+shin(.0165,6,'#7d5733','leather')+sab(.0165,'#5a3c25','leather')+lgs(5)+cuff('#7a5430','#d0a672',61)
    l2=thigh(.0165,6,'#5d3a22','leather',f=.002)+shin(.0195,10,'#c08a35','polish',.07,.90,'#e0b04a')+knee(.022,'#c08a35','#e0b04a')+sab(.0165,'#5d3a22','leather')
    l3=thigh(.0155,6,'#8b949d','mail')+[q for a in'LR' for q in (lambda s_:[s_]+trim(s_,.0042,'#59636d'))(shell(b,lambda i,p,a=a:dom[i]=='legU.'+a and .18<tu(i)<.86 and p[1]<B['legU.'+a][1][1]+.05,.027,14,'#7f8b97','polish'))]+shin(.0205,10,'#7f8b97','polish',.07,.92,'#59636d')+knee(.024,'#7f8b97','#59636d')+sab(.0185,'#6f7b87','polish')
    l4=thigh(.022,8,'#d2d7d8','linen',f=.004)+shin(.022,8,'#d2d7d8','linen',-.02,.84,f=.004)+knee(.028,'#39474f','#e08a2a')+[band(b,at_('legL.'+a,.80),np.array(B['foot.'+a][1])-np.array(B['legL.'+a][1]),.035,.026,.008,'#39474f','polish',26) for a in'LR']+sab(.021,'#2a2d31','leather',10)
    l5=thigh(.0155,6,'#b9c6d6','mail')+[q for a in'LR' for q in (lambda s_:[s_]+trim(s_,.0042,'#c9953c'))(shell(b,lambda i,p,a=a:dom[i]=='legU.'+a and .18<tu(i)<.86 and p[1]<B['legU.'+a][1][1]+.05,.027,14,'#cfdeee','polish'))]+shin(.0205,10,'#cfdeee','polish',.07,.92,'#c9953c')+knee(.024,'#cfdeee','#c9953c')+sab(.0185,'#b4c6da','polish')+[box((.005,.004,.08),'#8fdcff',0,bone='legL.'+a,glow=True).tr(ray(b,at_('legL.'+a,.45),np.array([0,-1,0]))[0]+[0,-.024,0]) for a in'LR']
    for i,l in enumerate((l1,l2,l3,l4,l5)):SK(l,'l%d'%(i+1))
    # ---- плащ ----
    n,m=18,14;v=[];f=[];w=[]
    for j in range(m+1):
        t=j/m
        for i in range(n+1):
            u=i/n*2-1;p=np.array([u*(.165+.13*t),cy+.012+.075*t-.055*abs(u)**2.2*(1-.5*t)+.012*math.sin(i*1.9)*t,zs+.055-1.02*t-.02*abs(u)]);v.append(p);k=u+1;i0=min(1,int(k));uu=k-i0;q=t*4-.35;ka=int(np.clip(q,0,3));kb=min(3,ka+1);z=np.clip(q-ka,0,1);W={}
            for ii,x_ in((i0,1-uu),(i0+1,uu)):
                for kk,y_ in((ka,1-z),(kb,z)):W[f'cp{ii}{"abcd"[kk]}']=W.get(f'cp{ii}{"abcd"[kk]}',0)+x_*y_
            c_=max(0,1-t*6);W={a_:e_*(1-c_) for a_,e_ in W.items()};W['chest']=c_;w.append(W)
    f=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(m) for i in range(n)];cp=Part(np.array(v),f,'#54575f',mat='fur');cp.w=w
    R.skin([cp]+fur(lambda p:p[2]>zs-.02 and p[2]<B['neck'][1][2]+.02 and p[1]>-.09 and abs(p[0])<.18,900,.095,.0085,'#4a4c52','#a3a5aa',cf,.034,71),'cape')
    human_anims(R,B,'man');fin('player',R)
def ray_y(b,z,x=0.):
    r=b.bvh.ray_cast(Vector((x,-.5,z)),Vector((0,1,0)),1.);return r[0][1] if r[0] is not None else -.12
def belt_(b,z,off,c,bk='#c9953c'):
    B_=band(b,np.array([0,.01,z]),[0,0,1],.048,off*.62,.006,c,'leather',44);y=ray_y(b,z)-off*.62-.011;return [B_,rig_w(box((.052,.010,.052),bk,.005,mat='polish').tr((0,y,z)),b),rig_w(box((.030,.013,.030),c,.003,mat='leather').tr((0,y,z)),b)]
def sk_part(b,n8,a,c,mat,L,w,off,z0,e):
    """полоса подола на костях юбки"""
    d=np.array([math.sin(a),-math.cos(a),0]);cen=np.array([0,.008,z0]);h=b.bvh.ray_cast(Vector(cen.tolist()),Vector(d.tolist()),.5);r=(np.array(h[0])-cen)@d if h[0] is not None else .15;s=np.array([math.cos(a),math.sin(a),0]);k=(a/6.2832*n8)%n8;i0=int(round(k))%n8;v=[];ww=[]
    for j,t in enumerate((0,.35,.7,1.)):
        p=cen+d*(r+off+.045*t)-np.array([0,0,L*t]);wd=w*(1+.12*t)*(1 if j<3 else .72)
        for q in(p-s*wd+d*-.002,p+d*.005,p+s*wd+d*-.002):v.append(q);ww.append({'hips':max(0,1-t*2.2),f'sk{i0}a':min(1,t*2.2)*.55+(.0),('legU.L' if p[0]>0 else 'legU.R'):min(1,t*2.2)*.45})
    f=[(j*3+i,j*3+i+1,j*3+i+4,j*3+i+3) for j in range(3) for i in range(2)];P=Part(np.array(v),f,c,mat=mat,smooth=False,jit=.10);P.w=ww
    if not e:return P
    q=cen+d*(r+off+.045+.004)-np.array([0,0,L*.93]);E=box((w*1.7,.008,.018),e[0],.003,mat=e[1]).tr((0,0,0),(0,0,math.degrees(a))).tr(q);E.w=[ww[-1]]*len(E.v);P2=[P,E];P.extra=E;return P2

if __name__=='__main__':player();print('OK player')
