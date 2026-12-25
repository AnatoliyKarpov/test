# то, чем бьют боссы: корни, терновник, коконы, колокола, снежный ком, глыба, щупальце. python3 bossmk.py [имя ...]
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0]);A4=sys.argv[1:];sys.argv=sys.argv[:1]
from builds2 import *
B={}
def bp(f):B[f.__name__]=f;return f
R=lambda s:np.random.default_rng(s)
def crook(h,r,s,c,lean=.35,n=7,mat='bark'):
    q=R(s);P=[];x=y=0.;dx,dy=q.uniform(-1,1,2)*lean
    for i in range(n):t=i/(n-1);P.append((x,y,-.35+h*t));x+=dx*h/n*(.3+t)+q.uniform(-.05,.05);y+=dy*h/n*(.3+t)+q.uniform(-.05,.05)
    return tube(P,[r*(1-.92*(i/(n-1))**1.3) for i in range(n)],c,9,mat=mat),P
@bp
def bx_root():
    o=[];q=R(3)
    for i in range(5):
        a=i/5*6.283+.4;t,P=crook(q.uniform(1.3,2.3) if i else 2.5,q.uniform(.10,.16),i+4,['#4b3a29','#5b4733','#3d2e20'][i%3],.55);d=np.array([math.cos(a),math.sin(a),0])*(.34 if i else 0);o.append(t.tr(d))
        for k in(2,3,4):o.append(cone(.035,.20,'#8a7350',5,mat='bark').tr(np.array(P[k])+d,(q.uniform(-90,90),q.uniform(-90,90),0)))
    o+=[ell((.42,.42,.12),'#3a2b1e',14,6,mat='plain').tr((0,0,-.02)).noise(.06,4)]+[rock(.12,'#4a3a2a',1,.4,(1,1,.7),i).tr((.5*math.cos(i*1.3),.5*math.sin(i*1.3),.04)) for i in range(6)]
    return o
@bp
def bx_thorn():
    o=[];q=R(9)
    for i in range(6):
        x=-.8+.32*i;P=[(x,q.uniform(-.1,.1),-.3),(x+q.uniform(-.2,.2),q.uniform(-.2,.2),.45),(x+q.uniform(-.35,.35),q.uniform(-.2,.2),.95),(x+q.uniform(-.5,.5),q.uniform(-.25,.25),q.uniform(1.1,1.5))];o.append(tube(P,[.055,.05,.038,.012],['#4a3a28','#3c3a22','#56452e'][i%3],8,mat='bark'))
        for k in range(9):
            t=q.uniform(.15,.95)*3;j=min(2,int(t));p=np.array(P[j])*(1-(t-j))+np.array(P[j+1])*(t-j);o.append(cone(.022,.16,'#b9a071',5,mat='bark').tr(p,(q.uniform(-110,110),q.uniform(-110,110),0)))
    for s in(1,-1):P=[(-.95,.05*s,.3+.2*s),(-.3,-.12*s,.75),(.3,.12*s,.55+.2*s),(.95,-.05*s,.35)];o.append(tube(P,[.045,.05,.05,.04],'#463723',8,mat='bark'))
    o.append(leaves([0,0,.7],(.9,.2,.45),60,.10,'#2f4a1c','#7f9a3a',5));return o
@bp
def bx_pod():
    o=[ell((.24,.24,.32),'#54662c',16,12,mat='skin').tr((0,0,.28)).noise(.03,5)]
    for i in range(6):a=i/6*6.283;o.append(tube([(.10*math.cos(a),.10*math.sin(a),.60),(.25*math.cos(a),.25*math.sin(a),.36),(.16*math.cos(a),.16*math.sin(a),.03)],[.012,.026,.014],'#36421c',6,mat='bark'));o.append(ell(.035,'#c6e84a',8,6,glow=True).tr((.225*math.cos(a+.5),.225*math.sin(a+.5),.30+.08*(i%2))))
    return o+[tube([(0,0,.58),(.03,.02,.70),(.10,.0,.78)],[.03,.02,.006],'#5b4733',7,mat='bark')]
@bp
def bx_bell():
    return [lathe([(.02,.62),(.10,.60),(.17,.52),(.20,.38),(.235,.18),(.30,.04),(.33,0),(.28,0),(.20,.18),(.17,.36),(.0,.50)],26,'#a8742e',cap=False,mat='metal'),lathe([(.05,.62),(.06,.68),(.03,.74),(.0,.74)],12,'#7a5524',mat='metal'),ell(.062,'#4a3320',10,8,mat='metal').tr((0,0,.03)),tube([(0,0,.48),(0,0,.05)],[.014,.018],'#4a3320',6,mat='metal')]+[lathe([(r,z-.008),(r+.012,z),(r,z+.008)],26,'#c9964a',cap=False,mat='metal') for r,z in((.243,.17),(.206,.36))]
@bp
def bx_snow():
    o=[ell(1.0,'#eef4f8',30,22,mat='plain').noise(.09,3).noise(.03,9)];q=R(5)
    for i in range(16):
        d=q.normal(size=3);d/=np.linalg.norm(d);o.append((rock(.16,'#5f6d78',1,.4,(1,1,.8),i) if i%3 else cone(.09,.42,'#a8e4ff',6,smooth=False,mat='ice')).tr(d*.90,(math.degrees(math.acos(d[2]))*(-1 if d[1]>0 else 1),0,0)))
    return [p.tr((0,0,1.0)) for p in o]
@bp
def bx_ice():
    q=R(2);o=[rock(.62,'#9fd4ea',2,.42,(1.1,.95,.95),3).tr((0,0,.55))]
    for i in range(9):d=q.normal(size=3);d/=np.linalg.norm(d);o.append(cone(q.uniform(.10,.18),q.uniform(.45,.8),['#a8e4ff','#d6f2ff'][i%2],5,smooth=False,mat='ice',glow=i%4==0).tr(np.array([0,0,.55])+d*.38,(math.degrees(math.acos(max(-1,min(1,d[2]))))*(-1 if d[1]>0 else 1),math.degrees(d[0])*.6,0)))
    return o
@bp
def bx_tent():
    n=16;P=[];r=[]
    for i in range(n):t=i/(n-1);P.append((.0+.55*math.sin(t*2.6)*t,-.35*math.sin(t*3.6)*t*1.6,-.6+4.6*t));r.append(.30*(1-t)**.8+.02)
    o=[tube(P,r,'#171a26',14,mat='chitin')];P=np.array(P)
    for i in range(1,n-2):
        for s in(-1,1):o.append(cone(.05+.06*(1-i/n),.30*(1-.5*i/n),'#2a2f42' if i%2 else '#38405a',6,smooth=False,mat='chitin').tr(P[i]+[s*r[i]*.8,.0,0],(0,s*62,0)))
        o.append(ell((.035,.03,.07),'#9fd8ff',8,6,glow=True).tr(P[i]+[0,-r[i]*.98,0]))
    for j in range(4):a=j/4*6.283;e=P[-1];o.append(tube([e,e+np.array([.18*math.cos(a),.18*math.sin(a),.10]),e+np.array([.26*math.cos(a),.26*math.sin(a),-.08])],[.035,.03,.004],'#cdbf9f',7,mat='bone'))
    return o
@bp
def bx_link():return [lathe([(.055,-.012),(.068,0),(.055,.012),(.042,0),(.055,-.012)],10,'#4a4038',cap=False,mat='rusty').tr((0,0,0),(90,0,0),(1,1,1.7)),lathe([(.055,-.012),(.068,0),(.055,.012),(.042,0),(.055,-.012)],10,'#5a4a3c',cap=False,mat='rusty').tr((0,0,0),(90,0,90),(1,1,1.7)).tr((0,0,.15))]
@bp
def bx_hook():return [tube([(0,0,0),(0,0,.45),(.0,-.12,.62),(0,-.30,.60),(0,-.36,.42),(0,-.28,.30)],[.05,.055,.06,.055,.04,.006],'#5a4a3c',9,mat='rusty'),tube([(0,0,.40),(0,.12,.60),(0,.30,.58),(0,.36,.40),(0,.28,.28)],[.05,.06,.055,.04,.006],'#5a4a3c',9,mat='rusty'),ell(.09,'#6b5a48',10,8,mat='rusty').tr((0,0,.45))]
@bp
def bx_sap():
    o=[tube([(0,0,-.2),(.03,.0,.35),(-.03,.02,.8),(.02,0,1.25)],[.09,.07,.055,.03],'#4b3a29',9,mat='bark')]
    for i in range(6):a=i/6*6.283;z=.7+.1*i;o.append(tube([(0,0,z),(.28*math.cos(a),.28*math.sin(a),z+.22)],[.025,.006],'#4b3a29',6,mat='bark'))
    return o+[leaves([0,0,1.25],(.42,.42,.32),130,.10,'#4f8a2a','#c6e84a',6),ell((.10,.10,.14),'#ff9a3a',12,9,glow=True).tr((0,-.06,.62))]
@bp
def bx_feath():   # маховое перо Неясыти: стержень как клинок, опахало с полосами
    o=[tube([(0,.55,0),(0,.0,.02),(0,-.62,0)],[.022,.018,.003],'#cdbf9c',7,mat='bone'),cone(.022,.20,'#c2a778',6,mat='bone').tr((0,-.60,0),(90,0,0))]
    V=[];F=[];C=[]
    for s_ in(-1,1):
        k0=len(V);n=22
        for i in range(n):
            t=i/(n-1);w=.17*math.sin(math.pi*min(1,t*.92+.06))**.6*(1. if s_>0 else .72)*(1+.06*(i%5==0));y=.42-.98*t;c=lin('#3a322a') if int(t*7)%2 else lin('#a89a80');V+=[(0,y,.012),(s_*w,y+.10,-.02)];C+=[c*.8,c*1.1]
        F+=[(k0+2*i,k0+2*i+1,k0+2*i+3,k0+2*i+2)[::s_] for i in range(n-1)]
    P=Part(np.array(V),F,'#fff',mat='cloth');P.c=np.array(C);return o+[P]
@bp
def bx_chafer():   # хрущ
    o=[ell((.10,.17,.09),'#6b4420',14,9,mat='chitin').tr((0,.05,0)),ell((.085,.07,.07),'#3a2414',12,8,mat='chitin').tr((0,-.13,.0)),ell((.05,.05,.045),'#241509',10,7,mat='chitin').tr((0,-.21,-.01))]
    for x in(-1,1):
        o+=[ell((.075,.17,.025),'#a06a30',12,7,mat='chitin').tr((0,.10,0)).tr((x*.12,.0,.10),(18,x*48,x*22)),ell((.018,.018,.02),'#ffb84a',6,5,glow=True).tr((x*.04,-.235,.01)),ell((.16,.075,.004),'#d8b878',12,6,mat='cloth').tr((x*.22,.04,.05),(0,-x*12,x*14))]
        for k in range(3):o.append(tube([(x*.07,-.10+.10*k,-.05),(x*.16,-.12+.12*k,-.04),(x*.19,-.10+.13*k,-.15)],[.012,.009,.003],'#3a2414',5,mat='chitin'))
        for k in range(4):o.append(tube([(x*.03,-.25,.02),(x*(.06+.02*k),-.31-.012*k,.05)],[.006,.004],'#a06a30',5,mat='chitin'))
    return o
if __name__=='__main__':
    for n in(A4 or B):reset();P=B[n]();to_mesh(P,n,True,16,.8);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
