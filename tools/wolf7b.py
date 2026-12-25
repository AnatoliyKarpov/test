# Волк: развёртка и краска, пасть, скелет, веса, шерсть, экспорт
import sys,os,json,struct;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wolf7 import *
import rig
from rig import Rig,SPEED,OUT
from mathutils import Vector,Matrix,Euler
D=np.load(OUTD+'body.npz');V0,F0,low,lu,ll=[D[k] for k in('V','F','low','lu','ll')];ZG=V0[:,2].min();H=.84;sc=H/(.20-ZG);Y0=.09
to=lambda p:(np.asarray(p,float)-[0,Y0,ZG])*sc      # эскиз -> метры
fro=lambda p:np.asarray(p,float)/sc+[0,Y0,ZG]
VH=skull(V0,F0);_kt=cKDTree(V0)
def hx(p):
    d,i=_kt.query(np.asarray(p,float).reshape(-1,3),k=6);w=1/(d+1e-4)**2;w/=w.sum(1)[:,None];return np.asarray(p,float).reshape(-1,3)+((VH[i]-V0[i])*w[:,:,None]).sum(1)
def wp(y,z,x=0.):return to(hw(warp(np.array([[x,y,z]],float)))[0])
def unwrap():
    bpy.ops.wm.read_factory_settings(use_empty=True);o=mkmesh(V0,F0,'u');me=o.data;c=V0[F0].mean(1);hd=(c[:,1]<-.325)&(c[:,2]>.09);bpy.context.view_layer.objects.active=o;o.select_set(True);me.uv_layers.new(name='UVMap')
    for sel,ang in((~hd,66),(hd,55)):
        bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='DESELECT');bpy.ops.object.mode_set(mode='OBJECT');me.polygons.foreach_set('select',sel);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.uv.smart_project(angle_limit=math.radians(ang),island_margin=.0,area_weight=.2,correct_aspect=False,scale_to_bounds=False);bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.zeros(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,3,2)
    for s,k in((hd,2.1),(~hd,1.)):   # одинаковая плотность, морда вдвое чётче
        A=np.linalg.norm(np.cross(V0[F0[s,1]]-V0[F0[s,0]],V0[F0[s,2]]-V0[F0[s,0]]),axis=1).sum();e=uv[s];g,j=e[:,1]-e[:,0],e[:,2]-e[:,0];a=np.abs(g[:,0]*j[:,1]-g[:,1]*j[:,0]).sum();uv[s]*=k*math.sqrt(A/a)
    me.uv_layers[0].data.foreach_set('uv',uv.ravel());bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(margin=.004,rotate=True,scale=True);bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.zeros(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uv);return uv.reshape(-1,3,2)
def bake(uv,S=2048):
    N=vnorm(V0,F0);pos=np.zeros((S,S,3),np.float32);nr=np.zeros((S,S,3),np.float32);hit=np.zeros((S,S),bool)
    for t,q in zip(F0,uv):
        p=q*[S,S]-.5;a,b,c=p;x0,y0=np.floor(p.min(0)-1).astype(int);x1,y1=np.ceil(p.max(0)+1).astype(int);x0=max(x0,0);y0=max(y0,0);x1=min(x1,S-1);y1=min(y1,S-1)
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9:continue
        w1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d;w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d;w0=1-w1-w2;e=1.2/math.sqrt(abs(d));m=(w0>-e)&(w1>-e)&(w2>-e)
        if m.any():
            W=np.stack([w0[m],w1[m],w2[m]],1);pos[Y[m],X[m]]=W@V0[t];nr[Y[m],X[m]]=W@N[t];hit[Y[m],X[m]]=True
    pt=warp(D['pt'].astype(float));c=D['c'];cn=D['cn'];s=pt[:,0]<.004;pt,c,cn=pt[s],c[s],cn[s];Q=pos[hit].astype(float);n=nr[hit].astype(float);f=np.where(Q[:,0]>0,-1,1);Q[:,0]*=f;n[:,0]*=f;tr=cKDTree(pt);C=np.zeros((len(Q),3))
    for a in range(0,len(Q),200000):
        d,i=tr.query(Q[a:a+200000],k=8,workers=2);w=np.exp(-(d/(d[:,:1]+.0006))**2)*np.clip(np.einsum('nkj,nj->nk',cn[i],n[a:a+200000])+.25,.02,1);C[a:a+200000]=(c[i]*w[:,:,None]).sum(1)/w.sum(1)[:,None]
    A=np.zeros((S,S,3),np.float32);A[hit]=C;P=np.zeros((S,S,3),np.float32);P[hit]=Q
    dt,lb=cv2.distanceTransformWithLabels((~hit).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);ix=np.nonzero(hit);m=np.zeros(lb.max()+1,int);m[lb[ix]]=np.arange(len(ix[0]));A=A[ix][m[lb]];P=P[ix][m[lb]];return A,P,(pt,c)
E3=lambda pt,c:None
def eye(pt,c):
    """центр глаза: самые янтарные точки эскиза"""
    m=(pt[:,1]<-.39)&(pt[:,1]>-.45)&(pt[:,2]>.205)&(pt[:,2]<.262)&(pt[:,0]<-.015);p=pt[m];q=c[m];s=(q[:,0]-q[:,2])*(q[:,0]>.33);k=s>np.quantile(s,.985);e=np.median(p[k],0);print('глаз',e.round(4),k.sum());return e

# ---------------- скелет ----------------
def bones():
    B={'root':(None,(0,0,0),(0,0,.2))}
    def ch(ns,ps,par):
        for i,n in enumerate(ns):B[n]=(par,tuple(ps[i]),tuple(ps[i+1]));par=n
    ch(['body','spine','spine2','chest'],[wp(.35,.115),wp(.19,.125),wp(.06,.125),wp(-.06,.125),wp(-.19,.12)],'root');ch(['neck','neck2'],[wp(-.18,.12),wp(-.265,.185),wp(-.335,.225)],'chest');ch(['head'],[wp(-.335,.225),wp(-.50,.185)],'neck2')
    B['jaw']=('head',tuple(wp(-.372,.186)),tuple(wp(-.475,.150)))
    for s_,x in(('L',1),('R',-1)):
        B['ear'+s_]=('head',tuple(to(hw([[x*.062,-.345,.285]])[0])),tuple(to(hw([[x*.085,-.345,.36]])[0])))
        ch(['f'+s_+k for k in('S','U','L','F','T')],[wp(-.125,.095,x*.05),wp(-.185,-.005,x*.075),wp(-.108,-.078,x*.080),wp(-.133,-.272,x*.080),wp(-.158,-.352,x*.082),wp(-.225,-.378,x*.086)],'chest')
        ch(['b'+s_+k for k in('U','L','F','T')],[wp(.315,.055,x*.065),wp(.245,-.085,x*.092),wp(.388,-.235,x*.098),wp(.358,-.352,x*.108),wp(.300,-.380,x*.114)],'body')
    ch(['tail%d'%i for i in range(1,6)],[wp(.385,.115),wp(.425,.055),wp(.445,-.02),wp(.462,-.10),wp(.474,-.18),wp(.482,-.262)],'body')
    B['nose']=('head',tuple(wp(-.478,.185)),tuple(wp(-.504,.185)))
    for s_,x in(('L',1),('R',-1)):B['lip'+s_]=('head',tuple(wp(-.450,.168,x*.022)),tuple(wp(-.480,.168,x*.022)));e=hx([[x*.0479,-.4058,.2468]])[0];B['lid'+s_]=('head',tuple(to(e)),tuple(to(e+[0,-.02,0])))
    # центры ног по сечениям
    V=to(VH)
    for k in('f','b'):
        for s_,x in(('L',1),('R',-1)):
            def cen(p,h=.02,r=.12):
                m=(np.sign(V[:,0])==x)&(abs(V[:,2]-p[2])<h)&(np.hypot(V[:,1]-p[1],V[:,0]-p[0])<r);c=(V[m].min(0)+V[m].max(0))/2 if m.sum()>5 else np.array(p);return np.array([c[0],c[1],p[2]])
            wr=cen(B[k+s_+'L'][2]);kn=cen(B[k+s_+'F'][2],.02,.09);kn[1]=B[k+s_+'F'][2][1]
            u=np.array(B[k+s_+'U'][2]);u[0]=(u[0]+wr[0])/2;B[k+s_+'U']=(B[k+s_+'U'][0],B[k+s_+'U'][1],tuple(u));B[k+s_+'L']=(k+s_+'U',tuple(u),tuple(wr));B[k+s_+'F']=(k+s_+'L',tuple(wr),tuple(kn));t=np.array(B[k+s_+'T'][2]);t[0]=kn[0]+x*.006;B[k+s_+'T']=(k+s_+'F',tuple(kn),tuple(t))
    return B
def weights(B):
    import ai
    EX=['jaw','earL','earR','nose','lipL','lipR','lidL','lidR'];names=None
    for vx in(.0118,.0097,.013,.0088,.015):
        try:names,W=ai.heat(to(VH),F0,B,vx,tuple(EX));break
        except SystemExit:pass
    names=list(names);z=np.zeros((len(V0),len(EX)));names+=EX;W=np.c_[W,z];V=V0;J=names.index('jaw');Hd=names.index('head')
    # голова жёсткая, челюсть, уши
    k=ss(-.33,-.375,V[:,1])*ss(.08,.12,V[:,2]);W*=(1-k)[:,None];W[:,Hd]+=k
    lowv=np.zeros(len(V),bool);lowv[F0[low==1].ravel()]=True;lowv[lu]=False;lowv[ll[1:-1]]=True
    bk=(V[:,2]<np.array(LIP(V[:,1]))-.001)&(V[:,1]<MC+.034)&(V[:,1]>=MC-.004)&(V[:,2]>.105);j=np.where(lowv,1.,0)*ss(MC+.004,MC-.012,V[:,1])*.55+np.where(lowv,.45,0);j=np.where(bk,np.maximum(j,.45*ss(MC+.034,MC,V[:,1])),j)*ss(.10,.13,V[:,2]);j[[lu[0],lu[-1]]]=.22
    W*=(1-j)[:,None];W[:,J]+=j
    for s_,x in(('L',1),('R',-1)):
        k=ss(.272,.30,V[:,2]-(.02*(np.abs(V[:,0])<.05)))*ss(.030,.052,V[:,0]*x)*(V[:,1]>-.40);W*=(1-k)[:,None];W[:,names.index('ear'+s_)]+=k
    k=ss(-.474,-.486,V[:,1])*(V[:,2]>.166)*(1-j);W*=(1-k)[:,None];W[:,names.index('nose')]+=k
    for s_,x in(('L',1),('R',-1)):
        k=.85*np.exp(-((V[:,1]+.452)/.022)**2)*np.exp(-((V[:,2]-LIP(V[:,1])-.004)/.013)**2)*ss(.004,.018,V[:,0]*x)*(~lowv);W*=(1-k)[:,None];W[:,names.index('lip'+s_)]+=k
    # правая и левая нога не цепляют друг друга
    for n in names:
        if len(n)==3 and n[1] in 'LR' and n[0] in 'fb':
            x=1 if n[1]=='L' else -1;W[:,names.index(n)]*=ss(-.004,.012,V[:,0]*x) if n[2]!='S' else ss(-.03,.03,V[:,0]*x)
    from scipy.sparse import coo_matrix
    T=F0;n=len(V);i=np.r_[T[:,0],T[:,1],T[:,2]];q=np.r_[T[:,1],T[:,2],T[:,0]];A=coo_matrix((np.ones(len(i)*2),(np.r_[i,q],np.r_[q,i])),(n,n)).tocsr();A.data[:]=1;d=np.array(A.sum(1)).ravel()+1e-9;hm=1-ss(-.31,-.36,V[:,1])*ss(.06,.1,V[:,2])
    for _ in range(3):W=W*(1-.5*hm)[:,None]+(A@W/d[:,None])*(.5*hm)[:,None]
    W/=W.sum(1)[:,None]+1e-9;return names,W
# ---------------- шерсть: длина и направление ----------------
def pelt(e):
    V=V0;x,y,z=np.abs(V[:,0]),V[:,1],V[:,2];N=vnorm(VH,F0);L=np.full(len(V),.052)
    ruff=np.exp(-((y+.215-.25*(z-.12))/.085)**2)*ss(-.06,.04,z);L+=.050*ruff;L+=.022*np.exp(-((y+.12)/.1)**2)*ss(.08,.13,z)                       # воротник и загривок
    L+=.020*ss(.0,-.06,z)*ss(-.25,-.1,y)*ss(.3,.15,y)*ss(-.16,-.10,z)*0+.026*ss(.30,.36,y)*ss(-.14,-.02,z)*(y<.40)
    tl=ss(.395,.425,y+.10*ss(.0,-.1,z))*ss(-.33,-.24,z)*(x<.055);tl=np.where((y>.40)&(x<.05),1,tl)*(y>.375);L=np.where(tl>.3,.074*ss(-.31,-.20,z)+.026,L)
    lg=ss(-.10,-.20,z)*(tl<.3);L=L*(1-lg)+.0125*lg;L=L*(1-ss(-.33,-.38,z))+.006*ss(-.33,-.38,z);L*=ss(-.428,-.405,z)
    hd=ss(-.30,-.355,y)*ss(.10,.14,z);ch=ss(-.405,-.35,y)*ss(.25,.2,z);h=.011+.036*ch;mz=ss(-.40,-.45,y);h=h*(1-mz)+.0045*mz;L=L*(1-hd)+h*hd
    er=ss(.285,.31,z)*(x>.035)*(y>-.40);L=L*(1-er)+.009*er;L*=1-np.exp(-(((x+e[0])/.019)**2+((y-e[1])/.03)**2+((z-e[2])/.0125)**2)**2)
    nose=ss(-.478,-.488,y)*(z>.165);L*=1-nose;lip=np.exp(-((z-LIP(y))/.004)**2)*(y<MC+.01);L*=1-lip;L=L*(z>-.425)
    f=np.zeros_like(V);f[:]=[0,1,-.22];sd=ss(.02,.09,x)*ss(.12,.0,z);f[:,2]-=.75*sd;f+=lg[:,None]*np.array([0,-.75,-1.4]);f+=hd[:,None]*np.array([0,.2,0]);f[:,2]+=.9*er;f[:,1]+=.6*er
    t=tl>.3;f[t]=[0,.12,-1.];nk=ss(-.14,-.24,y)*(1-hd)*(z<.19);f+=nk[:,None]*np.array([0,.25,-.75]);f[:,0]+=np.sign(V[:,0])*(.35*ch*hd+.15*nk)
    f-=N*(f*N).sum(1)[:,None];r=np.random.default_rng(3);n=len(V);f/=np.linalg.norm(f,axis=1)[:,None]+1e-9
    from scipy.sparse import coo_matrix
    T=F0;i=np.r_[T[:,0],T[:,1],T[:,2]];q=np.r_[T[:,1],T[:,2],T[:,0]];A=coo_matrix((np.ones(len(i)*2),(np.r_[i,q],np.r_[q,i])),(n,n)).tocsr();A.data[:]=1
    for _ in range(4):f=f+A@f*.3;f-=N*(f*N).sum(1)[:,None];f/=np.linalg.norm(f,axis=1)[:,None]+1e-9
    d=np.array(A.sum(1)).ravel();
    for _ in range(2):L=L*.6+(A@L/d)*.4*(L>1e-4)+L*.4*(L<=1e-4)
    return L*sc,f,N
# ---------------- пасть ----------------
def mouth():
    """губы, дёсны, нёбо, зубы, язык. Возвращает [(вершины, грани, цвет, кость)]"""
    P=to(VH);U=P[lu];n=len(U);out=[];c0=U.mean(0)
    def liner(R,bone,up):
        k=np.linspace(-1,1,n);cen=np.array([0,1,0]);rings=[R]
        yb=R[:,1].max();prof=[(.93,.0035,.002,'#140d0d'),(.80,.009*up,.006,'#7a3434'),(.55,.020*up,.012,'#8e4545'),(.0,.024*up,.018,'#7c3a3a')];V=[R];C=[np.tile(rig.lin('#181011'),(n,1))]
        for a,h,b,c in prof:
            Q=R.copy();Q[:,0]*=a;Q[:,2]+=(h*sc*(.75 if up>0 else .26)) if abs(h)>.0036 else up*.0015;Q[:,1]=np.minimum(yb,Q[:,1]+b*sc);V.append(Q);C.append(np.tile(rig.lin(c),(n,1)))
        F=[]
        for j in range(len(V)-1):
            for i in range(n-1):F.append((j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i))
        out.append((np.concatenate(V),F,np.concatenate(C),bone))
    LW=P[ll];liner(U,'head',1);liner(LW,'jaw',-1)
    # зубы вдоль дуги
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(U,axis=0),axis=1))];s/=s[-1];arc=lambda R,u:np.array([np.interp(u,s,R[:,k]) for k in range(3)])
    def tooth(R,u,L_,w,bone,up,lean=0.):
        L_=L_*.66;a=arc(R,u);a=a*[.74,1,1]+[0,.0055,0];a[2]+=up*.004;t=arc(R,min(1,u+.01))-arc(R,max(0,u-.01));t/=np.linalg.norm(t);o_=np.array([-t[1],t[0],0]);o_=o_ if o_[0]*a[0]>0 or o_[1]<0 else -o_;v=[];f=[];m=7
        for j,(h,r) in enumerate(((0,1.),(.35,.92),(.7,.55),(1.,.0))):
            for i in range(m):q=2*math.pi*i/m;v.append(a+np.array([0,0,-up*L_*h])+t*math.cos(q)*w*r+o_*math.sin(q)*w*.72*r+np.array([0,lean*L_*h*h,0]))
        for j in range(3):
            for i in range(m):f.append((j*m+i,j*m+(i+1)%m,(j+1)*m+(i+1)%m,(j+1)*m+i))
        col=np.array([rig.lin('#d9cda8')]*m+[rig.lin('#ece4cc')]*m*2+[rig.lin('#f4efe0')]*m);out.append((np.array(v),f,col,bone))
    for sg in(-1,1):
        g=lambda d:.5+sg*d
        for d in(.018,.052,.086):tooth(U,g(d),.0095,.0042,'head',1);tooth(LW,g(d*.92),.0085,.0036,'jaw',-1)
        tooth(U,g(.150),.019,.0072,'head',1,.12);tooth(LW,g(.118),.016,.0062,'jaw',-1,.12)
        for d,l,w in((.21,.011,.006),(.255,.013,.0075),(.305,.017,.0095),(.36,.014,.009)):tooth(U,g(d),l,w,'head',1);tooth(LW,g(d-.022),l*.9,w*.9,'jaw',-1)
    # язык
    y0,y1=LW[:,1].max()-.01,LW[:,1].min()+.022;m=9;v=[];f=[];cc=[]
    for i in range(m):
        t=i/(m-1);y=y0+(y1-y0)*t;o_=np.argsort(LW[:n//2,1]);zc=float(np.interp(y,LW[:n//2,1][o_],LW[:n//2,2][o_]))-.008;w=.024*(1-.22*t)*math.sqrt(max(.02,1-max(0,(t-.8)/.2)**2))
        for j in range(5):q=(j/4-.5)*2;v.append((q*w,y,zc+.0045*(1-q*q)-.003*(abs(q)<.1)));cc.append(rig.lin('#b0555a') if abs(q)>.1 else rig.lin('#8f3f45'))
    for i in range(m-1):
        for j in range(4):a=i*5+j;f.append((a,a+1,a+6,a+5))
    out.append((np.array(v),f,np.array(cc),'jaw'));return out
def eyeballs(e):
    """глаз — шар с радужкой, верхнее веко на своей кости"""
    o=[];r=.0150
    for x,s_ in((1,'L'),(-1,'R')):
        c=to(hx([[x*abs(e[0]),e[1],e[2]]])[0]);d=np.array([x*.70,-1,.03]);d/=np.linalg.norm(d)
        A_=[(0,'#020202'),(12.5,'#020202'),(13.5,'#7a4a12'),(24,'#d79a34'),(33,'#e0ae52'),(36,'#5a3410'),(38.5,'#080605'),(60,'#0b0807'),(100,'#0b0807')];e1=np.cross(d,[0,0,1.]);e1/=np.linalg.norm(e1);e2=np.cross(e1,d);v=[];col=[];f=[];M_=28
        for an,h in A_:
            for i in range(M_):
                t=2*math.pi*i/M_;an_=math.radians(an);v.append((d*math.cos(an_)+(e1*math.cos(t)+e2*math.sin(t))*math.sin(an_))*r);k_=1+.16*math.sin(i*5.3) if h in('#d79a34','#e0ae52') else 1;col.append(np.array(rig.lin(h))*k_)
        for j in range(len(A_)-1):
            for i in range(M_):f.append((j*M_+i,j*M_+(i+1)%M_,(j+1)*M_+(i+1)%M_,(j+1)*M_+i))
        o.append((np.array(v)+c-d*.0105,f,np.clip(np.array(col),0,1),'head'))
        q=[];f=[];n,m=9,7;R=r*1.09;up=np.array([0,0,1.]);sd=np.cross(d,up);sd/=np.linalg.norm(sd);u2=np.cross(sd,d)
        for i in range(n):
            a=math.pi*(i/(n-1)-.5)*1.05
            for j in range(m):b=math.radians(41+99*j/(m-1));w=d*math.cos(b)+u2*math.sin(b);q.append((w*math.cos(a)+sd*math.sin(a))*R)
        for i in range(n-1):
            for j in range(m-1):t=i*m+j;f.append((t,t+1,t+m+1,t+m))
        o.append((np.array(q)+c-d*.0105,f,np.tile(rig.lin('#2a2019'),(len(q),1)),'lid'+s_))
    return o
def build(anim=None,name='wolf'):
    t=np.load(OUTD+'tex.npz');uv,e=t['uv'],t['eye'];L,fl,N=pelt(e)
    if not os.path.exists(OUTD+'w.npz') or os.environ.get('RW'):
        B=bones();names,W=weights(B);np.savez(OUTD+'w.npz',W=W,names=np.array(names));json.dump({k:[v[0],list(map(float,v[1])),list(map(float,v[2]))] for k,v in B.items()},open(OUTD+'b.json','w'))
    w=np.load(OUTD+'w.npz');W,names=w['W'],list(w['names']);B={k:(v[0],tuple(v[1]),tuple(v[2])) for k,v in json.load(open(OUTD+'b.json')).items()}
    bpy.ops.wm.read_factory_settings(use_empty=True);R=Rig(B);P=to(VH);ex=mouth()+eyeballs(e);n0=len(P)
    def obj(nm,V,F,uvs,nor,mat,col=None,wt=None,bn=None):
        me=bpy.data.meshes.new(nm);me.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(int(i) for i in f) for f in F]);me.update();me.materials.append(bpy.data.materials.new(mat));me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));li=np.zeros(len(me.loops),int);me.loops.foreach_get('vertex_index',li)
        for k,a in enumerate(uvs):u=me.uv_layers.new(name=['UVMap','p1','p2','p3'][k]);u.data.foreach_set('uv',np.asarray(a,float).ravel())
        if col is not None:
            c=me.color_attributes.new('Col','FLOAT_COLOR','POINT');q=np.ones((len(V),4));q[:,:3]=col;c.data.foreach_set('color',q.ravel());me.color_attributes.active_color=c;me.color_attributes.render_color_index=0
        if nor is not None:me.normals_split_custom_set([tuple(x) for x in nor[li]])
        o=bpy.data.objects.new(nm,me);bpy.context.scene.collection.objects.link(o);g={b:o.vertex_groups.new(name=b) for b in B}
        if wt is not None:
            K=np.argsort(-wt,1)[:,:4]
            for i in range(len(V)):
                q=wt[i,K[i]];q=q/q.sum()
                for j,x in zip(K[i],q):
                    if x>.01:g[names[j]].add([i],float(x),'REPLACE')
        else:
            for a,b,k in bn:g[k].add(list(range(a,b)),1.,'REPLACE')
        o.parent=R.o;m=o.modifiers.new('a','ARMATURE');m.object=R.o;return o
    n1=np.abs(fl).sum(1)[:,None];oc=fl/n1;w2=np.where((oc[:,2]<0)[:,None],(1-np.abs(oc[:,[1,0]]))*np.where(oc[:,:2]>=0,1,-1),oc[:,:2]);oc=w2;li=F0.ravel();obj('body',P,F0,[uv.reshape(-1,2),np.c_[P[li,0],1-P[li,1]],np.c_[P[li,2],1-L[li]],np.c_[oc[li,0],1-oc[li,1]]],N,'pelt',None,W)
    V=[];F=[];C=[];bn=[];o=0
    for v,f,c,k in ex:V.append(v);F+=[tuple(i+o for i in q) for q in f];C.append(c);bn.append((o,o+len(v),k));o+=len(v)
    obj('mouth',np.concatenate(V),F,[],None,'flat',np.concatenate(C),None,bn)
    if anim:anim(R,B)
    out=os.path.join(OUT,'..','models',name+'.glb');bpy.context.scene.render.fps=30
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_yup=True,export_apply=False,export_animations=True,export_animation_mode='ACTIONS',export_texcoords=True,export_tangents=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_materials='EXPORT',export_force_sampling=True,export_optimize_animation_size=True,export_skins=True,export_morph=False)
    tang(out,P,fl);print('OK',out,os.path.getsize(out)//1024,'КБ')
def tang(p,P,fl):
    """направление шерсти записывается в касательные"""
    d=bytearray(open(p,'rb').read());n=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+n]);o=20+n+8;tr=cKDTree(P)
    for m in j['meshes']:
        for q in m['primitives']:
            a=q['attributes']
            if 'TANGENT' not in a or j['materials'][q['material']]['name']!='pelt':continue
            def acc(i):A=j['accessors'][i];b=j['bufferViews'][A['bufferView']];s=o+b.get('byteOffset',0)+A.get('byteOffset',0);return s,A['count']
            s,c=acc(a['POSITION']);X=np.frombuffer(bytes(d[s:s+c*12]),np.float32).reshape(-1,3);i=tr.query(np.c_[X[:,0],-X[:,2],X[:,1]])[1];f=fl[i];T=np.c_[f[:,0],f[:,2],-f[:,1],np.ones(c)].astype(np.float32);s,c=acc(a['TANGENT']);d[s:s+c*16]=T.tobytes();print('касательные',c,list(a))
    open(p,'wb').write(d)
if __name__=='__main__':
    if 'tex' in sys.argv:uv=unwrap();A,P,(pt,c)=bake(uv);e=eye(pt,c);np.savez(OUTD+'tex.npz',uv=uv,eye=e,P=P);cv2.imwrite(OUTD+'wolf_a.png',(np.clip(A,0,1)[::-1,:,::-1]*255).astype(np.uint8))
    import wolf7c
    build(wolf7c.anims,'wolf7')
