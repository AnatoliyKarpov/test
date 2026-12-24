# Анатомия, риги и анимации. Ноги ставятся обратной кинематикой, поэтому стопы не скользят.
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0])
from mk import *
import json
S=lambda t,p=0:math.sin(2*math.pi*(t+p))
C_=lambda t,p=0:math.cos(2*math.pi*(t+p))
sm=lambda u:u*u*(3-2*u)
D=math.degrees
SPEED={}
def add(*ps):
    r={}
    for p in ps:
        for k,v in p.items():
            a=np.zeros(6);b=np.zeros(6);w=r.get(k,());a[:len(w)]=w;b[:len(v)]=v;r[k]=tuple(a+b)
    return r
def scl(p,k):return {b:tuple(np.array(v)*k) for b,v in p.items()}
EASE=dict(s=sm,i=lambda u:u*u*u,o=lambda u:1-(1-u)**3,l=lambda u:u,b=lambda u:1+2.2*(u-1)**3+1.2*(u-1)**2,q=lambda u:u**5)
def seq(t,ks):
    for a,b in zip(ks,ks[1:]):
        if t<=b[0]+1e-6:
            u=(t-a[0])/(b[0]-a[0]) if b[0]>a[0] else 1;u=EASE[b[2] if len(b)>2 else 's'](max(0,min(1,u)));r={}
            for k in set(a[1])|set(b[1]):
                x=np.zeros(6);y=np.zeros(6);p=a[1].get(k,());q=b[1].get(k,());x[:len(p)]=p;y[:len(q)]=q;r[k]=tuple(x+(y-x)*u)
            return r
    return ks[-1][1]
def drag(ks,bones,lag):
    """кисти, голова, уши отстают от тела: наложение движений"""
    def f(t):
        r=dict(seq(t,ks))
        for b,l in bones.items():
            q=seq(max(0,t-l*lag),ks).get(b)
            if q is not None:r[b]=q
        return r
    return f
def ang(v):return math.atan2(-v[0],-v[1])  # отклонение вперёд (-Y) от «вниз»
def ik2(h,t,l1,l2,bend):
    d=np.array(t)-h;L=min(np.hypot(*d),(l1+l2)*.9995);L=max(L,abs(l1-l2)+1e-3);b=ang(d);c=math.acos(max(-1,min(1,(l1*l1+L*L-l2*l2)/(2*l1*L))));k=math.acos(max(-1,min(1,(l1*l1+l2*l2-L*L)/(2*l1*l2))));a=b+bend*c;return a,a-bend*(math.pi-k)
class Leg:
    def __init__(s,B,n,seg=('U','L'),bend=1):
        g=lambda k:(np.array(B[k][1])[1:],np.array(B[k][2])[1:]);s.n=n;s.bend=bend;s.k=[x for x in seg];s.h,m=g(seg[0]);a,e=g(seg[1]);s.l1=np.hypot(*(m-s.h));s.l2=np.hypot(*(e-a));s.r1=ang(m-s.h);s.r2=ang(e-a);s.e=e;s.x=B[seg[0]][1][0]
    def solve(s,tgt,off=(0,0),pitch=0,foot=0,third=None,par=None):
        # off — смещение тазобедренного, pitch — наклон родителя (rx, градусы); foot — желаемый наклон стопы
        o=np.array(par if par is not None else s.h)+np.array(off)
        a1,a2=ik2(o,tgt,s.l1,s.l2,s.bend);r1=-D(a1-s.r1);r2=-D(a2-s.r2);q={s.k[0]:(r1-pitch,0,0),s.k[1]:(r2-r1,0,0)}
        if third:q[third]=(foot-r2,0,0)
        return q
def rotp(p,c,deg):
    a=math.radians(deg);y,z=p[0]-c[0],p[1]-c[1];return np.array([c[0]+y*math.cos(a)-z*math.sin(a),c[1]+y*math.sin(a)+z*math.cos(a)])
# ---------- прямая и обратная кинематика рук: ладонь ложится точно на рукоять ----------
def rx(a):return np.array(Euler((math.radians(a),0,0)).to_matrix())
def ry(a):return np.array(Euler((0,math.radians(a),0)).to_matrix())
def rz(a):return np.array(Euler((0,0,math.radians(a))).to_matrix())
def e2m(v):return np.array(Euler([math.radians(a) for a in v[:3]],'XYZ').to_matrix())
def m2e(M):return tuple(math.degrees(a) for a in Matrix(M.tolist()).to_euler('XYZ'))
def fk(B,P):
    """-> {кость:(поворот, начало)} в осях модели"""
    o={}
    for n,(p,h,t) in B.items():
        v=np.zeros(6);q=P.get(n,());v[:len(q)]=q;L=e2m(v);h=np.array(h,float)
        if p is None:R0=np.eye(3);H=h+v[3:]
        else:
            Rp,Hp=o[p];R0=Rp;H=Hp+Rp@(h-np.array(B[p][1],float))+Rp@v[3:]
        o[n]=(R0@L,H)
    return o
def setw(B,P,n,W):
    """задать кости мировой поворот W"""
    R=fk(B,P)[B[n][0]][0];Q=dict(P);old=P.get(n,());Q[n]=m2e(R.T@W)+tuple(old[3:]);return Q
def between(a,b):
    return np.array(Vector(a.tolist()).rotation_difference(Vector(b.tolist())).to_matrix())
def reach(B,P,s,T,pole,wrist=None):
    """рука s тянется кистью в точку T, локоть смотрит в сторону pole"""
    F=fk(B,P);U,L,Hn='armU.'+s,'armL.'+s,'hand.'+s;S0=F[U][1];a=np.array(B[L][1],float)-np.array(B[U][1],float);b=np.array(B[Hn][1],float)-np.array(B[L][1],float);l1,l2=np.linalg.norm(a),np.linalg.norm(b);d=np.array(T,float)-S0;D_=np.linalg.norm(d);D_c=min(D_,(l1+l2)*.995);D_c=max(D_c,abs(l1-l2)+.02);u=d/(D_+1e-9);ca=(l1*l1+D_c*D_c-l2*l2)/(2*l1*D_c);ca=max(-1,min(1,ca));p=np.array(pole,float);p=p-u*(p@u);p/=np.linalg.norm(p)+1e-9
    el=S0+u*l1*ca+p*l1*math.sqrt(max(0,1-ca*ca));hd=S0+u*D_c;Rp=F[B[U][0]][0]
    W1=between(Rp@a/l1,(el-S0)/l1)@Rp;Q=setw(B,P,U,W1);W2=between(W1@b/l2,(hd-el)/np.linalg.norm(hd-el))@W1;Q=setw(B,Q,L,W2)
    if wrist is not None:Q=setw(B,Q,Hn,wrist)
    return Q
GRIPD=np.array([0,-math.sin(math.radians(68)),math.cos(math.radians(68))])   # куда смотрит оружие в опущенной руке
def grip2(B,P,s=.24,pole=(.5,.1,-.8)):
    """левая ладонь на рукояти оружия, что в правой"""
    R,H=fk(B,P)['hand.R'];T=H+R@(GRIPD*s);Q=reach(B,P,'L',T,pole);W=fk(B,Q)['armL.L'][0];Q=setw(B,Q,'hand.L',W);Q['fing.L']=(0,44,0);return Q
# ================= человек =================
def hbones(h=1.8,w=1.,arm=1.,leg=1.,hunch=0.):
    k=h/1.8;hip=.93*k*leg;sh=hip+.505*k;y=-hunch
    B={'root':(None,(0,0,0),(0,0,.2)),'hips':('root',(0,0,hip),(0,0,hip+.13*k)),'spine':('hips',(0,0,hip+.13*k),(0,y*.4,hip+.31*k)),'chest':('spine',(0,y*.4,hip+.31*k),(0,y,sh+.05*k)),'neck':('chest',(0,y,sh+.05*k),(0,y*1.15-.01*k,sh+.15*k)),'head':('neck',(0,y*1.15-.01*k,sh+.15*k),(0,y*1.3-.01*k,sh+.42*k)),'jaw':('head',(0,y*1.2-.02*k,sh+.19*k),(0,y*1.2-.13*k,sh+.15*k))}
    for s,x in(('L',1),('R',-1)):
        ax=.205*w*k*x;B['clav.'+s]=('chest',(.03*k*x,y,sh+.02*k),(ax*.8,y,sh+.015*k))
        B['armU.'+s]=('clav.'+s,(ax,y,sh),(ax+.05*k*x,y+.01,sh-.29*k*arm));B['armL.'+s]=('armU.'+s,(ax+.05*k*x,y+.01,sh-.29*k*arm),(ax+.075*k*x,y-.015,sh-.55*k*arm));B['hand.'+s]=('armL.'+s,(ax+.075*k*x,y-.015,sh-.55*k*arm),(ax+.08*k*x,y-.03,sh-.64*k*arm));B['fing.'+s]=('hand.'+s,(ax+.08*k*x,y-.03,sh-.64*k*arm),(ax+.078*k*x,y-.04,sh-.73*k*arm))
        lx=.1*w*k*x;B['legU.'+s]=('hips',(lx,0,hip-.02*k),(lx*1.08,-.015*k,hip*.52));B['legL.'+s]=('legU.'+s,(lx*1.08,-.015*k,hip*.52),(lx*1.08,.015*k,.085*k));B['foot.'+s]=('legL.'+s,(lx*1.08,.015*k,.085*k),(lx*1.12,-.12*k,.03*k));B['toe.'+s]=('foot.'+s,(lx*1.12,-.12*k,.03*k),(lx*1.12,-.2*k,.02*k))
    return B
def at(B,n,off=(0,0,0),t=.5):
    a,b=np.array(B[n][1]),np.array(B[n][2]);return a+(b-a)*t+np.array(off)
def hbody(B,h,c,w=1.,bulk=1.,m=None,face=True,hands=True,fingers=4):
    k=h/1.8;b=k*bulk;M=dict(top='cloth',pants='cloth',skin='skin',boots='leather',sleeve='cloth',glove='leather');M.update(m or {});P=[]
    def e(n,off,r,col,t=.5):P.append(ell(np.array(r)*(b,b,k),c.get(col,c['skin']),12,9,bone=n,mat=M[col]).tr(at(B,n,np.array(off)*k,t)))
    def L(n,r1,r2,col,t0=0,t1=1,off=(0,0,0)):P.append(limb(at(B,n,np.array(off)*k,t0),at(B,n,np.array(off)*k,t1),r1*b,r2*b,c.get(col,c['skin']),10,bone=n,mat=M[col]))
    e('hips',(0,.005,0),(.158*w,.118,.13),'pants');[e('hips',(x*.07*w,.055,-.03),(.085*w,.085,.095),'pants') for x in(-1,1)]
    e('spine',(0,.002,0),(.142*w,.106,.16),'top');e('spine',(0,-.035,.0),(.095*w,.075,.13),'top')
    e('chest',(0,.012,0),(.175*w,.125,.185),'top');[e('chest',(x*.082*w,-.066,.02),(.095*w,.062,.082),'top') for x in(-1,1)];[e('chest',(x*.12*w,.05,-.03),(.075*w,.07,.15),'top') for x in(-1,1)];e('chest',(0,.03,.1),(.15*w,.075,.07),'top')
    L('neck',.062,.056,'skin',-.25,1.1);[P.append(limb(at(B,'neck',(x*.012*k,.02*k,0),.6),at(B,'clav.'+s,(0,.01*k,.012*k),.95),.045*b,.05*b,c['top'],8,bone='chest',mat=M['top'])) for s,x in(('L',1),('R',-1))]
    H=at(B,'head',(0,-.015*k,.02*k));sk=lambda r,o,seg=12:P.append(ell(np.array(r)*k,c['skin'],seg,9,bone='head',mat=M['skin']).tr(H+np.array(o)*k))
    sk((.092,.112,.118),(0,.018,.045),14);sk((.078,.085,.1),(0,-.02,-.025));sk((.05,.052,.045),(0,-.062,-.09))
    if face:
        [sk((.034,.03,.03),(x*.05,-.068,-.02),8) for x in(-1,1)];sk((.075,.03,.022),(0,-.088,.047),8);P.append(limb(H+np.array([0,-.098,.03])*k,H+np.array([0,-.128,-.018])*k,.013*k,.02*k,c['skin'],7,bone='head',mat=M['skin']));[sk((.013,.022,.034),(x*.096,.012,.0),7) for x in(-1,1)]
    for s,x in(('L',1),('R',-1)):
        e('armU.'+s,(x*.006,0,-.02),(.07,.072,.088),'top',.06);L('armU.'+s,.062,.05,'top',.1,.95);e('armU.'+s,(0,-.018,0),(.05,.05,.1),'top',.5);L('armL.'+s,.052,.034,'sleeve',.02,1);e('armL.'+s,(0,-.004,0),(.05,.05,.085),'sleeve',.25)
        if hands:
            g='glove' if 'glove' in c else 'skin';c.setdefault('glove',c['skin']);M['glove']=M['glove'] if g=='glove' else M['skin'];a=at(B,'hand.'+s,(0,0,0),.5);P.append(ell(np.array((.026,.042,.052))*k,c['glove'],9,7,bone='hand.'+s,mat=M['glove']).tr(a))
            for j in range(fingers):
                q=(j-(fingers-1)/2)*.021*k;r0=at(B,'fing.'+s,(0,q,.012*k),0);P.append(tube([r0,r0+np.array([-x*.012*k,0,-.04*k]),r0+np.array([-x*.034*k,.0,-.062*k])],[.0125*k,.0115*k,.009*k],c['glove'],6,bone='fing.'+s,mat=M['glove']))
            r0=at(B,'hand.'+s,(-x*.012*k,-.03*k,.01*k),.5);P.append(tube([r0,r0+np.array([-x*.02*k,-.022*k,-.028*k]),r0+np.array([-x*.03*k,-.014*k,-.055*k])],[.015*k,.013*k,.01*k],c['glove'],6,bone='hand.'+s,mat=M['glove']))
        e('legU.'+s,(0,-.012,0),(.088*w,.09,.15),'pants',.28);L('legU.'+s,.082,.056,'pants',.05,1);e('legU.'+s,(x*.012,.02,0),(.066,.066,.13),'pants',.4);e('legL.'+s,(0,-.018,0),(.048,.046,.05),'pants',.0)
        L('legL.'+s,.058,.04,'boots',.03,1);e('legL.'+s,(0,.024,0),(.052,.056,.115),'boots',.28)
        f='boots';P.append(limb(at(B,'foot.'+s,(0,.045*k,-.03*k),0),at(B,'foot.'+s,(0,0,.018*k),1),.043*k,.04*k,c.get(f,c['skin']),9,bone='foot.'+s,mat=M[f]));P.append(ell(np.array((.046,.062,.032))*k,c.get(f,c['skin']),9,6,bone='toe.'+s,mat=M[f]).tr(at(B,'toe.'+s,(0,.012*k,.012*k),.4)))
    return P
def eyes(B,k,c,dx=.036,y=-.115,z=.022,r=.014,glow=True):
    H=at(B,'head');return [ell(r*k,c,7,5,bone='head',glow=glow,mat='plain').tr(H+[x*dx*k,y*k,z*k]) for x in(-1,1)]
def face_eyes(B,k):
    o=[];H=at(B,'head',(0,-.015*k,.02*k))
    for x in(-1,1):o+=[ell(np.array((.0135,.011,.0085))*k,'#cfc8bc',8,6,bone='head',mat='plain').tr(H+np.array([x*.036,-.0975,.018])*k),ell(np.array((.0068,.005,.0068))*k,'#26332e',7,5,bone='head',mat='plain').tr(H+np.array([x*.036,-.1085,.018])*k)]
    return o
def tufts(pts,nrm_,flow,L,w,c1,c2,bone,q=None,mat='fur',curl=.4,seg=3,jit=.35):
    """пучки меха: изогнутые клинышки, прижатые к телу"""
    q=q or rng;v=[];f=[];cc=[];a1,a2=lin(c1),lin(c2)
    for p,n,fl in zip(pts,nrm_,flow):
        n=n/np.linalg.norm(n);fl=np.array(fl,float)+q.normal(size=3)*jit*np.linalg.norm(fl);fl/=np.linalg.norm(fl)+1e-9;s=np.cross(n,fl);s/=np.linalg.norm(s)+1e-9;l=L*q.uniform(.65,1.3);W=w*q.uniform(.7,1.25);o=len(v);k=q.uniform(0,1);col=a1*(1-k)+a2*k
        for j in range(seg):
            t=j/seg;pp=np.array(p)-n*W*.35+fl*l*t+n*l*(curl*t-curl*.9*t*t);ww=W*(1-t**1.6);v+=[pp-s*ww,pp+n*ww*.7,pp+s*ww];cc+=[col*(.55+.6*t)]*3
        v.append(np.array(p)+fl*l+n*l*curl*.12);cc.append(col*1.25)
        for j in range(seg-1):
            for u in(0,1):f.append((o+j*3+u,o+j*3+u+1,o+j*3+u+4,o+j*3+u+3))
        e=o+(seg-1)*3;f+=[(e,e+1,e+3*1),(e+1,e+2,e+3)] if False else [(e,e+1,o+seg*3),(e+1,e+2,o+seg*3)]
    P=Part(v,f,'#fff',bone=bone,mat=mat);P.c=np.clip(np.array(cc),0,1);return P
def furcover(body,sel,n,L,w,c1,c2,flow,seed=0,**k):
    """мех по поверхности сплавленного тела: sel(v)->bool. Веса берутся у ближайшей вершины."""
    q=np.random.default_rng(seed);V=body.v;F=np.array([f[:3] for f in body.f]);cen=V[F].mean(1);nn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);ar=np.linalg.norm(nn,axis=1);m=np.array([sel(p) for p in cen]);ar=ar*m
    if ar.sum()==0:return []
    i=q.choice(len(F),n,p=ar/ar.sum());P=tufts(cen[i],nn[i],[flow(p) for p in cen[i]],L,w,c1,c2,None,q,**k);per=len(P.v)//n;P.w=[]
    for j in i:
        for _ in range(per):P.w.append(body.w[F[j][0]])
    return [P]
UP=('spine','chest','neck','head','jaw','clav.L','clav.R','armU.L','armU.R','armL.L','armL.R','hand.L','hand.R','fing.L','fing.R')
def human_anims(R,B,style='man',name=None):
    z=style=='zombie';br=style=='brute';man=style=='man';hip=np.array(B['hips'][1])[1:];k=hip[1]/.93;LG={s:Leg(B,s,('legU.'+s,'legL.'+s),1) for s in'LR'};an={s:LG[s].e for s in'LR'}
    relax={'armU.L':(4,-5,0),'armU.R':(4,5,0),'armL.L':(-16,0,0),'armL.R':(-16,0,0),'hand.L':(-4,0,0),'hand.R':(-4,0,0),'fing.L':(0,18,0),'fing.R':(0,-18,0)}
    if z:relax={'spine':(13,0,-3),'chest':(12,0,6),'neck':(6,0,0),'head':(-14,8,14),'jaw':(16,0,0),'armU.L':(-20,-6,0),'armU.R':(-42,8,0),'armL.L':(-42,0,0),'armL.R':(-26,0,0),'hand.L':(24,0,0),'hand.R':(38,0,0),'fing.L':(0,30,0),'fing.R':(0,-12,0)}
    if br:relax={'spine':(9,0,0),'chest':(10,0,0),'neck':(-4,0,0),'head':(-14,0,0),'armU.L':(-6,-15,0),'armU.R':(-6,15,0),'armL.L':(-28,0,0),'armL.R':(-28,0,0),'hand.L':(10,0,0),'hand.R':(10,0,0),'fing.L':(0,34,0),'fing.R':(0,-34,0)}
    def legs(hy=0,hz=0,pit=0,L=(0,0,0),Rr=(0,0,0),hx=0):
        """таз смещён (hy,hz), стопы: (вперёд, вверх, наклон носка вниз)"""
        q={'hips':(pit,0,0,hx,hy,hz)}
        for s,f in(('L',L),('R',Rr)):
            h=rotp(LG[s].h,hip,pit)+(hy,hz);t=an[s]+np.array([-f[0],f[1]]);q.update(LG[s].solve(t,par=h,pitch=pit,foot=f[2],third='foot.'+s));
            if f[2]>12:q['toe.'+s]=(-(f[2]-12)*.9,0,0)
        return q
    ST=dict(L=(.17*k,0,0),R=(-.17*k,.02*k,14))  # боевая стойка: левая впереди
    st=lambda hz=-.045,hy=0,pit=0,L=0,Rr=0:legs(hy*k,hz*k,pit,(ST['L'][0]+L*k,0,0),(ST['R'][0]+Rr*k,.02*k,14))
    def breath(t,a=1.):return {'chest':(1.5*a*S(t),0,0),'spine':(.6*a*S(t,-.05),0,0),'clav.L':(0,-1.6*a*S(t,-.05),0),'clav.R':(0,1.6*a*S(t,-.05),0),'neck':(-.8*a*S(t,.05),0,0),'armU.L':(1.*a*S(t,-.1),0,0),'armU.R':(1.*a*S(t,-.12),0,0),'armL.L':(-1.5*a*S(t,-.16),0,0),'armL.R':(-1.5*a*S(t,-.18),0,0)}
    crook=2.6 if z else 1.
    R.anim('idle',3.2 if not br else 3.8,lambda t:add(relax,legs(0,(-.006+.004*S(t))*k-(.02*k if z or br else 0),0,(.05*k,0,0),(-.04*k,0,0),.012*k*S(t,.2)),breath(t,1.3 if br else 1),{'head':(1.*S(t,.3),0,2.5*crook*S(t,.15)),'chest':(0,.8*S(t,.2),1.2*S(t,.2)*crook)}))
    def gait(T_,Ls,duty,lift,drop,bob,lean,tw,armA,armB,elb,sway=.018,heel=16,toe=42,roll_=3.,name='walk',base=relax,wide=0):
        SPEED[(R.o.name,name)]=0
        v=Ls*k/(duty*T_)
        def foot(p):
            p%=1
            if p<duty:
                u=p/duty;y=Ls*k*(.5-u);pt=-heel*(1-u/.18) if u<.18 else (0 if u<.55 else toe*((u-.55)/.45)**2);return y,max(0,pt)*.0021*k+(abs(min(pt,0))*.0008*k),pt
            u=(p-duty)/(1-duty);e=.5-.5*math.cos(math.pi*u);y=Ls*k*(-.5+e);pt=toe*(1-u*2.2) if u<.45 else -heel*min(1,(u-.45)/.4);z_=lift*k*math.sin(math.pi*u)**.85+toe*.0021*k*(1-u)**2;return y,z_,pt
        def f(t):
            fl,fr=foot(t),foot(t+.5);hz=(-drop-bob*C_(2*t,-duty*.5+.02))*k;q=legs(0,hz,lean*.35,fl,fr,sway*k*S(t,.02));q['hips']=tuple(np.array(q['hips'])+[0,-roll_*S(t,.03),tw*S(t,.27)*.6,0,0,0])
            up={'spine':(lean*.35,roll_*.5*S(t,.03),-tw*.7*S(t,.25)),'chest':(lean*.4+1.5*C_(2*t,.1),roll_*.6*S(t,.03),-tw*S(t,.22)),'neck':(-lean*.3,0,tw*.35*S(t,.22)),'head':(-lean*.35-1.2*C_(2*t,.18),0,tw*.4*S(t,.2))}
            for s,ph,sg in(('L',.25,-1),('R',.75,1)):
                a=S(t,ph);up['armU.'+s]=(armB+armA*a,sg*4,0);up['armL.'+s]=(elb-armA*.55*max(0,-S(t,ph-.06)),0,0);up['hand.'+s]=(6*S(t,ph-.12),0,0);up['clav.'+s]=(0,0,-sg*armA*.12*a)
            return add(scl(base,1. if (z or br) else .35),q,up)
        SPEED[(R.o.name,name)]=v;return f
    if z:
        R.anim('walk',1.5,gait(1.5,.62,.64,.05,.05,.02,3,7,8,0,-6,.045,6,24,6,'walk'));R.anim('run',.86,gait(.86,1.25,.5,.1,.08,.03,12,10,16,-10,-10,.03,6,34,6,'run'))
    elif br:
        R.anim('walk',1.45,gait(1.45,.86,.6,.09,.06,.03,4,9,17,0,-10,.05,14,34,6,'walk'));R.anim('run',.92,gait(.92,1.7,.44,.17,.09,.05,15,12,30,-6,-26,.03,12,44,6,'run'))
    else:
        R.anim('walk',1.0,gait(1.0,.80,.6,.09,.022,.018,3,7,22,0,-12,.016,18,40,3,'walk'));R.anim('run',.66,gait(.66,1.72,.38,.24,.075,.042,14,11,42,-4,-72,.01,8,56,4,'run'));R.anim('jog',.74,gait(.74,1.32,.42,.17,.05,.034,8,9,32,-3,-52,.012,12,50,4,'jog'));R.anim('sprint',.56,gait(.56,1.95,.34,.3,.085,.05,20,12,52,-4,-80,.008,4,62,4,'sprint'))
        R.anim('walk_b',1.05,lambda t,g=gait(1.05,.62,.62,.07,.04,.015,-2,5,14,0,-16,.014,4,24,3,'walk_b'):g(1-t))
        for nm,dr in(('walk_l',1),('walk_r',-1)):
            def f(t,dr=dr):
                q=legs(0,(-.05-.015*C_(2*t))*k,0,(.04*k,0,0),(-.04*k,0,0),.03*k*S(t)*dr)
                for s,ph in(('L',0),('R',.5)):
                    p=(t+ph)%1;u=p/.55 if p<.55 else (p-.55)/.45;x=(.5-u) if p<.55 else (-.5+sm(u));up=0 if p<.55 else .085*k*math.sin(math.pi*u);n='legU.'+s;q.update(LG[s].solve(an[s]+[0,up],off=(0,q['hips'][5]),third='foot.'+s));a=x*.62*36*dr;q[n]=tuple(np.array(q[n])+[0,-a,0]);q['foot.'+s]=tuple(np.array(q['foot.'+s])+[0,a*.9,0])
                return add(scl(relax,.6),q,{'chest':(3,3*dr*S(t,.1),5*S(t,.2)),'head':(0,-2*dr*S(t),-3*S(t,.2)),'armU.L':(-6,-6,0),'armU.R':(-6,6,0),'armL.L':(-16,0,0),'armL.R':(-16,0,0)})
            R.anim(nm,.95,f);SPEED[(R.o.name,nm)]=.62*k/(.55*.95)
        sg=gait(.96,1.0,.56,.15,.175,.02,21,7,13,-16,-58,.006,-14,38,2.2,'sneak')
        def sneakf(t):
            q=sg(t);q=add(q,{'neck':(-7,0,0),'head':(-9,0,0),'chest':(4,0,0),'armU.L':(-20,10,0),'armU.R':(6,-8,0),'armL.L':(-16,0,0),'armL.R':(-22,0,0),'hand.L':(14,0,0),'fing.R':(0,-34,0)})
            for n,x in(('legU.L',1),('legU.R',-1)):q=add(q,{n:(0,3.2*x,0)})   # колени внутрь, след в линию
            return q
        R.anim('sneak',.96,sneakf)
    lagb={'armL.L':1,'armL.R':1,'hand.L':1.8,'hand.R':1.8,'neck':.7,'head':1.1,'fing.L':2,'fing.R':2,'jaw':.4}
    def K(nm,L_,ks,lag=.022,base=relax,lb=lagb):
        ks=[(a[0],add(base,a[1]))+tuple(a[2:]) for a in ks];R.anim(nm,L_,drag(ks,lb,lag),fps=30)
    if not man:
        lun=legs(-.16*k,-.09*k,6,(.42*k,0,0),(-.2*k,.04*k,30));wd=legs(.07*k,-.05*k,-4,(.12*k,0,0),(-.16*k,.01*k,8))
        K('attack1',.7,[(0,{}),(.36,add(wd,{'spine':(-6,0,-14),'chest':(-10,-4,-34),'neck':(0,0,16),'head':(6,0,20),'jaw':(18,0,0),'clav.R':(0,14,0),'armU.R':(-70,64,0),'armL.R':(-58,0,0),'hand.R':(-24,0,0),'armU.L':(-26,-18,0),'fing.R':(0,20,0)})),(.5,add(lun,{'spine':(10,0,18),'chest':(18,5,40),'neck':(-6,0,-16),'head':(-10,0,-22),'jaw':(26,0,0),'armU.R':(-86,-12,36),'armL.R':(-10,0,0),'hand.R':(22,0,0),'armU.L':(26,-24,0)}),'i'),(.64,add(lun,{'spine':(12,0,24),'chest':(20,5,54),'neck':(-6,0,-20),'head':(-10,0,-28),'jaw':(14,0,0),'armU.R':(-58,-38,54),'armL.R':(-24,0,0),'hand.R':(30,0,0),'armU.L':(30,-26,0)}),'o'),(1,{})],.03)
        cr=legs(-.05*k,-.3*k,24,(.24*k,0,0),(-.12*k,.05*k,34))
        K('slam',1.3,[(0,{}),(.2,add(legs(0,-.12*k,12),{'spine':(16,0,0),'chest':(12,0,0),'armU.L':(10,-10,0),'armU.R':(10,10,0)})),(.44,add(legs(.06*k,.0,-8,(.08*k,0,0),(-.08*k,.03*k,26)),{'spine':(-16,0,0),'chest':(-26,0,0),'neck':(-6,0,0),'head':(16,0,0),'jaw':(30,0,0),'armU.R':(-176,14,0),'armU.L':(-176,-14,0),'armL.R':(-34,0,0),'armL.L':(-34,0,0),'hand.L':(-20,0,0),'hand.R':(-20,0,0)}),'o'),(.53,add(cr,{'spine':(30,0,0),'chest':(38,0,0),'neck':(-14,0,0),'head':(-30,0,0),'jaw':(36,0,0),'armU.R':(-78,4,0),'armU.L':(-78,-4,0),'armL.R':(-6,0,0),'armL.L':(-6,0,0)}),'q'),(.7,add(cr,{'spine':(30,0,0),'chest':(36,0,0),'neck':(-14,0,0),'head':(-26,0,0),'jaw':(10,0,0),'armU.R':(-70,6,0),'armU.L':(-70,-6,0),'armL.R':(-14,0,0),'armL.L':(-14,0,0)}),'o'),(1,{})],.02)
        K('cast',1.2,[(0,{}),(.42,add(legs(.03*k,-.04*k,-6),{'spine':(-10,0,0),'chest':(-18,0,0),'neck':(-8,0,0),'head':(-24,0,0),'jaw':(38,0,0),'armU.R':(-64,72,0),'armU.L':(-64,-72,0),'armL.R':(-46,0,0),'armL.L':(-46,0,0),'fing.L':(0,-20,0),'fing.R':(0,20,0)})),(.56,add(legs(-.06*k,-.1*k,8,(.2*k,0,0),(-.1*k,.02*k,16)),{'spine':(10,0,0),'chest':(18,0,0),'head':(0,0,0),'jaw':(44,0,0),'armU.R':(-94,-6,0),'armU.L':(-94,6,0),'armL.R':(-4,0,0),'armL.L':(-4,0,0),'hand.L':(-30,0,0),'hand.R':(-30,0,0)}),'i'),(.8,add(legs(-.04*k,-.08*k,6,(.2*k,0,0),(-.1*k,.02*k,16)),{'spine':(8,0,0),'chest':(14,0,0),'jaw':(30,0,0),'armU.R':(-90,-4,0),'armU.L':(-90,4,0),'hand.L':(-26,0,0),'hand.R':(-26,0,0)})),(1,{})])
        R.anim('roar',2.2,drag([(0,relax),(.2,add(relax,legs(0,-.1*k,10),{'chest':(18,0,0),'head':(10,0,0)})),(.38,add(relax,legs(.05*k,-.06*k,-8,(.18*k,0,0),(-.16*k,0,0)),{'spine':(-10,0,0),'chest':(-22,0,0),'neck':(-10,0,0),'head':(-26,0,0),'jaw':(46,0,0),'armU.L':(-20,-62,0),'armU.R':(-20,62,0),'armL.L':(-50,0,0),'armL.R':(-50,0,0)}),'o'),(.75,add(relax,legs(.05*k,-.07*k,-8,(.18*k,0,0),(-.16*k,0,0)),{'spine':(-8,0,3),'chest':(-20,0,-4),'neck':(-10,0,0),'head':(-28,0,8),'jaw':(42,0,0),'armU.L':(-20,-58,0),'armU.R':(-20,58,0),'armL.L':(-54,0,0),'armL.R':(-54,0,0)})),(1,relax)],lagb,.02))
        R.anim('spawn',1.6,lambda t:seq(t,[(0,add(relax,legs(0,-.62*k,50,(.1*k,0,0),(-.3*k,.05*k,40)),{'spine':(30,0,0),'chest':(26,0,0),'head':(20,0,0),'armU.L':(-60,0,0),'armU.R':(-40,0,0)})),(.55,add(relax,legs(0,-.3*k,26,(.12*k,0,0),(-.2*k,.03*k,30)),{'spine':(20,0,8),'chest':(16,0,-8),'head':(0,0,20)})),(1,relax)]))
    K('hurt',.42,[(0,{}),(.22,add(legs(.07*k,-.06*k,-6,(.08*k,0,0),(-.16*k,0,0)),{'spine':(-12,0,6),'chest':(-20,4,16),'neck':(10,0,0),'head':(-22,0,-16),'jaw':(24,0,0),'armU.L':(-34,-32,0),'armU.R':(-26,30,0),'armL.L':(-44,0,0),'armL.R':(-36,0,0)}),'o'),(1,{})],.05)
    fall=add(legs(0,0,0),{'hips':(-88,0,6,0,.12*k,-.845*k),'spine':(-4,0,4),'chest':(-2,0,6),'neck':(4,0,0),'head':(2,0,28),'legU.L':(-14,-9,0),'legL.L':(26,0,0),'legU.R':(3,9,0),'legL.R':(6,0,0),'foot.L':(20,0,0),'foot.R':(24,0,0),'jaw':(18,0,0)})
    ab=lambda n,v:tuple(np.array(v+(0,0,0))[:6]-np.pad(np.array(relax.get(n,(0,)*6),float),(0,6))[:6]);fall=add(fall,{'armU.L':ab('armU.L',(9,-52,0)),'armU.R':ab('armU.R',(9,38,0)),'armL.L':ab('armL.L',(-6,0,0)),'armL.R':ab('armL.R',(-10,0,0)),'clav.L':ab('clav.L',(0,0,0)),'clav.R':ab('clav.R',(0,0,0))})
    K('death',1.3,[(0,{}),(.14,add(legs(.06*k,-.05*k,-8),{'chest':(-22,0,18),'head':(-24,0,0),'jaw':(30,0,0),'armU.L':(-40,-30,0),'armU.R':(-30,40,0)}),'o'),(.36,add(legs(.02*k,-.42*k,-12,(.1*k,0,0),(-.2*k,.06*k,40)),{'chest':(8,0,14),'spine':(6,0,0),'head':(16,0,-10),'armU.L':(-10,-20,0),'armU.R':(-10,20,0)})),(.6,add(fall,{'hips':(8,0,0,0,0,.05*k),'head':(-14,0,0),'armU.L':(-30,10,0)}),'i'),(.68,add(fall,{'hips':(3,0,0,0,0,.035*k),'chest':(6,0,0)}),'o'),(.78,fall),(1,fall)],.03)
    if not man:return
    # ---------- игрок: боевые стойки и удары ----------
    gd={'spine':(4,0,-8),'chest':(6,0,-12),'neck':(0,0,8),'head':(-6,0,12),'armU.R':(-22,14,0),'armL.R':(-70,0,0),'hand.R':(-8,0,0),'armU.L':(-40,6,0),'armL.L':(-76,0,10),'fing.L':(0,40,0),'fing.R':(0,-40,0)}
    R.anim('idle_c',2.2,lambda t:add(relax,st(-.05-.006*S(t)),gd,breath(t,1.4),{'chest':(0,0,1.5*S(t,.3))}))
    R.anim('idle2',5.,lambda t:add(relax,legs(0,-.008*k,0,(.04*k,0,0),(-.05*k,0,0),.02*k*S(t)),breath(2*t),seq(t,[(0,{}),(.2,{'neck':(0,0,14),'head':(-4,0,32),'chest':(0,0,8)}),(.42,{'neck':(0,0,14),'head':(2,0,30),'chest':(0,0,8)}),(.62,{'neck':(0,0,-14),'head':(-6,0,-34),'chest':(0,0,-8)}),(.82,{'neck':(0,0,-12),'head':(0,0,-30),'chest':(0,0,-6)}),(1,{})])))
    R.anim('idle3',4.2,lambda t:add(relax,legs(0,-.008*k,0,(.04*k,0,0),(-.05*k,0,0)),breath(2*t),seq(t,[(0,{}),(.25,{'chest':(-10,0,0),'spine':(-6,0,0),'head':(-16,0,0),'armU.L':(-150,-26,0),'armU.R':(-150,26,0),'armL.L':(-50,0,0),'armL.R':(-50,0,0)}),(.5,{'chest':(-14,3,0),'spine':(-8,0,0),'head':(-20,0,0),'armU.L':(-164,-20,0),'armU.R':(-164,20,0),'armL.L':(-24,0,0),'armL.R':(-24,0,0)}),(.72,{'chest':(4,0,0),'armU.L':(6,-14,0),'armU.R':(6,14,0)}),(1,{})])))
    def hit(nm,L_,w1,s1,f1,lw,ls,wt=.34,ht=.48,ft=.62,lag=.02):
        K(nm,L_,[(0,add(st(),gd)),(wt,add(lw,w1),'o'),(ht,add(ls,s1),'i'),(ft,add(ls,f1),'o'),(1,add(st(),gd))],lag)
    W0=st(-.06,.05,-4,-.04,.03);ST1=st(-.13,-.12,9,.2,-.06);ST2=st(-.1,-.07,7,.12,-.04)
    hit('sw1',.62,{'spine':(0,0,-20),'chest':(-6,-6,-44),'neck':(0,0,20),'head':(0,0,40),'clav.R':(0,12,0),'armU.R':(-66,70,0),'armL.R':(-74,0,0),'hand.R':(-34,0,0),'armU.L':(-46,-14,0),'armL.L':(-60,0,0)},{'spine':(10,0,20),'chest':(14,8,40),'neck':(0,0,-18),'head':(-10,0,-40),'armU.R':(-86,-4,40),'armL.R':(-6,0,0),'hand.R':(18,0,0),'armU.L':(20,-30,0),'armL.L':(-50,0,0)},{'spine':(12,0,26),'chest':(16,8,58),'neck':(0,0,-22),'head':(-8,0,-52),'armU.R':(-60,-34,62),'armL.R':(-22,0,0),'hand.R':(30,0,0),'armU.L':(26,-34,0),'armL.L':(-44,0,0)},W0,ST1)
    hit('sw2',.6,{'spine':(4,0,18),'chest':(6,4,48),'neck':(0,0,-18),'head':(-6,0,-44),'armU.R':(-72,-44,56),'armL.R':(-78,0,0),'hand.R':(-24,0,0),'armU.L':(10,-20,0)},{'spine':(8,0,-14),'chest':(12,-6,-22),'neck':(0,0,12),'head':(-8,0,26),'armU.R':(-82,36,-10),'armL.R':(-6,0,0),'hand.R':(16,0,0),'armU.L':(-24,-34,0),'armL.L':(-40,0,0)},{'spine':(8,0,-20),'chest':(12,-8,-44),'neck':(0,0,18),'head':(-8,0,42),'armU.R':(-56,66,-20),'armL.R':(-16,0,0),'hand.R':(28,0,0),'armU.L':(-30,-30,0)},st(-.07,.02,0,.04,.02),ST2)
    def spin(t):
        ks=[(0,add(st(),gd)),(.3,add(st(-.12,.04,2),{'spine':(4,0,-26),'chest':(6,0,-46),'head':(0,0,46),'armU.R':(-70,56,0),'armL.R':(-66,0,0),'hand.R':(-20,0,0),'armU.L':(-40,-20,0)}),'o'),(.5,add(st(-.14,-.08,10,.1,-.05),{'spine':(8,0,20),'chest':(12,6,36),'head':(-6,0,-20),'armU.R':(-88,14,30),'armL.R':(-4,0,0),'hand.R':(14,0,0),'armU.L':(-10,-60,0)}),'i'),(.7,add(st(-.1,-.04,6,.1),{'spine':(8,0,24),'chest':(10,4,50),'head':(-6,0,-36),'armU.R':(-66,-20,56),'armL.R':(-20,0,0),'armU.L':(10,-40,0)}),'o'),(1,add(st(),gd))]
        q=drag([(a[0],add(relax,a[1]))+tuple(a[2:]) for a in ks],lagb,.02)(t);u=max(0,min(1,(t-.28)/.34));q=add(q,{'hips':(0,0,-360*sm(u))});return q
    R.anim('sw3',.8,spin)
    ov=lambda two:{'spine':(-12,0,-6),'chest':(-22,0,-12),'neck':(4,0,4),'head':(12,0,8),'clav.R':(0,10,0),'armU.R':(-172,12,0),'armL.R':(-58,0,0),'hand.R':(-34,0,0),'armU.L':((-150,-8,0) if two else (-60,-24,0)),'armL.L':(-62,0,0)}
    od=lambda two:{'spine':(24,0,4),'chest':(34,0,10),'neck':(-10,0,0),'head':(-24,0,-6),'armU.R':(-64,-6,8),'armL.R':(-6,0,0),'hand.R':(26,0,0),'armU.L':((-66,12,0) if two else (24,-26,0)),'armL.L':(-12,0,0)}
    of=lambda two:add(od(two),{'armU.R':(14,0,0),'armU.L':(12,0,0),'chest':(-2,0,0),'hand.R':(8,0,0)})
    hit('ax1',.68,ov(0),od(0),of(0),st(.01,.05,-6),st(-.17,-.13,16,.18,-.05),.38,.5,.66,.018)
    hit('ax2',.68,{'spine':(0,0,-20),'chest':(-4,-10,-48),'head':(0,0,44),'neck':(0,0,16),'armU.R':(-58,82,0),'armL.R':(-58,0,0),'hand.R':(-36,0,0),'armU.L':(-40,-30,0)},{'spine':(12,0,20),'chest':(16,12,38),'head':(-8,0,-38),'neck':(0,0,-14),'armU.R':(-80,0,42),'armL.R':(-4,0,0),'hand.R':(24,0,0),'armU.L':(24,-34,0)},{'spine':(14,0,28),'chest':(18,12,60),'head':(-8,0,-54),'neck':(0,0,-20),'armU.R':(-48,-34,64),'armL.R':(-24,0,0),'hand.R':(34,0,0),'armU.L':(28,-34,0)},W0,ST1,.38,.5,.66)
    hit('ax3',.95,ov(1),od(1),of(1),legs(.05*k,.03*k,-8,(.1*k,.03*k,-10),(-.1*k,.03*k,26)),st(-.24,-.16,24,.24,-.08),.42,.54,.72,.016)
    hit('mine',.75,ov(1),od(1),of(1),st(.0,.04,-6),st(-.17,-.09,18,.1),.4,.52,.68,.016)
    thr={'spine':(0,0,-14),'chest':(2,0,-40),'neck':(0,0,14),'head':(-4,0,42),'armU.R':(34,14,0),'armL.R':(-112,0,0),'hand.R':(4,0,0),'armU.L':(-62,-4,0),'armL.L':(-36,0,0)};th2={'spine':(12,0,18),'chest':(14,0,44),'neck':(0,0,-14),'head':(-10,0,-42),'armU.R':(-88,-12,6),'armL.R':(-2,0,0),'hand.R':(4,0,0),'armU.L':(26,-24,0),'armL.L':(-60,0,0)}
    hit('sp1',.56,thr,th2,add(th2,{'chest':(1,0,3)}),W0,st(-.17,-.2,10,.3,-.08),.36,.5,.68);hit('sp2',.56,add(thr,{'armU.R':(-40,0,0),'chest':(-6,0,0)}),add(th2,{'armU.R':(14,0,0),'chest':(8,0,0)}),add(th2,{'armU.R':(16,0,0),'chest':(8,0,2)}),st(.0,.04,-6),st(-.2,-.17,16,.26,-.07),.36,.5,.68);hit('sp3',.8,{'spine':(2,0,-22),'chest':(0,-4,-50),'head':(0,0,46),'armU.R':(-60,66,0),'armL.R':(-40,0,0),'armU.L':(-70,10,0),'armL.L':(-60,0,0)},{'spine':(10,0,16),'chest':(12,4,34),'head':(-6,0,-32),'armU.R':(-80,2,34),'armL.R':(-6,0,0),'armU.L':(-40,-20,0)},{'spine':(12,0,26),'chest':(14,4,58),'head':(-6,0,-50),'armU.R':(-56,-30,60),'armL.R':(-20,0,0),'armU.L':(0,-30,0)},W0,ST1,.36,.5,.68)
    pn=lambda s,o:({'chest':(4,0,-28 if s=='R' else 28),'head':(-4,0,26 if s=='R' else -26),'armU.'+s:(20,12 if s=='R' else -12,0),'armL.'+s:(-124,0,0),'armU.'+o:(-52,4,0),'armL.'+o:(-96,0,0)},{'spine':(6,0,12 if s=='R' else -12),'chest':(10,0,34 if s=='R' else -34),'head':(-6,0,-32 if s=='R' else 32),'armU.'+s:(-88,-8 if s=='R' else 8,0),'armL.'+s:(-4,0,0),'armU.'+o:(-20,0,0),'armL.'+o:(-112,0,0)})
    for nm,s,o in(('pu1','R','L'),('pu2','L','R')):a,b=pn(s,o);hit(nm,.42,a,b,b,W0,st(-.09,-.12,6,.14),.3,.46,.6)
    # щит закрывает корпус: предплечье лежит поперёк груди, плоскость щита смотрит вперёд, герой глядит поверх края
    def guard(P,up=0.,fwd=0.,tilt=-9,yaw=0.):
        P=add(relax,P);Q=dict(P);R0=fk(B,Q)['clav.L'][0];Q=setw(B,Q,'armU.L',rz(-14+yaw)@rx(-66-up)@ry(-16));W=rz(yaw)@rx(tilt)@ry(98)@rz(-65);Q=setw(B,Q,'armL.L',W);Q=setw(B,Q,'hand.L',W);Q['fing.L']=(0,48,0)
        return Q
    bl={'spine':(4,0,10),'chest':(2,0,16),'neck':(-2,0,-10),'head':(-3,0,-16),'clav.L':(0,-4,10),'armU.R':(26,22,0),'armL.R':(-96,0,0),'hand.R':(-6,0,0),'fing.R':(0,-42,0)}
    B0=st(-.115,.01,6,.05,-.04)
    R.anim('block',1.6,lambda t:guard(add(B0,{'hips':(0,0,0,0,0,-.004*k*S(t))},bl,breath(t,.8)),1.2*S(t,.1)))
    bh=lambda t:seq(t,[(0,add(B0,bl)),(.22,add(st(-.15,.10,-1,.05,-.06),bl,{'spine':(-9,0,3),'chest':(-11,0,5),'head':(9,0,0),'armU.R':(8,6,0)}),'o'),(1,add(B0,bl))])
    R.anim('block_hit',.34,lambda t:guard(bh(t),(-16*math.sin(math.pi*min(1,t*2.2)) if t<.45 else 0),0,-9+13*math.sin(math.pi*min(1,t*1.6))))
    pr=lambda t:seq(t,[(0,add(B0,bl)),(.28,add(st(-.13,-.13,9,.2,-.05),bl,{'chest':(4,0,-34),'spine':(2,0,-14),'head':(0,0,34)}),'i'),(1,add(B0,bl))])
    R.anim('parry',.4,lambda t:guard(pr(t),18*math.sin(math.pi*min(1,t*1.5)),0,-9,-46*math.sin(math.pi*min(1,t*1.7)) if t<.59 else 0))
    # ---------- двуручное: ключами заданы ладонь и направление клинка, руки дотягиваются сами ----------
    EZ={'o':lambda u:1-(1-u)**3,'i':lambda u:u*u*(1.6-.6*u),'q':lambda u:u**2.2,'l':lambda u:u,'s':sm}
    def two(nm,L_,ks,g=.24):
        # (t, корпус, ладонь(вправо,вперёд,вверх), клинок, кромка, ход)
        V=lambda a:np.array([-a[0],-a[1],a[2]],float)
        def f(t):
            for a,b in zip(ks,ks[1:]):
                if t<=b[0]+1e-6:break
            u=EZ[b[5] if len(b)>5 else 's'](max(0,min(1,(t-a[0])/(b[0]-a[0]))))
            A=np.zeros(6);Q={}
            for n in set(a[1])|set(b[1]):
                x=np.zeros(6);y=np.zeros(6);p=a[1].get(n,());q=b[1].get(n,());x[:len(p)]=p;y[:len(q)]=q;Q[n]=tuple(x+(y-x)*u)
            p=V(a[2])+(V(b[2])-V(a[2]))*u;d=V(a[3])/np.linalg.norm(a[3])*(1-u)+V(b[3])/np.linalg.norm(b[3])*u;d/=np.linalg.norm(d);e=V(a[4])*(1-u)+V(b[4])*u;e=e-d*(e@d);e/=np.linalg.norm(e)
            E0=np.array([0,-GRIPD[2],GRIPD[1]]);M0=np.c_[GRIPD,E0,np.cross(GRIPD,E0)];M1=np.c_[d,e,np.cross(d,e)];W=M1@M0.T
            Q['fing.R']=(0,-46,0);p=p*[k,k,k];Q=reach(B,Q,'R',p,(-.55,.45,-.75),W)
            ax=np.array(B['hand.R'][1],float)-np.array(B['armL.R'][1],float);ax/=np.linalg.norm(ax);F=fk(B,Q);q=Matrix((F['armL.R'][0].T@W).tolist()).to_quaternion();tw=2*math.atan2(np.array([q.x,q.y,q.z])@ax,q.w);tw=(tw+math.pi)%(2*math.pi)-math.pi
            Q=setw(B,Q,'armL.R',F['armL.R'][0]@np.array(Matrix.Rotation(tw*.45,3,Vector(ax.tolist()))));Q=setw(B,Q,'hand.R',W);return grip2(B,Q,g)
        R.anim(nm,L_,f)
    N_=(0,.25,-1);H0=(st(),{'spine':(4,0,-10),'chest':(8,0,-14),'neck':(0,0,8),'head':(-8,0,16)});G0=(add(relax,*H0),(.17,.30,1.02),(-.12,.45,.88),N_)
    T=lambda S_,sp,ch,nk,hd:add(relax,S_,{'spine':sp,'chest':ch,'neck':nk,'head':hd})
    two('gs1',.9,[(0,)+G0,(.34,T(st(-.07,.07,-3,-.05,.04),(2,0,-24),(-2,-4,-50),(0,0,24),(-2,0,50)),(.34,.02,1.24),(.35,-.72,.55),(.5,0,-1),'o'),(.44,T(st(-.12,-.05,4,.14,-.02),(8,0,-2),(8,2,-6),(0,0,4),(-8,0,8)),(.38,.36,1.16),(.93,.42,.05),(-.6,.5,-.7),'i'),(.51,T(st(-.15,-.13,9,.24,-.06),(12,0,14),(14,5,28),(0,0,-10),(-12,0,-28)),(.08,.55,1.08),(-.05,1,-.12),(-.8,0,-.6),'l'),(.6,T(st(-.14,-.11,9,.23,-.05),(12,0,24),(14,6,52),(0,0,-20),(-10,0,-48)),(-.2,.42,1.1),(-.93,.35,-.02),(-.5,-.5,-.7),'l'),(.7,T(st(-.13,-.1,8,.22,-.05),(12,0,28),(14,6,62),(0,0,-22),(-10,0,-56)),(-.25,.33,1.14),(-.95,-.1,.2),(-.4,-.4,-.8),'o'),(1,)+G0])
    two('gs2',.9,[(0,)+G0,(.34,T(st(-.08,.03,0,.04,.02),(4,0,24),(6,4,54),(0,0,-22),(-6,0,-48)),(-.2,.3,1.2),(-.7,-.5,.5),(-.3,0,-1),'o'),(.44,T(st(-.11,-.04,5,.12,-.02),(8,0,8),(10,0,22),(0,0,-8),(-8,0,-18)),(-.14,.46,1.14),(-.92,.42,.05),(.5,.5,-.7),'i'),(.51,T(st(-.13,-.09,9,.16,-.05),(10,0,-8),(13,-4,-14),(0,0,6),(-10,0,14)),(.1,.56,1.1),(0,1,-.08),(.7,0,-.6),'l'),(.6,T(st(-.12,-.08,8,.15,-.04),(10,0,-22),(12,-7,-44),(0,0,18),(-8,0,44)),(.38,.36,1.14),(.94,.32,.05),(.5,-.5,-.7),'l'),(.7,T(st(-.12,-.07,7,.14,-.04),(10,0,-26),(12,-8,-54),(0,0,22),(-8,0,54)),(.42,.22,1.2),(.9,-.3,.25),(.4,-.4,-.8),'o'),(1,)+G0])
    two('ga1',1.05,[(0,)+G0,(.4,T(legs(.05*k,.02*k,-8,(.1*k,.02*k,-8),(-.1*k,.03*k,24)),(-12,0,-4),(-20,0,-6),(6,0,2),(14,0,4)),(.12,.06,1.72),(.08,-.75,.6),(0,.6,.7),'o'),(.47,T(st(-.12,-.06,8,.14,-.04),(8,0,0),(10,0,0),(0,0,0),(-10,0,0)),(.08,.42,1.5),(.02,.72,.7),(0,.7,-.7),'q'),(.54,T(st(-.23,-.15,20,.24,-.08),(24,0,2),(32,0,6),(-10,0,0),(-26,0,-4)),(.05,.62,.74),(0,.93,-.38),(0,-.4,-1),'l'),(.7,T(st(-.22,-.14,19,.24,-.08),(24,0,2),(31,0,6),(-10,0,0),(-26,0,-4)),(.05,.6,.72),(0,.92,-.4),(0,-.4,-1),'o'),(1,)+G0],.3)
    two('ga2',1.05,[(0,)+G0,(.38,T(st(-.12,.05,4,.02,.02),(12,0,-24),(14,-8,-50),(-4,0,22),(-8,0,46)),(.42,.06,.86),(.55,-.75,-.25),(.4,.3,-1),'o'),(.47,T(st(-.12,-.05,4,.12,-.02),(8,0,-4),(8,0,-8),(0,0,4),(-8,0,8)),(.36,.42,.84),(.86,.5,-.25),(-.4,.7,-.2),'q'),(.54,T(st(-.08,-.1,2,.2,-.04),(0,0,12),(-2,5,26),(0,0,-10),(-4,0,-24)),(.06,.56,1.14),(0,.95,.25),(-.7,.2,.4),'l'),(.64,T(st(-.05,-.09,-2,.2,-.04),(-5,0,20),(-10,6,46),(0,0,-16),(0,0,-40)),(-.2,.36,1.5),(-.72,.35,.65),(-.5,-.5,.5),'l'),(.74,T(st(-.04,-.08,-3,.2,-.04),(-6,0,22),(-12,6,52),(0,0,-18),(2,0,-44)),(-.22,.26,1.56),(-.7,-.1,.75),(-.5,-.4,.3),'o'),(1,)+G0],.3)
    # ---------- парное ----------
    DG={'spine':(6,0,-6),'chest':(8,0,-8),'neck':(0,0,6),'head':(-8,0,8),'armU.R':(-34,18,0),'armL.R':(-88,0,0),'armU.L':(-44,-18,0),'armL.L':(-88,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)}
    def pair(s_):
        x=1 if s_=='R' else -1;o='L' if s_=='R' else 'R'
        return ({'spine':(0,0,-14*x),'chest':(-2,0,-34*x),'neck':(0,0,16*x),'head':(-4,0,30*x),'armU.'+s_:(-84,56*x,0),'armL.'+s_:(-84,0,0),'hand.'+s_:(-26,0,0),'armU.'+o:(-40,-14*x,0),'armL.'+o:(-84,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)},
                {'spine':(12,0,16*x),'chest':(16,0,36*x),'neck':(0,0,-14*x),'head':(-12,0,-34*x),'armU.'+s_:(-72,-14*x,26*x),'armL.'+s_:(-10,0,0),'hand.'+s_:(62,0,0),'armU.'+o:(-26,-24*x,0),'armL.'+o:(-104,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)})
    for nm,s_ in(('du1','R'),('du2','L')):
        a,b=pair(s_);K(nm,.42,[(0,add(st(),DG)),(.3,add(st(-.07,.03,-1,-.02,.02),a),'o'),(.48,add(st(-.12,-.1,8,.16,-.04),b),'i'),(.64,add(st(-.11,-.09,7,.15,-.04),b,{'chest':(0,0,6 if s_=='R' else -6)}),'o'),(1,add(st(),DG))],.014)
    K('du3',.62,[(0,add(st(),DG)),(.34,add(st(-.03,.06,-8,-.02,.03),{'spine':(-10,0,0),'chest':(-20,0,0),'head':(10,0,0),'armU.R':(-126,62,0),'armU.L':(-126,-62,0),'armL.R':(-70,0,0),'armL.L':(-70,0,0),'hand.R':(-20,0,0),'hand.L':(-20,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)}),'o'),(.5,add(st(-.18,-.16,18,.26,-.07),{'spine':(18,0,0),'chest':(26,0,0),'head':(-26,0,0),'armU.R':(-64,-26,16),'armU.L':(-64,26,-16),'armL.R':(-12,0,0),'armL.L':(-12,0,0),'hand.R':(60,0,0),'hand.L':(60,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)}),'q'),(.68,add(st(-.17,-.15,17,.26,-.07),{'spine':(18,0,0),'chest':(26,0,0),'head':(-24,0,0),'armU.R':(-44,-36,24),'armU.L':(-44,36,-24),'armL.R':(-24,0,0),'armL.L':(-24,0,0),'fing.L':(0,44,0),'fing.R':(0,-44,0)}),'o'),(1,add(st(),DG))],.014)
    # ---------- замах сильного удара ----------
    cg={'spine':(4,0,-22),'chest':(4,0,-46),'neck':(0,0,22),'head':(-6,0,44),'clav.R':(0,8,0),'armU.R':(-58,64,0),'armL.R':(-88,0,0),'hand.R':(-30,0,0),'fing.R':(0,-44,0),'armU.L':(-58,2,0),'armL.L':(-58,0,0)}
    R.anim('chg',1.,lambda t:add(relax,st(-.13,.05,4,.02,-.02),cg,{'chest':(.6*S(3*t),0,.5*S(2*t)),'armU.R':(.9*S(3*t,.2),0,0)}))
    # ---------- арбалет ----------
    def xb(t,rec=0.,dip=0.):
        P=add(relax,st(-.07,.02+rec*.05,2-rec*4),{'spine':(4-rec*6,0,-8),'chest':(6-rec*8,0,-14),'neck':(4,0,6),'head':(2,0,16),'fing.R':(0,-44,0)});W=rz(0)@rx(22-rec*16+dip*62);T=np.array([-.085*k,(-.30+rec*.08-dip*.02)*k,(1.29-.07-dip*.34)*k]);P=reach(B,P,'R',T,(-.7,.35,-.6),W);return P
    R.anim('xb_hold',1.,lambda t:grip2(B,add(xb(t),{'chest':(.4*S(t),0,0)}),.34,(.55,-.1,-.8)))
    R.anim('xb_rel',.34,lambda t:grip2(B,xb(t,math.sin(math.pi*min(1,t*1.6))**.6 if t<.62 else 0),.34,(.55,-.1,-.8)))
    def xl(t):
        u=max(0,min(1,t/.16)) if t<.5 else max(0,min(1,(1-t)/.14));u=sm(u);P=xb(t,0,u);P=add(P,{'spine':(10*u,0,0),'chest':(12*u,0,0),'head':(14*u,0,0)});q=.30-.24*(sm(max(0,min(1,(t-.24)/.38))) if t<.7 else 1-sm(min(1,(t-.7)/.2)));return grip2(B,P,.34*(1-u)+q*u,(.55,-.1,-.8))
    R.anim('xb_load',1.2,xl)
    bw={'spine':(0,0,-24),'chest':(0,0,-52),'neck':(0,0,22),'head':(-2,0,56),'armU.L':(-88,0,66),'armL.L':(-3,0,0),'fing.L':(0,42,0),'fing.R':(0,-46,0)};full=add(bw,{'armU.R':(-88,52,30),'armL.R':(-134,0,0),'clav.R':(0,6,-8),'chest':(-2,0,-6)})
    K('bow',.8,[(0,add(st(),gd)),(.3,add(st(-.05),bw,{'armU.R':(-84,4,72),'armL.R':(-40,0,0)})),(1,add(st(-.07,.02,-2),full))],.01);R.anim('bow_hold',1.,lambda t:add(relax,st(-.07,.02,-2),full,{'chest':(.5*S(t),0,.4*S(2*t)),'armU.R':(.6*S(3*t),0,0)}));K('bow_rel',.34,[(0,add(st(-.07,.02,-2),full)),(.22,add(st(-.07,.02,-2),bw,{'armU.R':(-74,84,10),'armL.R':(-70,0,0),'fing.R':(0,46,0),'chest':(-3,0,-10)}),'o'),(1,add(st(),gd))],.0)
    cs={'spine':(2,0,-10),'chest':(4,0,-18),'neck':(0,0,8),'head':(-6,0,20),'armU.R':(-74,0,14),'armL.R':(-22,0,0),'armU.L':(-78,26,0),'armL.L':(-30,0,10)}
    K('cast',.6,[(0,add(st(),gd)),(.3,add(st(-.08,.0,4),cs)),(.46,add(st(-.08,.0,4),cs,{'chest':(2,0,0)})),(.54,add(st(-.05,.1,-6),cs,{'spine':(-10,0,0),'chest':(-18,0,0),'head':(10,0,0),'armU.R':(-22,0,0),'armU.L':(-18,0,0)}),'q'),(1,add(st(),gd))],.012);hit('throw',.55,{'spine':(-6,0,-16),'chest':(-14,0,-34),'head':(4,0,34),'armU.R':(-150,40,0),'armL.R':(-96,0,0),'armU.L':(-70,-10,0)},{'spine':(12,0,12),'chest':(20,0,30),'head':(-10,0,-26),'armU.R':(-104,0,14),'armL.R':(-6,0,0),'hand.R':(40,0,0),'armU.L':(20,-24,0)},{'spine':(14,0,16),'chest':(22,0,40),'head':(-10,0,-34),'armU.R':(-40,-14,30),'armL.R':(-14,0,0),'armU.L':(24,-24,0)},W0,ST1,.34,.48,.62)
    def rollf(t):
        s=math.sin(math.pi*min(1,t*1.02))**.7;u=sm(min(1,t/.86));h=-.52*k*math.sin(math.pi*min(1,.06+t*.94))**.75;return {'hips':(360*u,0,0,0,0,h),'spine':(46*s,0,0),'chest':(40*s,0,0),'neck':(26*s,0,0),'head':(30*s,0,0),'legU.L':(-118*s,0,0),'legU.R':(-108*s,0,0),'legL.L':(126*s,0,0),'legL.R':(116*s,0,0),'foot.L':(20*s,0,0),'foot.R':(20*s,0,0),'armU.L':(-70*s,-10*s,0),'armU.R':(-70*s,10*s,0),'armL.L':(-104*s,0,0),'armL.R':(-104*s,0,0)}
    R.anim('roll',.6,rollf,keys=[i/24 for i in range(25)])
    low=legs(.03*k,-.5*k,14,(.18*k,0,0),(-.2*k,.09*k,58));lw=add(low,{'spine':(22,0,0),'chest':(16,0,0),'neck':(-6,0,0),'head':(-10,0,0)})
    K('gather',.75,[(0,{}),(.34,add(lw,{'armU.L':(-50,8,0),'armU.R':(-74,-6,0),'armL.L':(-30,0,0),'armL.R':(-14,0,0),'fing.R':(0,20,0)})),(.52,add(lw,{'spine':(3,0,0),'armU.L':(-54,8,0),'armU.R':(-66,-6,0),'armL.L':(-24,0,0),'armL.R':(-30,0,0),'fing.R':(0,-50,0)})),(.66,add(lw,{'spine':(-6,0,-6),'armU.R':(-30,0,0),'armL.R':(-80,0,0),'fing.R':(0,-50,0)})),(1,{})],.02)
    # ---------- жесты ----------
    ev=lambda t,a=.16,b=.2:sm(max(0,min(1,t/a)))*sm(max(0,min(1,(1-t)/b)))
    LS=legs(0,-.008*k,0,(.03*k,0,0),(-.03*k,0,0))
    def em(nm,L_,f,a=.16,b=.2):R.anim(nm,L_,lambda t:add(relax,LS,scl(f(t),ev(t,a,b))))
    em('em_wave',1.7,lambda t:{'chest':(-4,-3,6),'neck':(0,4,-2),'head':(-6,6,-4),'clav.R':(0,14,0),'armU.R':(-152,34,0),'armL.R':(-34,22*S(3*t),0),'hand.R':(0,16*S(3*t,-.08),0),'fing.R':(0,14,0),'armU.L':(4,-6,0)})
    em('em_point',1.4,lambda t:{'chest':(4,0,16),'spine':(2,0,6),'neck':(0,0,-8),'head':(-4,0,-12),'clav.R':(0,4,8),'armU.R':(-88-3*S(2*t),-4,4),'armL.R':(12,0,0),'hand.R':(4,0,0),'fing.R':(0,-24,0),'armU.L':(10,-8,0)},.14,.24)
    em('em_bow',1.7,lambda t:{'hips':(6,0,0,0,.05*k,0),'legU.L':(-6,0,0),'legU.R':(-6,0,0),'spine':(20,0,0),'chest':(22,0,0),'neck':(10,0,0),'head':(12,0,0),'armU.R':(-34,-26,20),'armL.R':(-92,0,0),'fing.R':(0,-10,0),'armU.L':(14,-10,0)},.34,.36)
    em('em_nod',1.,lambda t:{'neck':(5+7*S(2*t,-.2),0,0),'head':(4+13*S(2*t,-.24),0,0),'chest':(2,0,0)})
    em('em_no',1.2,lambda t:{'neck':(2,0,12*S(2*t)),'head':(3,3,26*S(2*t,-.05)),'chest':(0,0,-4*S(2*t)),'armU.R':(-28,20,0),'armL.R':(-66,20*S(2*t),0),'fing.R':(0,10,0)})
    em('em_laugh',2.,lambda t:{'hips':(0,0,0,0,0,.010*k*abs(S(5*t))),'spine':(8+3*abs(S(5*t)),0,0),'chest':(4+8*abs(S(5*t,-.03)),0,3*S(t)),'neck':(-12,0,0),'head':(-16+9*abs(S(5*t,-.06)),5*S(t),0),'jaw':(18+8*abs(S(5*t)),0,0),'armU.L':(-30,10,0),'armL.L':(-86,0,0),'armU.R':(-30,-10,0),'armL.R':(-86,0,0),'clav.L':(0,-5*abs(S(5*t)),0),'clav.R':(0,5*abs(S(5*t)),0)})
    em('em_call',1.5,lambda t:{'chest':(2,0,-10),'neck':(0,0,6),'head':(-6,0,10),'clav.R':(0,10,0),'armU.R':(-62+22*S(2*t),44,0),'armL.R':(-52-46*max(0,S(2*t,-.1)),0,0),'hand.R':(-14-22*S(2*t,-.16),0,0),'fing.R':(0,-14-14*S(2*t,-.2),0),'armU.L':(6,-6,0)})
    em('em_clap',1.8,lambda t:(lambda c:{'chest':(6,0,0),'head':(-8,0,3*S(t)),'armU.L':(-52,14+14*c,0),'armU.R':(-52,-14-14*c,0),'armL.L':(-62,0,-26*c),'armL.R':(-62,0,26*c),'fing.L':(0,-10,0),'fing.R':(0,10,0)})(.5+.5*S(6*t)))
    def dnc(t):
        u=S(4*t);h=abs(S(4*t));q=legs(0,(-.05+.045*h)*k,3,(.03*k,.10*k*max(0,u),18*max(0,u)),(-.03*k,.10*k*max(0,-u),18*max(0,-u)),.045*k*S(4*t,.0));e=ev(t,.08,.1);sp_=360*sm(max(0,min(1,(t-.42)/.2)))
        return add(relax,scl(q,e),scl({'spine':(4,-7*u,8*u),'chest':(-4,8*u,-12*u),'neck':(0,-6*u,4*u),'head':(-6,7*u,5*S(2*t)),'armU.L':(-40,-74-16*u,0),'armU.R':(-40,74-16*u,0),'armL.L':(-84-22*S(4*t,.1),0,0),'armL.R':(-84+22*S(4*t,.1),0,0),'hand.L':(-16*u,0,0),'hand.R':(16*u,0,0),'fing.L':(0,20,0),'fing.R':(0,-20,0)},e),{'hips':(0,0,-sp_)})
    R.anim('em_dance',4.8,dnc)
    K('build',.5,[(0,{}),(.34,add(st(-.03),{'chest':(-6,0,-16),'head':(4,0,14),'armU.R':(-120,14,0),'armL.R':(-80,0,0),'hand.R':(-24,0,0),'armU.L':(-54,0,0),'armL.L':(-40,0,0)}),'o'),(.52,add(st(-.08,-.03,6),{'spine':(10,0,4),'chest':(14,0,8),'head':(-10,0,-4),'armU.R':(-70,-2,0),'armL.R':(-22,0,0),'hand.R':(20,0,0),'armU.L':(-56,0,0),'armL.L':(-34,0,0)}),'i'),(1,{})],.015)
    mouth={'armU.R':(-54,-20,0),'armL.R':(-122,0,0),'hand.R':(-10,0,0),'fing.R':(0,-44,0),'neck':(4,0,0)}
    K('eat',1.1,[(0,{}),(.2,add(mouth,{'head':(6,0,0),'jaw':(16,0,0)})),(.34,add(mouth,{'head':(10,0,0),'armU.R':(4,0,0)})),(.5,add(mouth,{'head':(4,0,0),'jaw':(14,0,0)})),(.64,add(mouth,{'head':(10,0,0),'armU.R':(4,0,0)})),(.8,add(mouth,{'head':(5,0,0),'jaw':(8,0,0),'armU.R':(12,0,0),'armL.R':(24,0,0)})),(1,{})]);K('drink',1.2,[(0,{}),(.24,add(mouth,{'head':(-6,0,0)})),(.44,add(mouth,{'head':(-26,0,0),'neck':(-10,0,0),'chest':(-8,0,0),'armU.R':(-22,0,0),'hand.R':(-34,0,0)})),(.72,add(mouth,{'head':(-30,0,0),'neck':(-10,0,0),'chest':(-9,0,0),'armU.R':(-26,0,0),'hand.R':(-40,0,0)})),(1,{})])
    def sitf(t):
        P=add(relax,legs(.05*k,-.765*k,-7,(.50*k,.0,-8),(.40*k,.0,-8)),{'spine':(15,0,0),'chest':(12,0,2),'neck':(4,0,0),'head':(-8+3*S(t,.2),0,8*S(t))},breath(t))
        for n,x in(('legU.L',1),('legU.R',-1)):P=add(P,{n:(0,-7*x,0)})
        F=fk(B,P)
        for s_,x in(('L',1),('R',-1)):kn=F['legL.'+s_][1];P=reach(B,P,s_,kn+np.array([-.045*x,-.02,.075])*k,(x*.9,.3,-.3));P['fing.'+s_]=(0,28*x,0)
        return P
    R.anim('sit',4.,sitf);lie=add(fall,{'head':(4,0,-20),'armU.L':(-30,60,0),'armL.L':(-60,0,0),'jaw':(-18,0,0)});R.anim('sleep',4.5,lambda t:add(relax,lie,{'chest':(2.2*S(t),0,0),'spine':(1.2*S(t,-.04),0,0)}))
    R.anim('stun',1.4,lambda t:add(relax,st(-.1,.02,4),{'spine':(16,5*S(t),6*S(t,.2)),'chest':(12,6*S(t,.1),0),'head':(16,10*S(t,.25),14*S(t,.4)),'armU.L':(-10,-14,0),'armU.R':(-10,14,0)}));K('cheer',1.2,[(0,{}),(.25,add(legs(0,-.08*k,6),{'armU.R':(-40,10,0),'armL.R':(-90,0,0)})),(.5,add(legs(0,.03*k,-6,(.04*k,.03*k,20),(-.04*k,.03*k,20)),{'chest':(-14,0,0),'head':(-22,0,0),'jaw':(26,0,0),'armU.R':(-176,16,0),'armL.R':(-10,0,0),'armU.L':(-30,-30,0)}),'o'),(.75,add(legs(0,-.02*k,-4),{'chest':(-12,0,0),'head':(-20,0,0),'jaw':(20,0,0),'armU.R':(-168,16,0),'armL.R':(-20,0,0),'armU.L':(-20,-30,0)})),(1,{})])
# ================= звери =================
def qbones(L,H,o):
    """L длина корпуса, H высота в холке; o: neck,nup,head,tail,w,low(присед задних)"""
    w=o.get('w',.1);hz=H*.9;fy=-L*.42;by=L*.42;nk=o.get('neck',.3);nu=o.get('nup',.25);hd=o.get('head',.3);tl=o.get('tail',.35);b=o.get('sq',1.)
    B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,by*.9,hz),(0,by*.2,hz+.01)),'spine':('body',(0,by*.2,hz+.01),(0,fy*.25,hz+.015*H)),'chest':('spine',(0,fy*.25,hz+.015*H),(0,fy*1.05,hz+.03*H))}
    n0=np.array([0,fy*1.05,hz+.05*H]);n2=n0+np.array([0,-nk*.8,nu]);n1=(n0+n2)/2+np.array([0,.01,.02]);B['neck']=('chest',tuple(n0),tuple(n1));B['neck2']=('neck',tuple(n1),tuple(n2));h1=n2+np.array([0,-hd,-hd*o.get('hdrop',.25)]);B['head']=('neck2',tuple(n2),tuple(h1));B['jaw']=('head',tuple(n2+np.array([0,-hd*.25,-hd*.22])),tuple(n2+np.array([0,-hd*.95,-hd*(o.get('hdrop',.25)+.12)])))
    for s,x in(('L',1),('R',-1)):B['ear'+s]=('head',tuple(n2+np.array([x*hd*.2,-hd*.08,hd*.2])),tuple(n2+np.array([x*hd*.32,-hd*.02,hd*.52])))
    t0=np.array([0,by*1.0,hz+.02*H]);p=t0
    for i in range(3):q=p+np.array([0,tl/3*(.8 if i==0 else 1),-tl/3*(.75 if i==0 else .5)*o.get('tdrop',1.)]);B['tail%d'%(i+1)]=('body' if i==0 else 'tail%d'%i,tuple(p),tuple(q));p=q
    for s,x in(('L',1),('R',-1)):
        X=x*w;sh=np.array([X*.9,fy*.92,hz*.86]);el=np.array([X,fy*.92+.10*H*b,hz*.53]);wr=np.array([X,fy*.92+.01*H,H*.17]);pw=np.array([X,fy*.92-.03*H,H*.03]);B['f%sU'%s]=('chest',tuple(sh),tuple(el));B['f%sL'%s]=('f%sU'%s,tuple(el),tuple(wr));B['f%sF'%s]=('f%sL'%s,tuple(wr),tuple(pw))
        hp=np.array([X*.9,by*.82,hz*.88]);kn=np.array([X*1.05,by*.82-.13*H*b,hz*.52]);hk=np.array([X,by*.82+.13*H*b,H*.27]);pw=np.array([X,by*.82+.04*H,H*.03]);B['b%sU'%s]=('body',tuple(hp),tuple(kn));B['b%sL'%s]=('b%sU'%s,tuple(kn),tuple(hk));B['b%sF'%s]=('b%sL'%s,tuple(hk),tuple(pw))
    return B
def qanims(R,B,L,H,kind='dog'):
    hop=kind=='hop'
    LG={n:Leg(B,n,(n+'U',n+'L'),-1 if n[0]=='f' else 1) for n in('fL','fR','bL','bR')};pc=np.array(B['body'][1])[1:];foot={n:(np.array(B[n+'F'][1])[1:],np.array(B[n+'F'][2])[1:]) for n in LG};heavy=kind in('bear','boar','elk')
    chain=('body','spine','chest')
    def solve(P,T):
        """P — поза корпуса, T[n]=(вперёд,вверх,наклон плюсны)"""
        q=dict(P);b=np.zeros(6);b[:len(P.get('body',()))]=P.get('body',());off=b[4:6];ps=P.get('spine',(0,))[0];pcst=P.get('chest',(0,))[0]
        s0=np.array(B['spine'][1])[1:];c0=np.array(B['chest'][1])[1:]
        for n,l in LG.items():
            y,z_,ft=T.get(n,(0,0,0));wr,pw=foot[n]
            if n[0]=='b':h=rotp(l.h,pc,b[0])+off;pit=b[0]
            else:
                h=rotp(l.h,c0,pcst);h=rotp(h,s0,ps);h=rotp(h,pc,b[0])+off;pit=b[0]+ps+pcst
            tp=pw+np.array([-y,z_]);tw=tp+rotp(wr-pw,(0,0),ft);q.update(l.solve(tw,par=h,pitch=pit,foot=ft,third=n+'F'))
        return q
    tail=lambda t,a,ph=0:{'tail%d'%i:(0,0,a*S(t,ph-.12*i)) for i in(1,2,3)}
    ear=lambda t:{'earL':(0,0,14*max(0,S(3*t))**8*1.),'earR':(0,0,-14*max(0,S(3*t,.35))**8)}
    def idl(t):
        look=seq(t,[(0,{}),(.10,{}),(.17,{'neck':(-4,0,16),'neck2':(-3,0,12),'head':(-2,5,16),'earL':(0,0,10),'earR':(0,0,-4)},'o'),(.36,{'neck':(-4,0,17),'neck2':(-3,0,12),'head':(-1,5,17)}),(.45,{'neck':(2,0,-4),'head':(4,0,-2)}),(.52,{'neck':(-3,0,-16),'neck2':(-4,0,-10),'head':(-3,-5,-15),'earL':(0,0,4),'earR':(0,0,-12)},'o'),(.68,{'neck':(-3,0,-15),'neck2':(-4,0,-10),'head':(-2,-5,-14)}),(.78,{'neck':(12,0,-2),'neck2':(6,0,0),'head':(10,0,0)}),(.9,{'neck':(13,0,3),'neck2':(6,0,2),'head':(11+2*S(9*t),0,2)}),(1,{})])
        w=S(t,.05);br=S(4*t);return add(solve({'body':(0,1.1*w,.8*w,.016*H*w,0,.004*H*br-.006*H),'spine':(.7*br,0,-.6*w),'chest':(-.7*br,-.9*w,-.6*w)},{'bL':(-.05*H,.0,0),'bR':(.05*H,0,0),'fR':(.03*H,0,0)}),look,{'neck':(1.4*S(4*t,.1),0,0),'jaw':(3+3*S(9*t),0,0) if kind=='dog' else (1.5,0,0)},{'tail1':(0,0,5*S(2*t)),'tail2':(0,0,9*S(2*t,-.12)),'tail3':(0,0,12*S(2*t,-.24))},ear(t))
    R.anim('idle',8.5,idl)
    nd=np.array(B['neck'][1])[1:];hh=np.array(B['head'][2])[2];gr=min(78,D(math.asin(min(1,max(.1,(hh-.03*H)/(np.linalg.norm(np.array(B['head'][2])-np.array(B['neck'][1]))+.001)*.98)))))*.62
    R.anim('graze',4.,lambda t:add(solve({'body':(2,0,0,0,-.02,-.02*H),'chest':(5,0,0)},{'fL':(.1*H,0,0),'fR':(-.06*H,0,0)}),{'neck':(gr*.55+2*S(2*t),0,5*S(t)),'neck2':(gr*.35,0,0),'head':(gr*.15+5*S(4*t),0,4*S(t,.2)),'jaw':(5+6*S(6*t),0,0)},tail(2*t,14),ear(t)))
    def gait(T_,Ls,duty,ph,lift,flex,bob,pit,hd,name,drop=.02,tk=30):
        SPEED[(R.o.name,name)]=Ls*H/(duty*T_)
        def ft(p):
            p%=1
            if p<duty:u=p/duty;return Ls*H*(.5-u),0,(0 if u<.6 else -tk*.5*((u-.6)/.4)**2)
            u=(p-duty)/(1-duty);e=.5-.5*math.cos(math.pi*u);return Ls*H*(-.5+e),lift*H*math.sin(math.pi*u)**.8,-tk*math.sin(math.pi*min(1,u*1.25))
        def f(t):
            T={}
            for n,p in zip(('fL','fR','bL','bR'),ph):
                y,z_,a=ft(t+p);T[n]=(y,z_,a if n[0]=='f' else -a*.6)
            bb=S(2*t if flex<4 else t,-.1);P={'body':(pit*S(t,.12)+flex*S(t,.0),0,3*S(t) if flex<4 else 0,.012*H*S(t),0,-drop*H+bob*H*bb),'spine':(-flex*S(t,.02),1.5*S(t),-2*S(t)),'chest':(-flex*.8*S(t,.05),-1.5*S(t),-2*S(t))}
            return add(solve(P,T),{'neck':(hd+(-flex*.4)*S(t,.12)+1.5*S(2*t,.1),0,0),'neck2':(-flex*.3*S(t,.18),0,0),'head':(-hd*.7+2*S(2*t,.2)+flex*.5*S(t,.2),0,0),'jaw':(6 if flex>4 else 2,0,0),'tail1':(-14 if flex>4 else -4,0,6*S(t)),'tail2':(-8*S(t,.2) if flex>4 else 0,0,8*S(t,-.1)),'tail3':(-8*S(t,.1) if flex>4 else 0,0,8*S(t,-.2)),'earL':(-24 if flex>4 else 0,0,0),'earR':(-24 if flex>4 else 0,0,0)})
        return f
    slow=1.25 if heavy else 1.
    R.anim('walk',1.1*slow,gait(1.1*slow,.62,.64,(0,.5,.75,.25),.09,1.2,.012,.6,4,'walk'));R.anim('trot',.62*slow,gait(.62*slow,.95,.48,(0,.5,.5,0),.16,2.,.03,1.,2,'trot',.03));
    if kind=='hop':R.anim('run',.5,gait(.5,2.6,.36,(0,.06,.45,.5),.5,17,.16,8,-4,'run',.02,40))
    else:R.anim('run',.5*slow,gait(.5*slow,(2.1 if not heavy else 1.75),.32 if not heavy else .38,(0,.14,.50,.60) if kind!='deer' else (0,.10,.46,.54),.32 if not heavy else .22,14 if kind=='dog' else 11 if not heavy else 7,.085,6,3,'run',.05,48))
    if kind=='dog':R.anim('stalk',1.7,lambda t,g=gait(1.7,.50,.70,(0,.5,.75,.25),.10,1.4,.006,.5,26,'stalk',.17,26):add(g(t),{'neck2':(-12,0,0),'head':(-14,0,0),'chest':(4,0,0),'earL':(12,0,0),'earR':(12,0,0),'tail1':(10,0,0)}))
    LB={'neck':.4,'neck2':.8,'head':1.2,'jaw':.5,'tail1':1,'tail2':2,'tail3':3,'earL':2,'earR':2}
    def K(nm,L_,ks,lag=.02):R.anim(nm,L_,drag([(a[0],add(solve(a[1],a[2]),a[3]))+tuple(a[4:]) for a in ks],LB,lag))
    Z=({},{},{})
    but=kind in('boar','elk','deer')
    if but:K('attack1',.75,[(0,)+Z,(.36,{'body':(-3,0,0,0,.1*L,-.06*H),'chest':(6,0,0)},{},{'neck':(24,0,0),'neck2':(10,0,0),'head':(10,0,0),'earL':(-30,0,0),'earR':(-30,0,0)},'o'),(.5,{'body':(-5,0,0,0,-.2*L,.02*H),'chest':(-10,0,0)},{'fL':(.26*L,0,0),'fR':(.12*L,.1*H,-20),'bL':(-.05*L,0,0),'bR':(-.12*L,0,0)},{'neck':(-16,0,0),'neck2':(-14,0,8),'head':(-26,0,14),'jaw':(14,0,0)},'q'),(.66,{'body':(-3,0,0,0,-.17*L,0),'chest':(-7,0,0)},{'fL':(.26*L,0,0),'fR':(.12*L,0,0),'bL':(-.05*L,0,0),'bR':(-.1*L,0,0)},{'neck':(-10,0,4),'neck2':(-10,0,8),'head':(-20,0,18)},'o'),(1,)+Z])
    else:K('attack1',.7,[(0,)+Z,(.36,{'body':(2,0,0,0,.12*L,-.13*H),'spine':(4,0,0),'chest':(5,0,0)},{'fL':(.08*L,0,0),'fR':(-.02*L,0,0)},{'neck':(10,0,0),'neck2':(-8,0,0),'head':(-10,0,0),'jaw':(10,0,0),'earL':(-34,0,0),'earR':(-34,0,0)},'o'),(.47,{'body':(-9,0,0,0,-.22*L,.12*H),'spine':(-6,0,0),'chest':(-4,0,0)},{'fL':(.4*L,.3*H,-36),'fR':(.34*L,.24*H,-36),'bL':(-.12*L,0,0),'bR':(-.16*L,0,0)},{'neck':(-6,0,0),'neck2':(4,0,0),'head':(-14,0,0),'jaw':(44,0,0)},'i'),(.54,{'body':(-4,0,0,0,-.3*L,.03*H),'chest':(6,0,0)},{'fL':(.42*L,0,0),'fR':(.36*L,0,0),'bL':(-.1*L,.02*H,0),'bR':(-.16*L,.02*H,0)},{'neck':(14,0,0),'neck2':(10,0,0),'head':(10,0,0),'jaw':(2,0,0)},'q'),(.72,{'body':(-2,0,0,0,-.24*L,-.04*H)},{'fL':(.36*L,0,0),'fR':(.3*L,0,0),'bL':(-.06*L,0,0),'bR':(-.1*L,0,0)},{'neck':(8,0,16),'neck2':(6,0,10),'head':(6,10,14),'jaw':(6,0,0)},'o'),(1,)+Z])
    up=({'body':(-40,0,0,0,.0,.08*H),'spine':(-7,0,0),'chest':(-6,0,0)},{'fL':(.3*L,1.0*H,-60),'fR':(.24*L,.88*H,-60),'bL':(.04*L,0,0),'bR':(-.06*L,0,0)},{'neck':(10,0,0),'neck2':(10,0,0),'head':(20,0,0),'jaw':(34,0,0)});dn=({'body':(5,0,0,0,-.06*L,-.12*H),'chest':(6,0,0)},{'fL':(.12*L,0,0),'fR':(.06*L,0,0)},{'neck':(18,0,0),'neck2':(6,0,0),'head':(6,0,0),'jaw':(26,0,0)})
    K('slam',1.3,[(0,)+Z,(.2,{'body':(3,0,0,0,.05*L,-.14*H)},{},{'neck':(14,0,0)}),(.45,*up,'o'),(.53,*dn,'q'),(.68,*dn,'o'),(1,)+Z]);K('cast',1.2,[(0,)+Z,(.42,{'body':(-3,0,0,0,.03,-.03*H),'chest':(-6,0,0)},{},{'neck':(-34,0,0),'neck2':(-22,0,0),'head':(-26,0,0),'jaw':(30,0,0),'earL':(-34,0,0),'earR':(-34,0,0)}),(.8,{'body':(-3,0,0,0,.03,-.03*H),'chest':(-6,0,0)},{},{'neck':(-32,0,6),'neck2':(-22,0,0),'head':(-28,0,-5),'jaw':(34,0,0),'earL':(-34,0,0),'earR':(-34,0,0)}),(1,)+Z]);K('roar',2.2,[(0,)+Z,(.25,{'body':(2,0,0,0,.05*L,-.1*H)},{},{'neck':(18,0,0),'head':(12,0,0)}),(.4,{'body':(-4,0,0,0,-.05*L,0),'chest':(-8,0,0)},{'fL':(.12*L,0,0)},{'neck':(-26,0,0),'neck2':(-12,0,0),'head':(-14,0,0),'jaw':(48,0,0)},'o'),(.78,{'body':(-4,0,0,0,-.05*L,0),'chest':(-8,0,0)},{'fL':(.12*L,0,0)},{'neck':(-24,0,12),'neck2':(-10,0,0),'head':(-12,0,-8),'jaw':(44,0,0)}),(1,)+Z])
    K('hurt',.4,[(0,)+Z,(.24,{'body':(-2,4,7,.03*H,.07*L,-.07*H),'spine':(0,0,6),'chest':(-4,0,-8)},{'fL':(-.04*L,0,0)},{'neck':(-18,0,16),'neck2':(-8,0,8),'head':(4,14,14),'jaw':(26,0,0),'earL':(-34,0,0),'earR':(-34,0,0)},'o'),(1,)+Z])
    r=abs(B['fLU'][1][0]);side={'body':(0,88,0,.0,0,-(H*.9-r*1.5)),'neck':(8,0,-6),'neck2':(6,0,0),'head':(4,0,-10),'jaw':(16,0,0),'fLU':(-22,0,0),'fRU':(-4,0,0),'bLU':(14,0,0),'bRU':(-2,0,0),'fLL':(24,0,0),'bLL':(-16,0,0),'tail1':(10,0,10)}
    LIE={'body':(0,0,0,0,0,-.62*H),'neck':(24,0,10),'neck2':(14,0,16),'head':(-8,0,24),'fLU':(-62,0,0),'fRU':(-56,0,0),'fLL':(150,0,0),'fRL':(147,0,0),'fLF':(8,0,0),'fRF':(8,0,0),'bLU':(-52,0,0),'bRU':(-50,0,0),'bLL':(66,0,0),'bRL':(64,0,0),'bLF':(-66,0,0),'bRF':(-64,0,0),'tail1':(10,0,34),'tail2':(0,0,24)}
    def dth(side_,x,T0):
        m=lambda P:{({'L':'R','R':'L'}[k_[1]]).join([k_[0],k_[2:]]) if k_[0] in'fb' and k_[1] in'LR' and x<0 and len(k_)==3 else k_:(v_[0],v_[1]*x if len(v_)>1 else 0,v_[2]*x if len(v_)>2 else 0)+tuple(v_[3:]) for k_,v_ in P.items()}
        E_=m(side_);return lambda t:seq(t,[(0,solve({},{})),(.14,add(solve({'body':(-5,5*x,4*x,.04*H*x,.05*L,-.05*H),'chest':(-4,0,-6*x)},{}),{'neck':(-22,0,16*x),'neck2':(-8,0,6*x),'head':(-6,10*x,6*x),'jaw':(34,0,0),'earL':(-26,0,0),'earR':(-26,0,0)}),'o'),(.34,add({k_:v_ for k_,v_ in scl(LIE,.58).items() if k_[0] in 'fb'},{'body':(4,8*x,0,0,0,0),'chest':(6,4*x,0),'fLU':(-8,0,0),'fRU':(6,0,0),'bLU':(5,0,0),'bRU':(-5,0,0),'neck':(16,0,-8*x),'neck2':(8,0,0),'head':(10,0,0),'tail1':(-14,0,8)})),(.58,add(E_,{'body':(0,-7*x,0,0,0,.03*H),'neck':(-16,0,6*x),'neck2':(-10,0,0),'head':(-8,0,0),'tail2':(-20,0,0)}),'i'),(.66,add(E_,{'body':(0,2.5*x,0,0,0,.022*H),'neck':(6,0,0),'fLU':(-7,0,0),'bRU':(8,0,0)}),'o'),(.76,add(E_,{'neck':(2,0,0),'neck2':(1,0,0),'tail2':(3,0,0)})),(.9,E_),(1,E_)])
    zz=-(H*.9-r*1.5)
    sA=add(side,{'spine':(5,0,5),'chest':(4,0,6),'neck':(-4,-6,10),'neck2':(4,0,10),'head':(2,-6,6),'fLU':(-14,0,0),'fRU':(20,0,0),'fRL':(-26,0,0),'fLL':(-10,0,0),'bLU':(-22,0,0),'bRU':(16,0,0),'bLL':(26,0,0),'bRL':(-8,0,0),'bLF':(-16,0,0),'tail1':(0,0,-16),'tail2':(8,0,-16),'tail3':(6,0,-14)})
    sB=add(side,{'body':(0,-3,14),'spine':(-7,0,-7),'chest':(-9,0,-8),'neck':(-22,0,-6),'neck2':(-14,0,-4),'head':(-14,0,8),'fLU':(-34,0,0),'fRU':(-30,0,0),'fLL':(-14,0,0),'fRL':(10,0,0),'bLU':(26,0,0),'bRU':(20,0,0),'bLL':(8,0,0),'tail1':(-12,0,18),'tail2':(0,0,14)})
    sp=add(LIE,{'body':(1,11,0,0,0,-.02*H),'spine':(0,4,6),'chest':(0,6,6),'neck':(10,8,4),'neck2':(8,14,-6),'head':(4,28,-18),'jaw':(14,0,0),'fRU':(-16,0,0),'fRL':(-143,0,0),'fRF':(-10,0,0),'bRU':(96,0,0),'bRL':(-42,0,0),'bRF':(62,0,0),'tail1':(0,0,-50),'tail2':(0,0,-36)})
    R.anim('death',1.35,dth(sA,1,0));R.anim('death2',1.25,dth(sB,-1,0));(None if hop else R.anim('death3',1.5,dth(sp,1,0)))
    lie={'body':(0,0,0,0,0,-.62*H),'neck':(24,0,10),'neck2':(14,0,16),'head':(-8,0,24),'fLU':(-62,0,0),'fRU':(-56,0,0),'fLL':(150,0,0),'fRL':(147,0,0),'fLF':(8,0,0),'fRF':(8,0,0),'bLU':(-52,0,0),'bRU':(-50,0,0),'bLL':(66,0,0),'bRL':(64,0,0),'bLF':(-66,0,0),'bRF':(-64,0,0),'tail1':(10,0,34),'tail2':(0,0,24)}
    R.anim('sleep',4.5,lambda t:add(lie,{'chest':(1.4*S(t),0,0),'spine':(1.*S(t,-.05),0,0)}));R.anim('howl',3.,drag([(0,solve({},{})),(.25,add(solve({'body':(-3,0,0,0,.03,-.04*H),'chest':(-6,0,0)},{}),{'neck':(-34,0,0),'neck2':(-26,0,0),'head':(-34,0,0),'jaw':(20,0,0)})),(.8,add(solve({'body':(-3,0,0,0,.03,-.04*H),'chest':(-7,0,0)},{}),{'neck':(-38,0,5),'neck2':(-28,0,0),'head':(-36,0,0),'jaw':(24,0,0)})),(1,solve({},{}))],LB,.03))
