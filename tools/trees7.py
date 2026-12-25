# 1.7: деревья заново. Ствол с корнями одной цельной поверхностью, кора со своей развёрткой, ветви и листва карточками
import sys;ARG=sys.argv[1:];sys.argv=[sys.argv[0]]
from mk import *
import mk
q=np.random.default_rng(1);U=lambda a,b:q.uniform(a,b);nz=lambda v:np.array(v,float)/(np.linalg.norm(v)+1e-9)
SPR,PIN,BIR,OAK,DED,CHR=24,25,26,27,28,29;LS,LP,LB,LO,LM,LL,LW,LN=30,31,32,33,34,35,36,37
def part(v,f,c,n,uv,third,m):
    P=Part(v,f,'#fff',n=np.array(n,float),mat=float(m));P.c=np.clip(np.array(c,float)*.5,0,1);P.rp=np.c_[np.array(uv,float),np.array(third,float)];return P
def grid(X,C,uv,th,m,N=None):   # X: [ряды][столбцы]
    X=np.array(X,float);R,K=X.shape[:2];f=[(i*K+j,i*K+j+1,(i+1)*K+j+1,(i+1)*K+j) for i in range(R-1) for j in range(K-1)]
    if N is None:
        dv=np.gradient(X,axis=0);wr=np.linalg.norm(X[:,0]-X[:,-1],axis=-1).max()<1e-6;du=np.gradient(X,axis=1)
        if wr:e=(X[:,1]-X[:,-2])*.5;du[:,0]=e;du[:,-1]=e
        N=np.cross(du,dv);N/=np.linalg.norm(N,axis=-1,keepdims=True)+1e-9
    return part(X.reshape(-1,3),f,np.array(C).reshape(-1,3),np.array(N).reshape(-1,3),np.array(uv).reshape(-1,2),np.array(th).reshape(-1),m)
def trunk7(h,r,m,nu=2,tile=1.1,roots=6,rl=3.0,rh=2.2,top=.3,lean=.1,sway=.12,seg=5,col=(1,1,1),col2=None,moss=.5,knots=0,base=None,zs=None):
    """ствол и корни одной поверхностью: у земли круг плавно вытягивается в корневые лапы"""
    a0=U(0,6.28);ph=U(0,6.28);sw=sway*h*.12
    ax=lambda z:np.array([lean*z*math.cos(a0)*.3+sw*(math.sin(z/h*3.6+ph)-math.sin(ph)),lean*z*math.sin(a0)*.3+sw*(math.cos(z/h*3.1+ph)-math.cos(ph)),z])
    A=np.sort((np.arange(roots)+q.uniform(-.24,.24,roots))/roots*2*math.pi);Ln=q.uniform(.72,1.15,roots)*rl*r;Tw=q.uniform(-.35,.35,roots);Hr=q.uniform(.75,1.2,roots)*rh*r
    th=[]   # столбцы гуще на гребнях корней
    for i in range(roots):
        w=((A[(i+1)%roots]-A[i])%(2*math.pi));th+=[A[i]+w*k for k in(np.array([0,.13,.32,.5,.68,.87]) if seg>=6 else np.array([0,.16,.5,.84]) if seg==4 else np.array([0,.09,.20,.36,.64,.80,.91]))]
    th=np.array(th+[th[0]+2*math.pi]);K=len(th);bn=q.uniform(-1,1,(4,3))
    Z=[-.34,-.16,-.06,0,.035,.08,.15,.26,.42,.68,1.05]+list(np.linspace(1.6,h,max(4,int(h/1.25))));Z=np.array([Z_*(r/.3)**.35 if Z_<1.6 else Z_ for Z_ in Z]);Z=Z[np.r_[True,np.diff(Z)>.01]]
    X=[];C=[]
    for z in Z:
        t=max(0,z)/h;R=r*(1-(1-top)*t**.85)*(1+.16*math.exp(-max(0,z)/(1.1*r)));row=[];cr=[]
        for j,a in enumerate(th):
            aj=a if j<K-1 else th[0];e=0.;rid=0.
            for i in range(roots):
                zz=max(z,0)/Hr[i];
                if zz>=1.6:continue
                ex=Ln[i]*(max(0,1-zz/1.6)**2.5)+(Ln[i]*.6*min(1,-z/.3) if z<0 else 0);d=(aj-A[i]-Tw[i]*ex/max(Ln[i],.01)+math.pi)%(2*math.pi)-math.pi
                wid=max(.10,.46*r/(R+ex*.62));g=(1+(d/wid)**2*.42)**-1.6;e=max(e,ex*g)+min(e,ex*g)*.25;rid=max(rid,g*min(1,ex/(.6*r)))
            rr=R+e;rr*=1+.045*math.sin(3*aj+bn[0,0]*3+z*1.3)+.03*math.sin(5*aj+bn[1,1]*3-z*2.1);p=ax(max(0,z))*[1,1,0]+[rr*math.cos(aj),rr*math.sin(aj),z]
            row.append(p);k=1-.45*math.exp(-max(0,z)/.16)*(1-.55*rid);c=np.array(col)*(1-t)+np.array(col2 if col2 is not None else col)*t;ms=moss*rid*math.exp(-max(0,z)/(.55*r+.1))*(.6+.4*math.sin(aj*7+bn[2,2]*9));ms=np.clip(ms,0,1)
            cr.append((c*(1-ms)+np.array([.62,.95,.30])*ms*c.mean()*1.15)*k)
        X.append(row);C.append(cr)
    X=np.array(X);V=np.zeros(X.shape[:2]);V[-1]=Z[-1]
    for i in range(len(Z)-2,-1,-1):V[i]=V[i+1]-np.linalg.norm(X[i+1]-X[i],axis=1)
    u=np.array([k/(K-1) for k in range(K)]);pr=np.linalg.norm(np.diff(X[6],axis=0),axis=1);u=np.r_[0,np.cumsum(pr)];u/=u[-1];UV=np.dstack([np.repeat(u[None]*nu,len(Z),0),-V/tile])
    P=grid(X,C,UV,np.zeros(X.shape[:2]),m);o=[P]
    e=ax(h);tp=part(np.r_[X[-1][:-1],[e+[0,0,r*top*.8]]],[(j,(j+1)%(K-1),K-1) for j in range(K-1)],np.r_[C[-1][:-1],[np.array(C[-1][0])]],np.r_[[nz(x-e+[0,0,.02]) for x in X[-1][:-1]],[[0,0,1.]]],np.r_[UV[-1][:-1],[UV[-1][0]]],np.zeros(K),m);o.append(tp)
    return o,ax,lambda z:r*(1-(1-top)*(max(0,z)/h)**.85)
def bt(pts,rs,m,nu=1,tile=.8,seg=6,col=(1,1,1),col2=None,collar=1.):
    """ветка: у основания раструб, врастает в ствол без шва"""
    p=np.array(pts,float);n=len(p);v=[];C=[];uv=[];d=np.gradient(p,axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True);w=np.cross(d[0],[.12,.23,.96]);w/=np.linalg.norm(w)+1e-9;s=0;X=[]
    for i in range(n):
        w=w-d[i]*(w@d[i]);w/=np.linalg.norm(w);b=np.cross(d[i],w);s+=np.linalg.norm(p[i]-p[i-1]) if i else 0;rr=rs[i]*(1+(collar-1)*(1 if i==0 else .18 if i==1 else 0));X.append([p[i]+rr*(math.cos(a)*w+math.sin(a)*b) for a in np.linspace(0,2*math.pi,seg+1)])
        X[-1][-1]=X[-1][0];c=np.array(col)*(1-i/(n-1))+np.array(col2 if col2 is not None else col)*i/(n-1);C.append([c]*(seg+1));uv.append([(k/seg*nu,-s/tile) for k in range(seg+1)])
    return grid(X,C,uv,np.zeros((n,seg+1)),m)
def curve(b,d,L,up=.3,n=5,wob=.06):   # дуга ветви: тянется к свету
    d=nz(d);s=np.cross(d,[0,0,1]);s=nz(s) if np.linalg.norm(s)>.05 else np.array([1.,0,0]);k=U(-1,1);return [np.array(b)+d*L*t+np.array([0,0,up*L*t*t])+s*L*wob*math.sin(t*4+k*3)*t for t in np.linspace(0,1,n)]
def card(b,d,L,W,ly,droop=0.,lift=0.,sag=.35,seg=3,col=1.,inner=.55,cen=None,up=(0,0,1),roll=0.):
    """карточка ветви. d: куда растёт, droop: провис к концу, sag: края ниже середины; cen: центр кроны для мягкого света"""
    b=np.array(b,float);d=nz(d);s=np.cross(d,up);s=nz(s) if np.linalg.norm(s)>.08 else np.array([1.,0,0]);n0=np.cross(s,d)
    if roll:c,k=math.cos(roll),math.sin(roll);s,n0=s*c+n0*k,n0*c-s*k
    X=[];N=[];C=[];uv=[];th=[];fl=1 if U(0,1)<.5 else -1;col=np.array(col,float)*np.ones(3)
    for i in range(seg+1):
        t=i/seg;p=b+d*L*t+n0*(lift*L*t-droop*L*t*t)
        for j in(-1,0,1):
            x=p+s*W*.5*j-n0*(sag*W*.5*abs(j)*(.35+.65*t));X.append(x);n=n0+s*j*.45+d*.25
            if cen is not None:n=nz(x-np.array(cen))*1.0+n*.35*np.sign(n@(x-np.array(cen))+1e-6)+[0,0,.25]
            N.append(nz(n));C.append(col*(inner+(1-inner)*(.25*abs(j)+.75*t)));uv.append((.5+.5*j*fl*.995,.995-.99*t));th.append(t)
    g=lambda a:np.array(a).reshape(seg+1,3,-1);return grid(g(X),g(C),g(uv),np.array(th).reshape(seg+1,3),ly,g(N))
def conifer7(h,r,R,ly,m,whorl=.52,z0=.9,tr=(1,1,1),per=7,fall=.30,wide=.80,jag=.16,bare=0,rl=2.6,up0=-.05,col=1.):
    o,ax,rad=trunk7(h,r,m,2 if r>.17 else 1,1.0,5,rl,1.9,.10,.05,.06,5,tr);n=int((h*.96-z0)/whorl)
    for i in range(bare):z=U(1.,z0+.2);a=U(0,6.28);b=ax(z);o.append(bt(curve(b,[math.cos(a),math.sin(a),-.12],U(.3,.7),-.1,3),[.028,.018,.004],DED,1,.8,4,(.62,.55,.5)))
    a0=U(0,6)
    for i in range(n+1):
        t=i/n;z=z0+(h*.955-z0)*(t**.94);Rz=R*(1-t)**.80*(1 if t>.06 else .86)+.16;k=max(4,int(round(per*(1-.42*t))));a0+=.9
        for j in range(k):
            a=a0+(j+U(-.2,.2))/k*6.283;L=Rz*U(1-jag,1+jag);e=up0+.55*t**1.6+U(-.06,.06);b=ax(z+U(-.12,.12))
            o.append(card(b,[math.cos(a),math.sin(a),e],L*1.08,L*wide*U(.92,1.12)+.10,ly,fall*(1-.55*t)*U(.7,1.3),.10,.85*(1-.4*t),3 if L>.7 else 2,col*U(.80,1.12)*(.80+.24*t),.42))
            if L>.75:   # побеги, что свисают с лапы: сбоку ёлка не просвечивает
                for sg in(-1,1):aa=a+sg*U(.25,.6);o.append(card(b+np.array([math.cos(a),math.sin(a),e])*L*U(.34,.5)-[0,0,.03],[math.cos(aa),math.sin(aa),-U(.55,1.0)],L*U(.42,.55),L*.42,ly,.1,.1,.5,2,col*U(.60,.82)*(.8+.24*t),.7))
    b=ax(h*.93)
    for a in(0,2.1,4.2):o.append(card(b,[math.cos(a)*.16,math.sin(a)*.16,1],h*.07+.28,.34,ly,0,0,.2,2,col*1.08,.8,up=(math.sin(a),math.cos(a),.1)))
    return o
def crown(o,ends,ly,W,per=4,col=(1,1,1),cen=None,lo=.62,hi=1.12,spr=.55,droop=.12):
    """облака листвы на концах ветвей: карточки веером, снизу и внутри темнее"""
    E=np.array([e for e in ends]);zc=E[:,2];z0,z1=zc.min()-W*.4,zc.max()+W*.5;c0=E.mean(0)-[0,0,(z1-z0)*.22] if cen is None else np.array(cen)
    for e in E:
        out=nz(e-c0)
        for k in range(per):
            a=(k+U(-.3,.3))/per*6.283;d=nz(out*.75+np.array([math.cos(a),math.sin(a),U(-.25,.55)])*1.);w=W*U(.82,1.2);b=e-d*w*.35+q.normal(size=3)*W*.24;t=np.clip((e[2]+d[2]*w*.4-z0)/(z1-z0),0,1);br=(lo+(hi-lo)*t)*U(.88,1.1);hu=U(-.06,.06)
            o.append(card(b,d,w,w*U(.9,1.06),ly,droop,.05,.35,2,np.array(col)*br*np.array([1+hu,1,1-hu]),.78,c0,up=nz(out+q.normal(size=3)*.45)))
    return o
def spread(o,ax,rad,m,z0,z1,n,L,el=(.5,.9),up=.25,sub=3,r0=.55,col=(1,1,1),seg=6,twig=.55,a0=None,Lt=.65):
    """скелет кроны: главные ветви и ветви второго порядка; возвращает концы"""
    E=[];a=U(0,6) if a0 is None else a0
    for i in range(n):
        t=i/max(1,n-1);z=z0+(z1-z0)*t;a+=2.4+U(-.25,.25);l=L*(1-(1-Lt)*t)*U(.85,1.12);e=el[0]+(el[1]-el[0])*t;b=ax(z);r=rad(z)*r0*U(.8,1.05)
        c=curve(b,[math.cos(a),math.sin(a),e],l,up,6);o.append(bt(c,[r*x for x in(1.,.84,.66,.48,.30,.10)],m,1,.9,seg,col,None,1.9));E.append(c[-1])
        for k in range(sub):
            s=.42+.22*k+U(-.06,.06);j=min(4,int(s*5));p=c[j]+(c[j+1]-c[j])*(s*5-j);sg=1 if k%2 else -1;aa=a+sg*U(.6,1.15);cc=curve(p,[math.cos(aa),math.sin(aa),U(.15,.75)],l*twig*U(.75,1.1)*(1.15-s*.5),up,4);o.append(bt(cc,[r*.42,r*.30,r*.18,r*.05],m,1,.9,4,col,None,1.5));E.append(cc[-1])
    return E
T={}
def tree(f):T[f.__name__]=f;return f
@tree
def tree_spruce():return conifer7(8.6,.24,2.05,LS,SPR,.37,.62,(.86,.76,.68))
@tree
def tree_spruce_v2():return conifer7(8.0,.22,1.75,LS,SPR,.36,1.1,(.9,.8,.7),jag=.24,bare=5,per=6)
@tree
def tree_spruce2():return conifer7(6.2,.17,1.6,LS,SPR,.33,.42,(.86,.76,.68),col=np.array([1.08,1.08,1.0]))
@tree
def tree_fir():return conifer7(12.,.33,2.6,LS,SPR,.45,1.3,(.80,.72,.66),8,.38,.74,bare=7,col=np.array([.82,.9,.92]))
@tree
def tree_fir_v2():return conifer7(11.,.30,2.2,LS,SPR,.45,1.9,(.80,.72,.66),7,.42,.78,.26,bare=9,col=np.array([.80,.88,.90]))
@tree
def tree_snow():return conifer7(7.7,.22,1.95,LN,SPR,.38,.6,(.78,.76,.78),fall=.42)
@tree
def tree_snow_v2():return conifer7(7.0,.20,1.7,LN,SPR,.38,.95,(.78,.76,.78),fall=.48,jag=.22,per=6)
@tree
def tree_snow2():return conifer7(5.3,.15,1.45,LN,SPR,.34,.4,(.78,.76,.78),fall=.42)
@tree
def tree_larch():return conifer7(8.9,.21,1.7,LL,PIN,.40,1.4,(.95,.86,.78),6,.22,.72,.2,bare=5)
def pine7(h,r,z0,lean):
    o,ax,rad=trunk7(h,r,PIN,2,1.15,6,2.8,1.9,.32,lean,.16,5,(1.0,.92,.85),(1.55,1.02,.66),.35)
    for i in range(7):z=U(1.6,z0);a=U(0,6.28);o.append(bt(curve(ax(z),[math.cos(a),math.sin(a),.1],U(.3,.8),-.05,3),[.035,.022,.005],DED,1,.8,4,(.7,.62,.56)))
    E=spread(o,ax,rad,PIN,z0,h*.985,9,1.9,(.12,.75),.18,2,.42,(1.35,.95,.66),5,.6,Lt=.5);C=np.mean(E,0);zz=np.array(E)[:,2]
    for e in E:
        out=nz((e-ax(min(h,e[2])))*[1,1,.3]);t=(e[2]-zz.min())/(np.ptp(zz)+.01)
        for k in range(9):a=(k+U(-.3,.3))/4.5*6.283;d=nz(out*.7+[math.cos(a),math.sin(a),U(-.1,.8)]);o.append(card(e-d*.3+q.normal(size=3)*.16,d,U(.75,1.1),U(.7,.92),LP,.10,.06,.35,2,np.array([1.35,1.38,1.2])*(.72+.42*t)*U(.88,1.1),.6))
    return o
@tree
def tree_pine():return pine7(10.6,.27,6.0,.14)
@tree
def tree_pine_v2():return pine7(9.6,.25,5.0,.30)
def birch7(h,r,col,lean=.12,n=9,trc=(1,1,1)):
    o,ax,rad=trunk7(h,r,BIR,1,1.0,5,2.7,1.9,.22,lean,.34,5,trc,trc,.25)
    P=o[0];z=P.v[:,2];k=np.clip(np.exp(-np.maximum(z-.12,0)/.42),0,1)[:,None]*(.80+.14*np.sin(P.v[:,0]*23+P.v[:,1]*17+z*9))[:,None];P.c=P.c*(1-k*np.array([.88,.92,.96]))   # у комля береста тёмная
    E=spread(o,ax,rad,BIR,h*.40,h*.97,n,1.55,(.9,1.5),-.12,2,.36,tuple(np.array(trc)*.62),5,.62,Lt=.45);return crown(o,E,LB,.98,8,col,droop=.32,spr=.4)
@tree
def tree_birch():return birch7(6.6,.155,(1.05,1.05,1.0))
@tree
def tree_birch_v2():return birch7(7.2,.15,(1.0,1.04,1.0),.28,10)
@tree
def tree_birch2():return birch7(5.4,.13,(1.9,1.35,.55),.16,8)
@tree
def tree_aspen():return birch7(7.6,.15,(1.25,1.2,.72),.08,11,(.62,.68,.50))
def oak7(h,r,L,n,ly,W,col,m=OAK,z0=.42,lean=.12,trc=(1,1,1),per=8,sub=3):
    o,ax,rad=trunk7(h,r,m,2,1.25,7,2.9,1.8,.42,lean,.20,5,trc);E=spread(o,ax,rad,m,h*z0,h*.98,n,L,(.35,1.15),.22,sub,.62,trc,7,.62,Lt=.62);E.append(ax(h)+[0,0,.5]);return crown(o,E,ly,W,per,col,None,.55,1.15)
@tree
def tree_oak():return oak7(4.7,.36,2.15,7,LO,1.20,(1,1,1))
@tree
def tree_oak_v2():return oak7(5.2,.33,1.9,8,LO,1.15,(1.06,1.02,.9),lean=.3)
@tree
def tree_maple():return oak7(5.4,.27,1.85,8,LM,1.12,(1,1,1),SPR,.42,.1,(.86,.78,.72))
def bare7(h,r,m,n,col,lean=.3,sub=3,top=.12,L=1.5):
    o,ax,rad=trunk7(h,r,m,1 if r<.25 else 2,1.0,6,3.1,1.9,top,lean,.42,5,col,None,.0 if m==CHR else .3);spread(o,ax,rad,m,h*.36,h*.94,n,L,(.25,1.1),.16,sub,.46,col,5,.6,Lt=.4);return o
@tree
def tree_dead():return bare7(4.8,.2,DED,9,(1.0,.94,.86))
@tree
def tree_dead_v2():return bare7(4.2,.23,DED,7,(.9,.86,.8),.55)
@tree
def tree_burn():return bare7(5.2,.22,CHR,8,(1,1,1))
@tree
def tree_burn2():return bare7(2.7,.27,CHR,3,(1,1,1),.4,1,.55,.9)
@tree
def tree_willow():
    o,ax,rad=trunk7(4.4,.33,OAK,2,1.2,7,3.0,1.9,.42,.4,.35,5,(.92,.95,.85),None,.7);E=spread(o,ax,rad,OAK,1.9,4.3,8,1.75,(.7,1.2),.05,3,.55,(.92,.95,.85),6,.6,Lt=.7);E.append(ax(4.4));C=np.mean(E,0)
    for e in E:
        t=np.clip((e[2]-2.6)/2.6,0,1);out=nz((e-ax(min(4.4,e[2])))*[1,1,0]+[.01,0,0])
        for k in range(4):
            a=math.atan2(out[1],out[0])+(k-1.5)*.95+U(-.3,.3);s=np.array([math.cos(a),math.sin(a),0]);L=U(1.5,2.4)*(.65+.5*t);W_=U(.8,1.1);b=e+s*U(.05,.35)+[0,0,.10];X=[];N=[];Cc=[];uv=[];th=[];sd=np.array([-s[1],s[0],0])
            for i in range(4):
                v=i/3;p=b+s*(.50*math.sin(v*1.7))*.8+[0,0,.16*math.sin(v*3.1)-L*v**1.25]
                if p[2]<.35:p[2]=.35
                for j in(-1,0,1):X.append(p+sd*W_*.5*j-s*.10*abs(j));N.append(nz(s+sd*j*.4+[0,0,.55]));Cc.append(np.array([1.05,1.05,.95])*(.70+.40*t)*(.62+.45*v));uv.append((.5+.49*j,.97-.94*v));th.append(v)
            g=lambda z_:np.array(z_).reshape(4,3,-1);o.append(grid(g(X),g(Cc),g(uv),np.array(th).reshape(4,3),LW,g(N)))
        for k in range(2):a=U(0,6.28);d=nz([math.cos(a),math.sin(a),.35]);o.append(card(e-d*.4,d,1.1,1.0,LB,.25,.05,.3,2,np.array([.82,.98,.80])*(.6+.5*t),.7,C))
    return o
def bush7(R,H,n,ly,col,s=.62,lo=.62):
    o=[];c=np.array([0,0,H*.30])
    for i in range(5):a=i*1.257+U(-.3,.3);o.append(bt(curve([0,0,-.05],[math.cos(a)*.7,math.sin(a)*.7,1.],H*U(.6,.85),.05,4),[.022,.017,.012,.004],SPR,1,.6,4,(.8,.72,.62)))
    for i in range(n):
        t=(i+.5)/n;z=.05+.95*t;a=i*2.4;r=math.sqrt(max(0,1-z*z))*U(.75,1.);d=nz([math.cos(a)*r,math.sin(a)*r,z*.9+.15]);p=np.array([d[0]*R,d[1]*R,max(.06,d[2]*H)])*U(.42,.6);w=s*U(.8,1.2);o.append(card(p-d*w*.15,d,w,w,ly,.12,.05,.4,2,np.array(col)*(lo+(1.1-lo)*z)*U(.86,1.1),.6,c,up=nz(d+q.normal(size=3)*.5)))
    return o
@tree
def bush():return bush7(.66,.80,26,LB,(.86,.98,.84))
@tree
def bush_berry():return bush7(.68,.85,26,LB,(.62,.86,.66))+[ell(.021,['#8f1422','#a81c2a'][i%2],7,5,mat='gloss').tr((.60*math.cos(a)*math.cos(e),.58*math.sin(a)*math.cos(e),.40+.42*math.sin(e))) for i,(a,e) in enumerate([(k*2.4+(k%3)*.05,.05+.10*(k%10)) for k in range(34)])]
@tree
def bush_snow():return bush7(.55,.62,18,LN,(1,1,1),.66)+[ell(.040,'#7fd4ff',6,4,glow=True).tr((.48*math.cos(i*2.4),.48*math.sin(i*2.4),.25+.04*i)) for i in range(9)]
if __name__=='__main__':
    n_=0
    for n in(ARG or T):
        reset();s_=abs(sum(ord(c)*(i+7) for i,c in enumerate(n)));q=np.random.default_rng(s_);P=T[n]();to_mesh(P,n,False);export(n);print(n,sum(len(p.f)*2 for p in P),len(P))
