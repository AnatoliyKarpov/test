# Движения волка: поза тела + точки опоры лап, обратная кинематика в 3D, хвост и уши на пружинах
import numpy as np,math,bpy
from scipy.interpolate import PchipInterpolator
from mathutils import Matrix,Euler,Vector
from rig import SPEED
D2=math.radians;S=lambda t,p=0.:math.sin(2*math.pi*(t+p));C=lambda t,p=0.:math.cos(2*math.pi*(t+p));LG=('fL','fR','bL','bR')
def rot(v):return np.array(Euler([D2(a) for a in v[:3]],'XYZ').to_matrix())
def btw(a,b):return np.array(Vector(a.tolist()).rotation_difference(Vector(b.tolist())).to_matrix())
KEYS=['bx','by','bz','brx','bry','brz','s1','s1y','s1z','s2','s2y','s2z','cx','cy','cz','nx','ny','nz','hx','hy','hz','jaw','ear','earo','tl','tly','tlc','fur','roll','lid','lip','nose']+[l+k for l in LG for k in('f','x','z','p','t','c')]
# bx вбок, by вперёд, bz вверх, brx нос вниз, bry крен, brz поворот; лапа: f вперёд, x наружу, z вверх, p наклон пясти, t носок вниз, c — лопатка
Z={k:0. for k in KEYS}
def P(**k):
    d=dict(Z)
    for a,v in k.items():
        if a in d:d[a]=v
        elif a[:2] in LG:
            for q,x in zip('fxzptc',v):d[a[:2]+q]=x
        else:raise KeyError(a)
    return d
class Wolf:
    def __init__(s,B):
        s.B=B;s.h={n:np.array(B[n][1]) for n in B};s.t={n:np.array(B[n][2]) for n in B};s.H=.84;s.over=0
    def fk(s,q):
        o={}
        for n,(p,a,b) in s.B.items():
            L,tr=q.get(n,(np.eye(3),None))
            if p is None:o[n]=(L,s.h[n].copy())
            else:Rp,Hp=o[p];h=Hp+Rp@(s.h[n]-s.h[p]);h=h+(Rp@tr if tr is not None else 0);o[n]=(Rp@L,h)
        return o
    def solve(s,d,ground=True):
        q={};H=s.H
        q['body']=(rot((d['brx'],d['bry'],d['brz'])),np.array([d['bx'],-d['by'],d['bz']])*H)
        q['spine']=(rot((d['s1'],d['s1y'],d['s1z'])),None);q['spine2']=(rot((d['s2'],d['s2y'],d['s2z'])),None);q['chest']=(rot((d['cx'],d['cy'],d['cz'])),None)
        q['neck']=(rot((d['nx']*.55,d['ny']*.5,d['nz']*.5)),None);q['neck2']=(rot((d['nx']*.45,d['ny']*.5,d['nz']*.5)),None);q['head']=(rot((d['hx'],d['hy'],d['hz'])),None);q['jaw']=(rot((d['jaw']-2.5,0,0)),None)
        for a,x in(('L',1),('R',-1)):q['ear'+a]=(rot((-d['ear'],x*d['earo'],-x*d['ear']*.35)),None)
        q['nose']=(rot((d['nose']*2.2,0,0)),np.array([0,0,d['nose']*.0012]))
        for a,x in(('L',1),('R',-1)):q['lid'+a]=(rot((72*d['lid'],0,0)),None);q['lip'+a]=(np.eye(3),np.array([x*.002,.003,.0125])*d['lip'])
        for i in range(1,6):q['tail%d'%i]=(rot((-d['tl']*(.42,.24,.16,.1,.08)[i-1]+d['tlc'],0,d['tly']*(.3,.25,.2,.15,.1)[i-1])),None)
        F=s.fk(q)
        for l in LG:
            x=1 if l[1]=='L' else -1;fr=l[0]=='f';pn=l+'F';par='chest' if fr else 'body'
            if fr:
                sc=d[l+'c'];q[l+'S']=(rot((-sc,0,0)),np.array([0,0,.10*abs(sc)/60*H*.3]));Rp,Hp=F['chest'];SR=Rp@q[l+'S'][0];SH=Hp+Rp@(s.h[l+'S']-s.h['chest']);root=SH+SR@(s.h[l+'U']-s.h[l+'S'])
            else:Rp,Hp=F['body'];SR=Rp;root=Hp+Rp@(s.h[l+'U']-s.h['body'])
            pw=s.t[pn]+np.array([x*d[l+'x'],-d[l+'f'],d[l+'z']])*H
            yaw=d['brz']*(0 if ground else 1);kr=float(np.clip((abs(d['bry'])-30)/40,0,1));RF=rot((0,d['bry']*kr,0))@rot((d[l+'p'],0,0));wr=pw-RF@(s.t[pn]-s.h[pn])
            a=s.t[l+'U']-s.h[l+'U'];b=s.t[l+'L']-s.h[l+'L'];l1,l2=np.linalg.norm(a),np.linalg.norm(b);v=wr-root;D=np.linalg.norm(v);mx=(l1+l2)*.997
            if D>mx:s.over=max(s.over,D-mx);wr=root+v/D*mx;D=mx
            D=max(D,abs(l1-l2)*1.05);u=(wr-root)/np.linalg.norm(wr-root);pole=SR@np.array([x*.10,1. if fr else -1.,0.]);pl=pole-u*(pole@u);pl/=np.linalg.norm(pl);ca=np.clip((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1);el=root+u*l1*ca+pl*l1*math.sqrt(1-ca*ca)
            WU=btw(SR@a/l1,(el-root)/l1)@SR;WL=btw(WU@b/l2,(wr-el)/np.linalg.norm(wr-el))@WU
            q[l+'U']=(SR.T@WU,None);q[l+'L']=(WU.T@WL,None);q[pn]=(WL.T@RF,None);q[l+'T']=(RF.T@rot((d[l+'t'],0,0)),None)
        if d['roll']:q['root']=(rot((0,d['roll'],0)),None)
        return q
def spring(x,dt,f,z,loop,n=3):
    """мягкое отставание: пружина частоты f, затухание z"""
    x=np.asarray(x,float);w=2*math.pi*f;y=x[0];v=0;out=np.zeros_like(x);sub=6;N=len(x)
    for r in range(n if loop else 1):
        for i in range(N):
            t0=x[i-1] if i else(x[-2] if loop else x[0])
            for k in range(sub):tg=t0+(x[i]-t0)*(k+1)/sub;a=w*w*(tg-y)-2*z*w*v;v+=a*dt/sub;y+=v*dt/sub
            out[i]=y
    return out
def swing(u,Sd,lift,fr,curl):
    """перенос лапы: отрыв, подтянуть, вынести вперёд, чуть вернуть и поставить"""
    e=u*u*(3-2*u);f=-.5+e*1.0+.07*math.sin(math.pi*max(0,(u-.55)/.45)) ;z=lift*(math.sin(math.pi*min(1,u**.72)))**1.25
    c=math.sin(math.pi*min(1,u/.72))**1.0 if u<.72 else -.16*math.sin(math.pi*(u-.72)/.28);return Sd*f,z,curl*c,curl*.75*max(0,math.sin(math.pi*min(1,u/.8)))
def gait(T,Sd,duty,ph,lift,curl,body,name,H=.84,push=(26,34),xin=0.):
    SPEED[('Rig',name)]=Sd*H/(duty*T)
    def f(t):
        d=dict(Z);d.update(body(t))
        for l,p in zip(LG,ph):
            u=(t+p)%1;fr=l[0]=='f';cu=curl[0] if fr else curl[1];li=lift*(1. if fr else .85)
            if u<duty:
                k=u/duty;q=max(0,(k-.62)/.38);fw=Sd*(.5-k);pp=push[0 if fr else 1]*q*q;d[l+'p']+=pp;d[l+'f']+=fw;d[l+'z']+=.020*q*q;d[l+'t']+=8*q*q
                d[l+'c']+=(22 if fr else 0)*(.5-k)*Sd/.6
            else:
                k=(u-duty)/(1-duty);a,z,c,tt=swing(k,Sd,li,fr,cu);p0=push[0 if fr else 1]*(1-k)**3;d[l+'f']+=a;d[l+'z']+=z+.020*(1-k)**4;d[l+'p']+=c+p0;d[l+'t']+=tt+8*(1-k)**3;d[l+'c']+=22*(a/Sd)*Sd/.6 if fr else 0
            d[l+'x']-=xin
        return d
    return f
def keyed(L,ks):
    """ключевые позы -> гладкая кривая без перелётов"""
    ts=np.array([k[0] for k in ks],float);M=np.array([[k[1].get(q,0.) for q in KEYS] for k in ks]);I=PchipInterpolator(ts,M,axis=0);return lambda t:dict(zip(KEYS,I(min(max(t,ts[0]),ts[-1]))))
def mix(a,**k):
    d=dict(a)
    for n,v in P(**k).items():d[n]=d[n]+v if v else d[n]
    return d
EVIL={'snarl':.9,'attack1':1.,'attack2':1.,'attack3':1.,'roar':1.,'slam':.9,'graze':.3}
def dress(nm,d,t,L):
    d=dict(d);bl=lambda c,w=.085:max(0,1-abs((t-c)*L)/w)
    if nm in EVIL:d['lip']+=EVIL[nm]*(min(1,t*7)*min(1,(1-t)*5) if nm not in('snarl','graze') else 1);d['nose']+=.9*d['lip']
    if nm.startswith('death'):d['lid']=.72*float(np.clip((t-.45)/.25,0,1));return d
    if nm=='sleep':d['lid']=1.;return d
    if nm in('howl','cast'):d['lid']=max(0,min(1,(t-.22)*9))*max(0,min(1,(.86-t)*9))*.9
    if nm in('hurt','hurt2','shake'):d['lid']=.85*max(0,math.sin(math.pi*min(1,t*1.15)))
    if L>1.9 and nm not in('howl','snarl'):
        for c in(.07,.31,.335,.55,.74,.93):d['lid']=max(d['lid'],min(1,1.25*bl(c)))
    if nm in('idle','lie','sniff'):d['nose']+=(.7 if nm!='sniff' else 1.3)*S(t*L*4.5)*max(0,S(t*(3 if nm!='sniff' else 5),.1))
    if nm=='snarl':d['lid']=.22+.1*S(3*t)
    if nm.startswith('attack'):d['lid']=.25
    return d
def bake(R,W,name,L,f,loop,fps=30,tail=(2.2,.32),lag=(3.4,.62),amp=1.,settle=True):
    n=max(2,int(round(L*fps)));L=n/fps;dt=1/fps;ts=np.arange(n+1)/n;D=[dress(name,f(t),t,L) for t in ts];A={k:np.array([d[k] for d in D]) for k in KEYS}
    def df(x):
        if loop:y=x[:-1];g=(np.roll(y,-1)-np.roll(y,1))/(2*dt);return np.r_[g,g[0]]
        return np.gradient(x,dt)
    # хвост и уши отстают от тела
    vz=df(A['bz']-.35*np.sin(np.radians(A['brx']))*0);vr=df(A['brz']+A['s1z']*0);vp=df(A['brx'])
    A['tl']=spring(A['tl']-vz*22*amp+vp*.10,dt,*tail,loop);A['tly']=spring(A['tly']-vr*.16*amp,dt,tail[0]*.85,tail[1],loop)
    hv=df(A['nx']+A['hx']);hr=df(A['nz']+A['hz']);A['ear']=spring(A['ear']+np.clip(hv*.02,-14,14),dt,5.,.4,loop);A['earo']=spring(A['earo']+np.clip(hr*.02,-10,10),dt,5.,.4,loop)
    if loop:
        for k in('tl','tly','ear','earo'):A[k][-1]=A[k][0]
    act=bpy.data.actions.new(name);act.use_fake_user=True;R.o.animation_data.action=act;pr={}
    for i in range(n+1):
        d={k:A[k][i] for k in KEYS};q=W.solve(d)
        for bn in W.B:
            M,tr=q.get(bn,(np.eye(3),None));pb=R.o.pose.bones[bn];RR=R.R[bn];Q=(RR.inverted()@Matrix(M.tolist())@RR).to_quaternion()
            if bn in pr and pr[bn].dot(Q)<0:Q.negate()
            pr[bn]=Q.copy();pb.rotation_quaternion=Q;pb.keyframe_insert('rotation_quaternion',frame=1+i)
            if tr is not None or bn=='root':pb.location=RR.inverted()@Vector((tr if tr is not None else np.zeros(3)).tolist());pb.keyframe_insert('location',frame=1+i)
    R.o.animation_data.action=None
    for pb in R.o.pose.bones:pb.rotation_quaternion=(1,0,0,0);pb.location=(0,0,0)
def anims(R,B,only=None):
    W=Wolf(B);SPEED.clear();todo=[]
    def add(nm,L,f,loop=False,**k):
        if only and nm not in only:return
        W.over=0;bake(R,W,nm,L,f,loop,**k);print(nm,round(L,2),'недотяг',round(W.over*1000),'мм')
    up=dict(nx=-2,hx=2)
    # ---------- стоит: дышит, переносит вес, слушает, принюхивается ----------
    LK=keyed(1,[(0,P()),(.09,P()),(.135,P(nz=20,hz=16,hy=-5,nx=-5,earo=6,s2z=2,cz=2)),(.27,P(nz=22,hz=18,hy=-6,nx=-5,earo=6,s2z=2,cz=2)),(.33,P(nz=6,hz=2,nx=4,hx=2)),(.40,P(nz=-3,nx=14,hx=10)),(.47,P(nz=-5,nx=15,hx=13)),(.52,P(nz=0,nx=0,hx=-6)),(.56,P(nz=-18,hz=-15,hy=7,nx=-6,earo=-5,s2z=-2,cz=-2)),(.72,P(nz=-20,hz=-17,hy=8,nx=-6,earo=-5,s2z=-2,cz=-2)),(.79,P(nz=-4,hz=-2,nx=-2)),(1,P())])
    def idle(t):
        d=LK(t);w=S(t,.05);b=S(5*t);sn=max(0,math.sin(math.pi*min(1,max(0,(t-.38)/.11))))
        d['bx']+=.018*w;d['bry']+=1.2*w;d['bz']+=-.012+.004*b-.004*abs(w);d['s1']+=.5*b;d['s2']+=-.4*b;d['cx']+=-.5*b;d['nx']+=.8*b;d['tly']+=9*S(2*t)+5*S(3*t,.2);d['tl']+=3*S(2*t,.3);d['jaw']+=0;d['hx']+=sn*1.6*S(26*t)
        d['ear']+=22*max(0,S(3*t,.1))**12+16*max(0,S(5*t,.52))**14;d['fLf']+=.03;d['fRf']+=-.02;d['bLf']+=-.06;d['bRf']+=.05
        for l in('bL',):d[l+'p']+=4
        return d
    add('idle',8.,idle,True)
    # ---------- ход ----------
    def bw(t):return dict(bz=-.030+.010*C(2*t,.12),bx=.012*S(t,.05),bry=2.2*S(t,.1),brz=2.6*S(t,.32),brx=.8*S(2*t,.2),s1z=-2.4*S(t,.32),s2z=-1.8*S(t,.30),cz=2.*S(t,.1),cy=-2.5*S(t,.1),s1=.8*S(2*t),cx=1.2*S(2*t,.35),nx=9+3.2*S(2*t,.42),hx=-5-2.2*S(2*t,.38),nz=-1.6*S(t,.1),jaw=1.5+1.5*S(2*t),ear=2,tl=4,tly=7*S(t,.2))
    add('walk',.92,gait(.92,.62,.62,(0,.5,.76,.26),.085,(62,42),bw,'walk',push=(24,30),xin=.022),True)
    def bt(t):return dict(bz=-.055+.028*C(2*t,.02),bry=1.6*S(t,.1),brz=2.*S(t,.25),brx=1.+.8*S(2*t,.3),s1z=-2.*S(t,.25),s2z=-1.5*S(t,.25),cz=1.8*S(t,.05),cy=-1.8*S(t,.1),s1=1.4*S(2*t,.1),s2=-1.*S(2*t,.1),cx=1.2*S(2*t,.3),nx=11+2.2*S(2*t,.45),hx=-8-1.8*S(2*t,.42),jaw=6+3*S(2*t,.2),ear=6,tl=-10,tly=5*S(t,.2))
    add('trot',.48,gait(.48,.66,.42,(0,.5,.52,.02),.14,(78,52),bt,'trot',push=(30,38),xin=.03),True)
    def br(t,k=1.,low=0.):
        fl=C(t,-.88);ex=max(0,-fl);g=max(0,fl) # собран — вытянут
        return dict(bz=-.070-low+.050*C(2*t,-.86)*k,brx=(1.5+3.5*S(t,-.30)-.55*(21*fl-2))*k,bry=1.5*S(t,.2),brz=1.5*S(t,.1),s1=(11*fl-1)*k,s2=(10*fl-1)*k,cx=(6*fl-2)*k,cy=-1.5*S(t,.2),nx=13+(-13*fl-6*S(t,-.30))*k,hx=-4+(-5*fl+3*S(t,-.22))*k,jaw=14+5*S(t,.1),ear=30,earo=4,tl=-52+9*S(t,.4),tly=5*S(t,.3))
    add('run',.46,gait(.46,.72,.21,(.52,.40,.0,.115),.20,(88,60),br,'run',push=(34,44),xin=.03),True)
    add('lope',.60,gait(.60,.68,.31,(.50,.36,.0,.14),.14,(74,50),lambda t:br(t,.62),'lope',push=(30,38),xin=.03),True)
    # крадётся: лопатки выше спины, голова ниже плеч, взгляд не качается
    def bs(t):return dict(bz=-.165+.006*C(2*t),bx=.010*S(t,.05),bry=1.8*S(t,.1),brz=2.2*S(t,.32),brx=4.,s1=-3,s1z=-2.*S(t,.32),s2z=-2.*S(t,.30),cx=5.,cy=-2.4*S(t,.1),cz=1.6*S(t,.1),nx=27,hx=-27,nz=-1.6*S(t,.1),jaw=1,ear=8,earo=-4,tl=16,tly=3*S(t,.1))
    add('stalk',1.36,gait(1.36,.46,.70,(0,.5,.77,.27),.075,(58,40),bs,'stalk',push=(20,26),xin=.028),True)
    # ---------- скалится перед броском: переминается на полусогнутых ----------
    def sn(t):
        a=S(2*t);return mix(P(bz=-.10,brx=3,cx=3,nx=22,hx=-15,ear=42,earo=8,tl=-16,fLf=.07,fRf=-.02,bLf=-.05,bRf=.07,fLx=.02,fRx=.02,bLx=.02,bRx=.02),bx=.022*S(t),bry=1.6*S(t),bz=.006*S(4*t),jaw=11+3*S(9*t)+2*S(3*t),nz=5*S(t,.2),hz=4*S(t,.1),hy=5*S(t,.35),hx=.9*S(17*t),tly=5*a,cx=1.*S(4*t))
    add('snarl',2.4,sn,True)
    # ---------- укусы ----------
    G=dict(bz=-.17,by=-.13,brx=3,s1=6,s2=4,cx=3,nx=16,hx=-14,jaw=10,ear=46,tl=-6,fL=(.05,0,0,0,0,0),fR=(-.03,0,0,0,0,0),bL=(-.02,0,0,8,0),bR=(.06,0,0,0,0))
    add('attack1',.86,keyed(1,[(0,P()),(.20,P(**{**G,'bz':-.12,'by':-.07})),(.32,P(**G)),(.42,P(by=.20,bz=.03,brx=3,s1=-7,s2=-7,cx=-4,nx=-8,hx=-10,jaw=36,ear=48,tl=-34,fL=(.42,0,.26,52,50,18),fR=(.36,0,.20,40,46,16),bL=(-.12,0,.02,34,14),bR=(-.06,0,.02,30,12))),(.485,P(by=.33,bz=.0,brx=5,s1=-6,s2=-5,cx=2,nx=2,hx=2,hz=5,jaw=42,ear=50,tl=-30,fL=(.52,.02,.10,8,14,20),fR=(.46,.02,.05,4,10,18),bL=(-.16,0,.03,46,20),bR=(-.10,0,.03,40,16))),(.53,P(by=.35,bz=-.03,brx=3,cx=6,nx=14,hx=6,hz=-8,hy=10,jaw=2,ear=46,tl=-22,fL=(.52,.02,0,-6,0,18),fR=(.44,.02,0,-4,0,16),bL=(-.02,0,.08,40,30),bR=(-.04,0,.03,34,20))),(.60,P(by=.33,bz=-.07,brx=5,cx=6,nx=16,hx=4,hz=16,nz=10,hy=-14,jaw=3,ear=44,tl=-16,fL=(.50,.02,0,0,0,16),fR=(.42,.02,0,0,0,14),bL=(.20,0,.02,8,6),bR=(.10,0,.05,24,20))),(.67,P(by=.29,bz=-.08,brx=4,cx=4,nx=14,hx=2,hz=-15,nz=-9,hy=12,jaw=4,ear=40,tl=-14,fL=(.50,0,0,0,0,14),fR=(.40,0,0,0,0,12),bL=(.22,0,0,0,0),bR=(.22,0,0,0,0))),(.82,P(by=.12,bz=-.06,brx=2,nx=8,hx=-2,jaw=8,ear=26,tl=-6,fL=(.16,0,.07,40,30,8),fR=(.40,0,0,4,0,10),bL=(.20,0,0,8,0),bR=(.02,0,.05,24,16))),(1,P())]),tail=(2.6,.35))
    # хватка снизу за ногу: рывок и мотание головой
    add('attack2',.96,keyed(1,[(0,P()),(.16,P(bz=-.11,by=-.05,nx=16,hx=-10,nz=-10,jaw=8,ear=44,fL=(.04,0,0,0,0),bR=(.05,0,0,0,0))),(.34,P(bz=-.20,by=-.06,brx=5,cx=5,nx=26,hx=-14,nz=-22,hz=-14,hy=-12,jaw=20,ear=46,tl=-10,fL=(.08,.03,0,0,0,4),fR=(.0,.03,0,0,0,0))),(.46,P(bz=-.20,by=.18,brx=6,brz=6,cx=6,cz=6,nx=30,hx=-14,nz=16,hz=12,hy=22,jaw=40,ear=48,tl=-26,fL=(.36,.04,.02,10,12,14),fR=(.20,.04,0,0,0,8),bL=(-.12,0,.02,30,10),bR=(-.05,0,.01,22,6))),(.515,P(bz=-.20,by=.22,brx=6,brz=8,cx=6,cz=8,nx=30,hx=-10,nz=22,hz=18,hy=30,jaw=2,ear=46,tl=-24,fL=(.38,.04,0,0,0,14),fR=(.20,.04,0,0,0,8),bL=(-.10,0,.02,34,12),bR=(-.03,0,.01,20,6))),(.60,P(bz=-.17,by=.13,brx=5,brz=-4,cx=5,cz=-8,nx=28,hx=-8,nz=-24,hz=-16,hy=-26,jaw=3,ear=44,tl=-16,tly=20,fL=(.36,.04,0,4,0,12),fR=(.20,.04,0,0,0,6),bL=(-.02,0,.02,18,8),bR=(-.02,0,0,12,0))),(.68,P(bz=-.16,by=.06,brx=4,brz=4,cx=4,cz=7,nx=25,hx=-6,nz=20,hz=14,hy=22,jaw=3,ear=42,tl=-14,tly=-20,fL=(.30,.03,.0,8,0,10),fR=(.18,.03,0,0,0,6),bL=(-.04,0,0,10,0),bR=(-.03,0,0,8,0))),(.76,P(bz=-.13,by=0,brx=3,cz=-3,nx=20,hx=-5,nz=-8,hz=-4,hy=-8,jaw=6,ear=36,tl=-10,fL=(.12,.02,.06,38,28,4),fR=(.16,.02,0,0,0,4))),(1,P())]),tail=(2.6,.35))
    # прыжок на грудь
    add('attack3',1.2,keyed(1,[(0,P()),(.14,P(bz=-.12,by=-.08,nx=14,hx=-12,ear=44)),(.27,P(bz=-.24,by=-.15,brx=-2,s1=9,s2=6,nx=8,hx=-14,jaw=8,ear=46,tl=10,fL=(.02,0,0,0,0),fR=(-.06,0,0,0,0),bL=(.06,0,0,-6,0),bR=(.10,0,0,-6,0))),(.38,P(bz=.16,by=.10,brx=-34,s1=-9,s2=-8,cx=-5,nx=14,hx=2,jaw=24,ear=48,tl=-26,fL=(.34,0,.62,84,70,18),fR=(.26,0,.54,80,70,16),bL=(-.06,0,0,34,6),bR=(0,0,0,30,6))),(.48,P(bz=.24,by=.44,brx=-30,s1=-7,s2=-6,cx=2,nx=22,hx=8,jaw=42,ear=50,tl=-34,fL=(.80,.03,.70,20,44,24),fR=(.74,.03,.64,16,40,22),bL=(.12,0,.10,56,40),bR=(.20,0,.08,50,36))),(.53,P(bz=.20,by=.50,brx=-22,s1=-2,cx=6,nx=30,hx=14,hz=8,jaw=3,ear=48,tl=-30,fL=(.82,.03,.56,10,30,24),fR=(.76,.03,.50,8,28,22),bL=(.26,0,.14,48,40),bR=(.34,0,.12,44,36))),(.66,P(bz=-.08,by=.52,brx=7,s1=4,cx=5,nx=12,hx=-6,jaw=12,ear=40,tl=-10,fL=(.70,.02,0,-4,0,18),fR=(.60,.02,0,0,0,14),bL=(.40,0,.14,40,34),bR=(.46,0,.10,34,30))),(.76,P(bz=-.16,by=.36,brx=5,s1=6,cx=4,nx=12,hx=-8,jaw=10,ear=34,tl=-4,fL=(.52,.02,0,0,0,12),fR=(.40,.02,0,0,0,8),bL=(.42,0,0,-4,0),bR=(.46,0,0,-4,0))),(.88,P(bz=-.07,by=.14,brx=2,nx=6,hx=-3,jaw=6,ear=20,fL=(.18,0,.07,40,30,6),fR=(.34,0,0,8,0,8),bL=(.24,0,.03,16,10),bR=(.10,0,.06,28,18))),(1,P())]),tail=(2.6,.35))
    # ---------- получил удар ----------
    for nm,x in(('hurt',1),('hurt2',-1)):add(nm,.5,keyed(1,[(0,P()),(.16,P(bx=.07*x,by=-.10,bz=-.10,bry=8*x,brz=-5*x,s1z=-7*x,s2z=-8*x,cz=-6*x,cx=-3,nx=-12,nz=-22*x,hx=8,hz=-14*x,hy=-14*x,jaw=30,ear=54,tl=26,fL=(-.05,.02,0,0,0),fR=(-.02,.02,0,0,0),**({'bL':(.02,.02,.05,20,20)} if x>0 else {'bR':(.02,.02,.05,20,20)}))),(.36,P(bx=.05*x,by=-.09,bz=-.13,bry=4*x,s1z=-4*x,cz=-3*x,nx=6,nz=-10*x,hx=-4,jaw=16,ear=50,tl=20,fL=(-.05,.02,0,0,0),fR=(-.02,.02,0,0,0))),(1,P())]))
    # ---------- вой: собрался, поднял морду, тянет, опустил ----------
    hw=keyed(1,[(0,P()),(.10,P(bz=-.02,nx=12,hx=8,ear=6)),(.24,P(bz=-.05,by=-.03,brx=-6,s1=-2,cx=-6,nx=-40,hx=-26,jaw=7,ear=34,tl=6,fL=(.05,0,0,0,0),bR=(.05,0,0,0,0))),(.34,P(bz=-.05,by=-.035,brx=-7,s1=-2,cx=-8,nx=-46,hx=-36,jaw=20,ear=40,tl=5,fL=(.05,0,0,0,0),bR=(.05,0,0,0,0))),(.60,P(bz=-.05,by=-.035,brx=-7,s1=-2,cx=-8,nx=-44,nz=5,hx=-37,hz=5,jaw=23,ear=40,tl=5,fL=(.05,0,0,0,0),bR=(.05,0,0,0,0))),(.80,P(bz=-.05,by=-.03,brx=-6,cx=-7,nx=-41,nz=-4,hx=-32,jaw=14,ear=38,tl=5,fL=(.05,0,0,0,0),bR=(.05,0,0,0,0))),(.90,P(bz=-.02,nx=-12,hx=-6,jaw=4,ear=14)),(1,P())])
    add('howl',3.4,lambda t:mix(hw(t),jaw=1.4*S(18*t)*(.3<t<.8),nx=.7*S(14*t)*(.3<t<.8),s1=.6*S(9*t)))
    add('cast',1.4,lambda t:hw(t*.62+.0 if t<.75 else .465+(t-.75)*2.14))
    # лай-рык с наскоком
    rk=keyed(1,[(0,P()),(.14,P(bz=-.13,by=-.06,nx=20,hx=-16,jaw=9,ear=46,tl=-14,fL=(.05,.02,0,0,0),fR=(-.03,.02,0,0,0))),(.24,P(bz=-.08,by=.07,brx=-3,nx=4,hx=-10,jaw=36,ear=48,tl=-24,fL=(.10,.02,.05,20,20),fR=(.02,.02,.04,20,16))),(.31,P(bz=-.12,by=.05,nx=16,hx=-13,jaw=8,ear=46,tl=-20,fL=(.10,.02,0,0,0),fR=(.02,.02,0,0,0))),(.40,P(bz=-.07,by=.09,brx=-3,nx=2,hx=-8,hz=6,jaw=38,ear=48,tl=-24,fL=(.12,.02,.04,20,16),fR=(.05,.02,.04,18,14))),(.48,P(bz=-.13,by=.06,nx=18,hx=-14,jaw=10,ear=46,tl=-20,fL=(.12,.02,0,0,0),fR=(.05,.02,0,0,0))),(.80,P(bz=-.12,by=.02,nx=22,hx=-15,nz=6,jaw=13,ear=44,tl=-16,fL=(.10,.02,0,0,0),fR=(.02,.02,0,0,0))),(1,P())])
    add('roar',2.2,lambda t:mix(rk(t),jaw=2.*S(22*t)*(t>.45)*(t<.92),hx=.8*S(28*t)*(t>.45)*(t<.92),bx=.012*S(3*t)))
    # встал на дыбы и обрушился лапами
    add('slam',1.3,keyed(1,[(0,P()),(.2,P(bz=-.20,by=-.08,s1=8,s2=5,nx=8,hx=-10,ear=44,bL=(.04,0,0,0,0),bR=(.08,0,0,0,0))),(.42,P(bz=.12,by=.0,brx=-34,s1=-8,s2=-7,cx=-4,nx=22,hx=10,jaw=34,ear=48,tl=-10,fL=(.36,.03,.98,60,60,20),fR=(.28,.03,.88,66,60,18),bL=(.06,.02,0,14,0),bR=(.0,.02,0,18,0))),(.5,P(bz=-.02,by=.16,brx=-6,s1=2,cx=4,nx=16,hx=2,jaw=30,ear=48,tl=-26,fL=(.50,.03,.10,6,10,18),fR=(.42,.03,.06,6,8,16),bL=(.05,.02,0,22,0),bR=(0,.02,0,26,0))),(.56,P(bz=-.16,by=.14,brx=7,s1=6,cx=6,nx=20,hx=-4,jaw=16,ear=46,tl=-16,fL=(.46,.03,0,0,0,14),fR=(.38,.03,0,0,0,12),bL=(.05,.02,0,8,0),bR=(0,.02,0,10,0))),(.74,P(bz=-.12,by=.10,brx=4,nx=16,hx=-8,jaw=12,ear=40,fL=(.40,.02,0,0,0,10),fR=(.30,.02,0,0,0,8))),(1,P())]))
    # ---------- ест: упёрся лапами, рвёт, мотает, глотает ----------
    eb=dict(bz=-.13,brx=7,s1=2,cx=9,ear=16,tl=8,fL=(.12,.03,0,0,0,6),fR=(-.03,.03,0,0,0,0),bL=(-.04,.01,0,6,0),bR=(.05,.01,0,0,0));N0=dict(nx=47,hx=-6)
    add('graze',5.,keyed(1,[(0,P(**eb,**N0,jaw=6)),(.06,P(**eb,nx=49,hx=-4,jaw=24)),(.10,P(**eb,nx=51,hx=-4,jaw=3)),(.16,P(**{**eb,'by':-.05,'bz':-.15},nx=44,hx=-10,hy=16,hz=10,jaw=2)),(.21,P(**{**eb,'by':-.06,'bz':-.15},nx=43,hx=-11,hy=-18,hz=-12,jaw=2)),(.26,P(**{**eb,'by':-.07,'bz':-.15},nx=41,hx=-12,hy=16,hz=10,jaw=2)),(.31,P(**eb,nx=28,hx=-8,jaw=8)),(.36,P(**eb,nx=24,hx=-14,jaw=22)),(.40,P(**eb,nx=26,hx=-12,jaw=4)),(.44,P(**eb,nx=24,hx=-16,jaw=20)),(.48,P(**eb,nx=28,hx=-10,jaw=3)),(.56,P(**eb,**N0,jaw=5)),(.61,P(**eb,nx=49,hx=-4,nz=6,jaw=22)),(.65,P(**eb,nx=51,hx=-4,nz=6,jaw=2)),(.73,P(**{**eb,'by':-.07,'bz':-.16},nx=41,hx=-12,nz=4,hy=-14,jaw=2)),(.80,P(**eb,nx=30,hx=-10,jaw=20)),(.84,P(**eb,nx=30,hx=-10,jaw=3)),(.88,P(**eb,nx=28,hx=-12,jaw=18)),(.93,P(**eb,nx=38,hx=-6,jaw=4)),(1,P(**eb,**N0,jaw=6))]),True)
    # ---------- нюхает землю ----------
    sf=keyed(1,[(0,P()),(.14,P(bz=-.07,brx=4,cx=6,nx=45,hx=-4,fL=(.06,0,0,0,0,4))),(.36,P(bz=-.08,brx=4,cx=6,nx=49,nz=16,hx=-6,hz=6,fL=(.06,0,0,0,0,4))),(.60,P(bz=-.08,brx=4,cx=6,nx=49,nz=-16,hx=-6,hz=-6,fL=(.06,0,0,0,0,4))),(.78,P(bz=-.06,brx=3,cx=5,nx=40,hx=-4,fL=(.06,0,0,0,0,4))),(.88,P(nx=-6,hx=-6,ear=-4)),(1,P())])
    add('sniff',4.,lambda t:mix(sf(t),hx=2.2*S(30*t)*(.12<t<.8),jaw=1,tly=8*S(2*t)))
    # ---------- отряхивается: волна от морды к хвосту ----------
    def shk(t):
        e=lambda a:max(0,math.sin(math.pi*min(1,max(0,(t-a)/.62))))**.7;w=11.5;return P(bz=-.05*e(.12),hy=34*e(.02)*S(w*t),ny=30*e(.05)*S(w*t,-.10),cy=16*e(.10)*S(w*t,-.22),s2y=9*e(.14)*S(w*t,-.30),s1y=8*e(.18)*S(w*t,-.38),bry=9*e(.24)*S(w*t,-.46),tly=46*e(.36)*S(w*t,-.60),ear=20*e(0),earo=26*e(.02)*S(w*t,-.15),nx=10*e(0),jaw=5*e(0),fLx=.03*e(0),fRx=.03*e(0),bLx=.03*e(0),bRx=.03*e(0))
    add('shake',1.7,shk,tail=(6.,.4))
    # ---------- лежит настороже и спит ----------
    lie=dict(bz=-.60,brx=1,s1=2,cx=-1,fL=(.26,.01,.018,-86,0,16),fR=(.24,.01,.018,-86,0,16),bL=(.20,.05,.02,-70,0),bR=(.20,.05,.02,-70,0),tl=-34,tly=30)
    def li(t):b=S(4*t);d=mix(LK(t),**lie);return mix(d,s1=.8*b,cx=-.7*b,nx=-6+.7*b,jaw=7+4*S(22*t)*(1 if 1 else 0),ear=16*max(0,S(3*t,.1))**12)
    add('lie',8.,li,True)
    def sl(t):b=S(2*t);return mix(P(**{**lie,'fL':(.20,.02,.018,-86,0,12),'fR':(.12,.02,.018,-86,0,8),'tl':-36,'tly':66}),s1z=10,s2z=12,cz=12,nz=42,hz=26,nx=34,hx=16,hy=-16,ny=-14,bry=-6,s1=1.4*b,cx=-1.2*b,ear=6+18*max(0,S(3*t,.3))**20,jaw=0)
    add('sleep',6.,sl,True)
    # ---------- смерть ----------
    def fall(x,y0,st,L,nm,pre):
        G=.70;s=dict(bz=-.60,fL=(.16,.0,0,0,0),fR=(.16,0,0,0,0));e=[]
        def f(t):
            d=pre(t);k=np.clip((t-st)/.22,0,1);k=k*k*(3-2*k);bo=math.sin(math.pi*min(1,max(0,(t-st-.20)/.12)))*.022;d=dict(d);d['roll']=0;return d,k,bo
        return f
    add_death(add,W)
    return W
def add_death(add,W):
    H=W.H
    # лежит на боку: тело повёрнуто кренoм, ноги тянутся по земле
    def side(x):
        up,dn=('L','R') if x>0 else('R','L');d=P(bz=-.655,bry=84*x,cx=2,cy=4*x,nx=14,ny=6*x,hx=4,hy=6*x,jaw=14,ear=20,tl=-14,tly=-14*x)
        for l,f,zz,pp,X in(('f'+up,.17,.17,16,.40),('f'+dn,.06,.03,24,.46),('b'+up,.06,.15,14,.42),('b'+dn,-.05,.03,20,.50)):sl=1 if l[1]=='L' else -1;d[l+'f']=f;d[l+'x']=sl*(-x*X-W.t[l+'F'][0]/H);d[l+'z']=zz-W.t[l+'F'][2]/H;d[l+'p']=pp;d[l+'t']=pp+14
        d['_side']=x;return d
    def lay(W,d,x,k):pass
    for nm,x,L,ks in(('death',1,1.5,[(0,P()),(.10,P(by=-.08,bz=-.07,nx=-16,hx=-8,hz=12,jaw=34,ear=50,tl=22)),(.24,P(by=.02,bz=-.30,brx=13,cx=8,nx=20,hx=10,nz=8,bry=12,jaw=22,ear=46,fL=(-.10,.02,.0,50,40,-6),fR=(.02,.02,0,44,30,0),bL=(.03,.02,0,6,0),bR=(-.04,.02,0,12,0)))]),('death2',-1,1.35,[(0,P()),(.08,P(bx=-.06,bz=-.05,s1z=8,s2z=9,cz=7,nz=22,hz=14,hy=14,bry=-9,jaw=32,ear=52)),(.22,P(bx=-.12,bz=-.26,bry=-26,s1z=6,cz=4,nz=10,nx=10,jaw=20,ear=46,fL=(.0,-.02,.02,24,20),fR=(.02,.05,0,18,10),bL=(-.02,-.02,.03,24,16),bR=(.05,.05,0,8,0)))]),('death3',1,2.1,[(0,P()),(.12,P(bz=-.12,by=-.04,nx=18,hx=6,jaw=18,ear=40,bL=(-.05,0,0,8,0),bR=(.05,0,0,0,0))),(.26,P(bz=-.10,by=.02,brx=-2,nx=6,hx=-4,nz=-10,jaw=22,ear=36,fR=(.06,.02,0,0,0,4))),(.44,P(bz=-.52,by=-.02,brx=5,cx=2,nx=18,hx=4,jaw=14,ear=40,tl=26,fL=(.22,.02,.02,-70,0,12),fR=(.18,.02,.02,-70,0,10),bL=(.14,.04,.01,-50,0),bR=(.14,.04,.01,-50,0)))])):
        t1=ks[-1][0];sd=side(x);e1={k:v for k,v in sd.items() if k in KEYS};b1=dict(e1);b1['bz']+=.0;b1['nx']-=10;b1['jaw']+=6;m=dict(e1);m['nx']+=3;a=ks+[(t1+.20,b1),(t1+.27,dict(e1,bz=e1['bz']+.016,nx=e1['nx']-6)),(t1+.34,m),(1,e1)];fn=keyed(1,a);add(nm,L,fn,tail=(2.,.5))
