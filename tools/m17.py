# вещи 1.7: python3 m17.py [имя ...]
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0]);A17=sys.argv[1:];sys.argv=sys.argv[:1]
from builds3 import *
from builds3 import slab,turned,rod
B={}
def bp(f):B[f.__name__]=f;return f
R=lambda s:np.random.default_rng(s)
def strip(C,W,th,c,mat,edge='#c9d4da',ew=.28):
    """клинок по средней линии C, ширина W[i] (вектор к лезвию), толщина th: обух, плоскость, светлая заточка"""
    V=[];F=[];E=[];n=len(C)
    for p,w in zip(C,W):
        t=np.cross(np.array(w)/max(1e-6,np.linalg.norm(w)),[0,1,0.]);t=t/max(1e-6,np.linalg.norm(t))*th
        V+=[p-w*.5+t,p-w*.5-t,p+w*(.5-ew)+t*.8,p+w*(.5-ew)-t*.8,p+w*.5]
    for i in range(n-1):
        a=i*5;b=a+5;F+=[(a,b,b+1,a+1),(a,a+2,b+2,b),(a+1,b+1,b+3,a+3)];E+=[(a+2,a+4,b+4,b+2),(a+3,b+3,b+4,a+4)]
    F+=[(0,1,3,2),(2,3,4)];k=(n-1)*5;F+=[(k,k+2,k+3,k+1),(k+2,k+4,k+3)]
    return [Part([tuple(v) for v in V],F,c,mat=mat),Part([tuple(v) for v in V],E,edge,mat='polish')]
@bp
def w_scythe():
    o=[tube([(0,.0,-.34),(0,.012,.0),(0,.0,.42),(0,-.02,.90),(0,.0,1.22)],[.017,.020,.020,.019,.017],'#7a5c3e',10,mat='planks')]
    for z,s in((.40,1),):o+=[tube([(0,-.02,z),(0,-.09,z+.01),(0,-.115,z+.06),(0,-.115,z+.15)],[.014,.013,.015,.013],'#866747',8,mat='planks'),hoop(.019,z-.02,.04,IR,14,.004)]
    w=np.array([-.65,0,-.76]);n=13;C=[];W=[]
    for i in range(n):
        t=i/(n-1);C.append(np.array([0,.03-.80*t,1.20])+w*(.05+.15*t*t));W.append(w*(.085*(1-t)**.55*(1-.25*(1-t))+.006))
    o+=strip(C,W,.0045,'#6f7a82','metal')
    # обух-ребро, пятка и кольцо с клином
    o+=[tube([tuple(c-q*.5) for c,q in zip(C,W)],[.0065*(1-.6*i/n) for i in range(n)],'#59636b',6,mat='metal'),tube([(0,.045,1.09),(0,.035,1.17),tuple(C[1]-W[1]*.4)],[.008,.010,.008],IR,7,mat='metal'),hoop(.0175,1.10,.03,IR,14,.006),hoop(.0175,1.15,.03,IR,14,.006)]
    return o+[tube([(0,0,z),(0,0,z+.012)],[.0215,.0215],'#5a4028',10,mat='leather') for z in(-.10,-.08,-.06,-.04,-.02,0,.02,.04,.06,.08)]
@bp
def w_reson():
    """звуковая пушка: дерево, бронза, три поющие трубы и раструб"""
    BR='#b5803f';D='#4b555b'
    o=[box((.055,.115,.30),'#6b4a30',.02,mat='planks').tr((0,.012,-.20),(5,0,0)),box((.062,.135,.03),IR,.008,mat='metal').tr((0,.026,-.355),(5,0,0)),tube([(0,0,-.06),(0,-.01,.05)],[.022,.024],'#5a4028',10,mat='leather')]
    o+=[box((.095,.120,.24),D,.022,mat='metal').tr((0,.0,.18)),box((.103,.05,.20),BR,.012,mat='metal').tr((0,.045,.18)),lathe([(.0,.29),(.052,.295),(.058,.33),(.046,.36)],18,BR,cap=False,mat='metal')]
    # окно батареи: столбик света сбоку, снизу съёмная коробка
    o+=[box((.052,.085,.12),'#2f353a',.012,mat='metal').tr((0,-.085,.17),(-8,0,0)),box((.056,.02,.10),BR,.004,mat='metal').tr((0,-.130,.176),(-8,0,0))]
    for s in(-1,1):o+=[box((.008,.016,.026),'#6ff0e0',.002,glow=True).tr((s*.049,-.012,.11+.036*i)) for i in range(4)]+[box((.010,.032,.158),'#23282c',.003,mat='metal').tr((s*.0465,-.012,.164))]
    # три трубы разной длины вокруг сердечника
    o+=[tube([(0,0,.33),(0,0,.62)],[.020,.020],'#2f353a',12,mat='metal')]
    for i,L in enumerate((.70,.64,.58)):
        a=math.radians(90+120*i);x,y=.040*math.cos(a),.040*math.sin(a);o+=[lathe([(.0,.33),(.0165,.335),(.0165,L),(.0205,L+.012),(.0135,L+.014),(.0,L-.03)],14,['#c08a44','#b07a3a','#a8742e'][i],cap=False,mat='metal').tr((x,y,0))]
    o+=[hoop(.060,z,.022,D,22,.006) for z in(.385,.52)]
    # раструб с кольцами-мембранами
    o+=[lathe([(.034,.60),(.050,.66),(.066,.72),(.094,.78),(.140,.83),(.176,.85),(.182,.856),(.176,.862),(.136,.842),(.088,.79),(.058,.72),(.0,.70)],30,BR,cap=False,mat='metal'),lathe([(.112,.812),(.118,.818),(.112,.826),(.106,.818),(.112,.812)],28,'#8af4e6',cap=False,glow=True),lathe([(.066,.755),(.071,.761),(.066,.768),(.060,.761),(.066,.755)],24,'#6ff0e0',cap=False,glow=True),ell(.026,'#bafff4',12,8,glow=True).tr((0,0,.735))]
    o+=[tube([(.050*math.cos(a),.050*math.sin(a),.66),(.108*math.cos(a),.108*math.sin(a),.80)],[.004,.004],D,5,mat='metal') for a in np.arange(6)*math.pi/3]
    # прицельная вилка-камертон сверху, ручка под левую ладонь, витой провод
    o+=[tube([(0,.07,.23),(0,.10,.245)],[.007,.007],IR,7,mat='metal')]+[tube([(s*.004,.10,.245),(s*.018,.108,.262),(s*.018,.112,.35)],[.0055,.0055,.005],'#c9d4da',7,mat='polish') for s in(-1,1)]
    o+=[tube([(0,-.055,.35),(0,-.068,.42),(0,-.055,.50)],[.018,.024,.018],'#6b4a30',10,mat='planks')]
    P=[(.03+.012*math.cos(i*1.3),-.085+.004*i+.012*math.sin(i*1.3),.24+.018*i) for i in range(9)];return o+[tube(P,[.004]*9,'#1c1f22',5,mat='plain')]
# ---- лестница: марш без перил, перила отдельно, чтобы у широкой лестницы они не стояли посередине
@bp
def b_stairs():
    n=6;o=[]
    for i in range(n):y=.92-i*(1.84/(n-1));z=1.2*(i+1)/n;o+=[board((1.98,.40,.065),None,.014,mat='planks-').tr((0,y-.02,z-.03)),board((1.90,.03,1.2/n+.02),DK,.008).tr((0,y+.17,z-.12))]
    return o+[beam((s*.88,1.12,-.35),(s*.88,-.98,1.12),.13) for s in(-1,0,1)]
@bp
def b_stairrail():   # перила с одной стороны, x=+.93
    return [beam((.92,1.02,.78),(.92,-1.02,2.09),.075,LT)]+[turned(z-.02,z+.80,.035,LT,.92,y) for y,z in((.95,.10),(.32,.52),(-.32,.92),(-.92,1.26))]
@bp
def b_post():return [box((.15,.15,1.0),POST,.02).tr((0,0,-.5))]
@bp
def b_brace():return [beam((-.86,0,-.75),(.86,0,-.12),.07,DK),beam((.86,0,-.75),(-.86,0,-.12),.07,DK)]
# ---- шкуры
def hide(L,W,c0,c1,c2,seed=1,legs=1.,neck=1.,th=.022):
    """выделанная шкура: неровный край, лапы, тёмный хребет, густая кромка меха. Сетка частая, чтобы лечь на любую землю"""
    q=R(seed);na=72;nr=11;ph=q.uniform(0,6,4);V=[(0,0,th)];C=[];k0,k1,k2=lin(c0),lin(c1),lin(c2);F_=[]
    def rad(a):
        b=1/math.sqrt((math.cos(a)/(W*.40))**2+(math.sin(a)/(L*.40))**2);d=lambda x,w:math.exp(-(math.atan2(math.sin(a-x),math.cos(a-x))/w)**2)
        for x,s in((-.88,1),(-math.pi+.88,1),(.98,1.06),(math.pi-.98,1.06)):b+=legs*.30*W*s*d(x,.17)
        b+=neck*.17*L*d(-math.pi/2,.22)+.10*L*d(math.pi/2,.07);return b*(1+.035*math.sin(5*a+ph[0])+.03*math.sin(9*a+ph[1])+.015*math.sin(21*a+ph[2]))
    RA=[rad(i/na*2*math.pi) for i in range(na)];C.append(k0)
    for j in range(1,nr+1):
        t=j/nr
        for i in range(na):
            a=i/na*2*math.pi;r=RA[i]*t;x,y=r*math.cos(a),r*math.sin(a);n=noise.noise(Vector((x*4+ph[0],y*4,ph[1])));z=th*(1-t**6)+.008*n+.010*math.exp(-(x/(.10*W))**2)*(1-t);V.append((x,y,max(.004,z)))
            sp=math.exp(-(x/(.13*W))**2)*(1-.5*t);e=np.clip((t-.72)/.28,0,1);g=np.clip(.5+.9*n,0,1);C.append((k0*sp+(k1*(1-g*.35)+k0*g*.35)*(1-sp))*(1-e*.75)+k2*e*.75)
    for i in range(na):F_.append((0,1+i,1+(i+1)%na))
    for j in range(nr-1):
        for i in range(na):a=1+j*na+i;b=1+j*na+(i+1)%na;F_.append((a,a+na,b+na,b))
    P=Part(V,F_,'#fff',mat='fur');P.c=np.array(C);o=[P];v=[];f=[];c=[];nn=[]
    for i in range(na*5):   # бахрома меха по краю
        a=(i+q.uniform(-.4,.4))/(na*5)*2*math.pi;j=int(a/(2*math.pi)*na)%na;fr=a/(2*math.pi)*na-int(a/(2*math.pi)*na);r=(RA[j]*(1-fr)+RA[(j+1)%na]*fr)*q.uniform(.90,.99);d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);b=d*r;l=q.uniform(.035,.075);w=q.uniform(.007,.014);sk=s*q.uniform(-.4,.4)*l;k=len(v)
        v+=[b-s*w+[0,0,.010],b+s*w+[0,0,.010],b+d*l+sk+[0,0,.003],b+d*l*.5+sk*.4+[0,0,.022]];f+=[(k,k+3,k+2),(k+1,k+2,k+3),(k,k+1,k+3)];h=q.uniform(.75,1.2);c+=[k2*h]*4;nn+=[(0,0,1)]*4
    P=Part([tuple(x) for x in v],f,'#fff',mat='fur',n=np.array(nn,float));P.c=np.array(c);return o+[P]
@bp
def b_rug():return hide(2.05,1.55,'#4a3220','#8a6440','#c2a072',3)
@bp
def b_bearrug():
    o=hide(2.5,2.0,'#2e1f16','#5a3d2a','#7a5a40',8,1.15,.6,.034);H=[ell((.185,.21,.115),'#4a3324',18,12,mat='fur').tr((0,-1.16,.10)).noise(.02,7),ell((.092,.125,.066),'#6d5138',14,9,mat='fur').tr((0,-1.35,.085)),ell((.036,.026,.024),'#17120f',10,7,mat='gloss').tr((0,-1.465,.105))]
    for s in(-1,1):H+=[ell((.052,.028,.052),'#3a281c',10,7,mat='fur').tr((s*.135,-1.05,.185),(0,s*18,0)),ell((.030,.014,.030),'#6d5138',8,6,mat='fur').tr((s*.135,-1.072,.187),(0,s*18,0)),ell((.018,.012,.010),'#0d0a08',8,6,mat='gloss').tr((s*.075,-1.292,.142)),tube([(s*.035,-1.43,.05),(s*.037,-1.445,.02)],[.008,.002],'#e6dcc4',6,mat='bone')]
    for sx,sy in((-1,-1),(1,-1),(-1,1),(1,1)):   # когти
        a=math.atan2(sy*.98,sx*.80)
        for k in(-2,-1,0,1,2):d=a+k*.055;r=1.18 if sy<0 else 1.20;H.append(tube([(r*math.cos(d)*.86,r*math.sin(d),.022),((r+.05)*math.cos(d)*.86,(r+.05)*math.sin(d),.028),((r+.085)*math.cos(d)*.86,(r+.085)*math.sin(d),.006)],[.011,.008,.002],'#2a231d',6,mat='bone'))
    return o+H
# ---- лодки: набор внахлёст из досок, шпангоуты, банки, уключины
def hullf(L,W,Hm,Hb,Ks):
    def f(u,s,off=0.):   # u -1..1 вдоль (минус нос), s 0..1 от киля к борту
        e=abs(u);w=W/2*max(0,1-e**(2.4 if u<0 else 2.8))**.72;z0=Ks*e**3.2;z1=Hm+(Hb if u<0 else Hb*.72)*e**2.4;x=(w+off)*math.sin(min(1,s*1.04)*math.pi/2)**.80;return np.array([x,u*L/2*(1+.05*s*e**4),z0+(z1-z0)*(1-math.cos(s*math.pi/2))**.92+off*.0])
    return f
def boat_(L,W,Hm,Hb,Ks,ns,seats,seed=1,chest=None):
    q=R(seed);f=hullf(L,W,Hm,Hb,Ks);o=[];U_=np.linspace(-.985,.985,31)
    for sd in(-1,1):
        for j in range(ns):
            a=j/ns;b=(j+1.12)/ns;c=['#7d6040','#6d5137','#866747','#735539','#6b4f33'][(j+(sd>0)*2)%5];V=[];F_=[]
            for u in U_:
                p=f(u,a,.0);r=f(u,min(1,b),.020)
                for v,in_ in((p,0),(r,0),(r,.026),(p,.026)):x=v.copy();x[0]=max(0,x[0]-in_);V.append((sd*x[0],x[1],x[2]+(.0 if not in_ else .006)))
            for i in range(len(U_)-1):
                k=i*4
                for A_,B_ in((0,1),(1,2),(2,3),(3,0)):F_.append((k+A_,k+B_,k+4+B_,k+4+A_) if sd>0 else (k+A_,k+4+A_,k+4+B_,k+B_))
            o.append(Part(V,F_,c,mat='planks>'))
        o.append(tube([tuple(f(u,1.,.012)*[sd,1,1]+[0,0,.012]) for u in U_],[.034]*len(U_),'#5a4330',8,mat='planks>'))
        for i in range(int(L*5)):
            u=-.85+1.7*i/(int(L*5)-1)
            for j in range(1,ns):p=f(u,(j+.05)/ns,.026);o.append(ell((.010,.010,.010),'#8a8f94',6,4,mat='metal').tr((sd*p[0],p[1],p[2])))
    # киль и штевни: нос поднят и закручен
    kl=[tuple(f(u,0)+[0,0,-.03]) for u in np.linspace(-1,1,17)];bz=f(-1,1)[2];sz=f(1,1)[2];yb=-L/2
    o+=[tube(kl,[.042]*17,'#4a3728',8,mat='planks>'),tube([(0,yb+.03,Ks-.02),(0,yb-.07,Ks+(bz-Ks)*.5),(0,yb-.13,bz+.04),(0,yb-.13,bz+.20),(0,yb-.05,bz+.33),(0,yb+.05,bz+.34),(0,yb+.09,bz+.25),(0,yb+.04,bz+.20)],[.055,.055,.052,.046,.040,.034,.028,.018],'#4a3728',10,mat='planks'),tube([(0,-yb-.03,Ks*.9-.02),(0,-yb+.06,sz*.5+.06),(0,-yb+.09,sz+.10)],[.055,.052,.036],'#4a3728',10,mat='planks')]
    for u in np.arange(-.72,.73,.72/(1.5*L)*1.0):   # шпангоуты
        P=[]
        for sd in(1,-1):
            S=np.linspace(1,0,8) if sd>0 else np.linspace(0,1,8)[1:]
            for s in S:p=f(u,s*.97);p[0]=max(0,p[0]-.035);P.append((sd*p[0],p[1],p[2]+.016))
        o.append(tube(P,[.020]*len(P),'#5d452d',6,mat='planks'))
    zf=.10;n=max(3,int(W/.26))
    for i in range(n):   # настил
        x=(i-(n-1)/2)*.21;ub=[u for u in np.linspace(0,.9,60) if min(f(-u,.40)[0],f(u,.40)[0])>abs(x)+.115 and f(u,.0)[2]<zf-.01];y0=(ub[-1] if ub else .2)*L/2;o.append(board((.195,2*y0,.022),None,.006,mat='planks>').tr((x,0,zf)))
    for y in seats:
        u=y/(L/2);w=f(u,.80)[0]*2-.05;o+=[board((w,.27,.045),None,.012,mat='planks-').tr((0,y,.45)),box((.06,.07,.32),POST,.01).tr((0,y,.27))]
    return o,f
def locks(f,L,y,o):   # уключины
    p=f(y/(L/2),1.)
    for s in(-1,1):o+=[box((.07,.20,.05),'#4a3728',.012,mat='planks').tr((s*p[0],y,p[2]+.045))]+[tube([(s*p[0],y+d,p[2]+.06),(s*(p[0]+.004),y+d*1.25,p[2]+.17)],[.016,.012],'#5a4330',7,mat='planks') for d in(-.055,.055)]
    return p
@bp
def boat():
    o,f=boat_(4.1,1.42,.50,.42,.16,6,(-.95,.15),1);p=locks(f,4.1,.47,o);print('уключина 2:',p);l=f(-.62,1.)
    return o+[tube([(.10*math.cos(a)*(1-.02*i),-1.42+.10*math.sin(a),.14+.010*i) for i,a in enumerate(np.linspace(0,22,46))],[.013]*46,'#b59a6a',5)]
@bp
def boat4():
    o,f=boat_(6.6,1.98,.58,.60,.20,8,(-2.02,-1.12,.30),4);p=locks(f,6.6,.62,o);print('уключина 4:',p)
    for i in range(6):   # щиты по борту
        for s in(-1,1):
            y=-2.0+.62*i if i<3 else 1.15+.55*(i-3);u=y/3.3;q_=f(u,.90,.045);cs=['#7a2e2a','#c9a85a','#2e4a5a'][(i+(s>0))%3];o+=[p_.tr((0,0,0),(0,90*s,0)).tr((s*(q_[0]+.02),y,q_[2]-.02)) for p_ in(lathe([(.0,.0),(.20,.0),(.205,.022),(.12,.040),(.0,.050)],20,cs,mat='planks'),hoop(.195,.004,.022,IR,20,.010),lathe([(.0,.046),(.045,.050),(.030,.075),(.0,.085)],12,'#8a8f94',mat='metal'))]
    bz=f(-1,1)[2];o+=[tube([(0,-3.30,bz+.42),(0,-3.12,bz+.52),(0,-2.98,bz+.44)],[.012]*3,IR,6,mat='metal'),lathe([(.05,0),(.085,.03),(.085,.15),(.05,.18)],9,'#4b4038',mat='metal').tr((0,-2.98,bz+.24)),ell(.045,'#ffcf7a',8,6,glow=True).tr((0,-2.98,bz+.33))]
    return o+[tube([(.13*math.cos(a)*(1-.015*i),2.55+.13*math.sin(a),.16+.009*i) for i,a in enumerate(np.linspace(0,26,56))],[.016]*56,'#b59a6a',5)]
@bp
def oar():   # рукоять в начале координат, лопасть вдоль -z
    return [tube([(0,0,.10),(0,0,-.10)],[.017,.019],'#5a4028',9,mat='leather'),tube([(0,0,-.10),(0,0,-1.2),(0,0,-1.75)],[.023,.025,.020],'#8a6a48',9,mat='planks'),tube([(0,0,-.50),(0,0,-.66)],[.030,.030],'#4a3423',9,mat='leather'),lathe([(.0,0),(.020,.03),(.075,.20),(.088,.44),(.070,.56),(.0,.58)],14,'#7a5c3e',mat='planks').tr((0,0,0),(180,0,0),(1,.20,1)).tr((0,0,-1.68))]
# ---- лагерь: плитка-сортировщик и верстак по ступеням
@bp
def b_sorter():
    o=[box((1.5,1.5,.07),'#5d452d',.02,mat='planks').tr((0,0,.03)),box((1.30,1.30,.03),'#7a6142',.008,mat='planks-').tr((0,0,.075))]+[box((1.5,.12,.05),'#6f7a82',.012,mat='metal').tr((0,s*.69,.085)) for s in(-1,1)]+[box((.12,1.5,.05),'#6f7a82',.012,mat='metal').tr((s*.69,0,.085)) for s in(-1,1)]
    for k in range(4):   # четыре стрелки расходятся к краям
        a=k*90
        for i,(r,w) in enumerate(((.26,.15),(.42,.11))):o+=[box((w,.035,.02),'#c08a44',.004,mat='metal').tr((s*w*.32,0,0),(0,0,-s*40)).tr((0,-r,.098)).tr((0,0,0),(0,0,a)) for s in(-1,1)]
    return o+[lathe([(.0,.09),(.13,.09),(.12,.115),(.0,.125)],20,'#b5803f',cap=False,mat='metal'),ell((.05,.05,.02),'#6ff0e0',12,8,glow=True).tr((0,0,.125))]+[nail(x,y,.115,.02) for x in(-.69,.69) for y in(-.69,.69)]
def bench0(top=None,leg=POST,metal=IR):
    o=[board((1.9,.168,.09),top,.014,mat='planks-').tr((0,-.34+.17*i,.84)) for i in range(5)]+[box((.13,.13,.82),leg,.016).tr((x,y,.40)) for x in(-.78,.78) for y in(-.30,.30)]+[box((1.52,.08,.11),leg,.012).tr((0,y,.24)) for y in(-.28,.28)]+[board((1.50,.13,.03),None,.006,mat='planks-').tr((0,-.24+.14*i,.31)) for i in range(4)]
    return o+[box((.28,.20,.12),'#c9a878',.02).tr((-.42,.12,.95),(0,0,20)),cyl(.022,.36,9,'#7a5c3e').tr((.10,-.10,.905),(0,90,30)),box((.13,.08,.08),'#777d82',.014,mat='metal').tr((.12,-.09,.925),(0,0,30)),box((.42,.012,.10),'#9aa0a4',.002,mat='polish').tr((.42,.12,.90),(86,0,10)),box((.11,.030,.05),'#7a5c3e',.01).tr((.66,.10,.905),(0,0,10))]
def back(h=1.0,c=None):   # задняя стойка с инструментом
    o=[box((.10,.10,h+.9),POST,.014).tr((x,.42,(h+.9)/2)) for x in(-.86,.86)]+[board((1.70,.03,.15),c,.008,mat='planks-').tr((0,.43,1.02+.16*i)) for i in range(int(h/.16)-1)]
    def hang(p,x,z):return [q.tr((x,.38,z)) for q in p]
    return o+hang([cyl(.016,.30,8,'#7a5c3e'),box((.15,.05,.055),'#8f99a3',.01,mat='metal').tr((0,0,.02))],-.62,1.18)+hang([box((.34,.008,.09),'#9aa0a4',.002,mat='polish'),box((.10,.025,.07),'#7a5c3e',.01).tr((.20,0,0))],-.20,1.38)+hang([tube([(0,0,0),(0,0,.26)],[.012,.012],'#8f99a3',7,mat='metal'),tube([(.05,0,0),(.03,0,.14),(0,0,.26)],[.012]*3,'#8f99a3',7,mat='metal')],.30,1.16)+[tube([(x,.41,z),(x,.37,z)],[.008,.008],IR,6,mat='metal') for x,z in((-.62,1.46),(-.20,1.42),(.30,1.44),(.62,1.44))]
def vise(c='#b98a3a'):return [box((.16,.14,.10),c,.014,mat='metal').tr((-.80,-.36,.93)),box((.16,.05,.16),c,.012,mat='metal').tr((-.80,-.46,.92)),tube([(-.80,-.36,.90),(-.80,-.60,.90)],[.014,.014],'#8f99a3',8,mat='metal'),tube([(-.87,-.585,.90),(-.73,-.585,.90)],[.009,.009],'#8f99a3',7,mat='metal')]
def bands(c):return [box((.15,.15,.05),c,.008,mat='metal').tr((x,y,z)) for x in(-.78,.78) for y in(-.30,.30) for z in(.08,.66)]+[box((1.93,.04,.10),c,.008,mat='metal').tr((0,-.435,.84))]
@bp
def b_workbench():return bench0()
@bp
def b_workbench2():return bench0()+bands('#b98a3a')+back(.68)+vise()
@bp
def b_workbench3():return bench0('#5d452d')+bands('#5f6b75')+back(1.0)+vise('#5f6b75')+[box((.34,.15,.12),'#3d4246',.02,mat='metal').tr((.62,-.22,.95)),cone(.055,.16,'#3d4246',10,mat='metal').tr((.80,-.22,.965),(0,90,0)),box((.20,.12,.08),'#33383c',.01,mat='metal').tr((.62,-.22,.88))]+[box((1.86,.34,.04),'#6d5137',.01).tr((0,.36,1.98),(-12,0,0))]+[board((1.9,.13,.03),'#5a4330',.006,mat='planks-').tr((0,.18+.12*i,2.04-.026*i),(-12,0,0)) for i in range(4)]
@bp
def b_workbench4():
    o=B['b_workbench3']();o+=[tube([(-.86,.38,1.86),(-.86,.10,1.90),(-.86,-.02,1.84)],[.014]*3,'#cfe6ff',7,mat='polish'),lathe([(.05,0),(.085,.03),(.085,.15),(.05,.18)],9,'#4b5058',mat='metal').tr((-.86,-.02,1.62)),ell((.05,.05,.06),'#8ae0ff',10,8,glow=True).tr((-.86,-.02,1.71))]+[box((1.96,.03,.035),'#cfe6ff',.004,mat='polish').tr((0,-.462,.88))]
    return o+[cone(r,h,'#8ae0ff',6,smooth=False,glow=True).tr((x,.30,.88),(rx,ry,0)) for x,r,h,rx,ry in((.30,.035,.17,0,8),(.37,.045,.25,-6,-4),(.44,.030,.15,5,14))]
@bp
def b_workbench5():
    o=B['b_workbench4']();q=R(5)
    for s in(-1,1):o+=[tube([(s*.10,.36,2.10),(s*.26,.34,2.30),(s*.36,.32,2.55),(s*.30,.28,2.78)],[.040,.034,.026,.006],'#d8cfb4',9,mat='bone'),tube([(s*.29,.33,2.36),(s*.46,.24,2.48),(s*.52,.18,2.62)],[.024,.018,.004],'#d8cfb4',8,mat='bone')]
    o+=[ell((.12,.10,.13),'#cbbf9f',14,10,mat='bone').tr((0,.33,2.12)),lathe([(.02,.30),(.05,.29),(.09,.25),(.11,.18),(.13,.06),(.17,.0),(.145,.0),(.10,.16),(.0,.26)],22,'#b5803f',cap=False,mat='metal').tr((.86,.02,1.50)),tube([(.86,.38,1.86),(.86,.10,1.92),(.86,.02,1.80)],[.014]*3,'#b5803f',7,mat='metal')]
    return o+[box((.10,.012,.10),'#6ff0e0',.002,glow=True).tr((x,-.480,.84),(0,45,0)) for x in(-.5,0,.5)]
# трофеи стражей: знак на резной дощечке, у каждого свой
def tro_(c,gl,sh):
    o=[lathe([(.0,0),(.20,0),(.215,.02),(.19,.05),(.0,.055)],8,'#5d452d',smooth=False,mat='planks'),lathe([(.155,.050),(.165,.058),(.155,.066),(.145,.058),(.155,.050)],28,c,cap=False,mat='metal')]
    if sh==0:o+=[tube([(s*.03,0,.06),(s*.10,.0,.16),(s*.15,-.02,.29),(s*.09,-.03,.40)],[.030,.026,.018,.004],'#d8cfb4',9,mat='bone') for s in(-1,1)]+[ell((.05,.05,.06),gl,12,9,glow=True).tr((0,0,.14))]
    if sh==1:o+=[tube([(.06*math.cos(a),.06*math.sin(a),.05),(.11*math.cos(a+.5),.11*math.sin(a+.5),.17),(.03*math.cos(a+1.1),.03*math.sin(a+1.1),.32)],[.022,.018,.006],'#4b3a29',8,mat='bark') for a in np.arange(5)*1.2566]+[ell((.045,.045,.06),gl,12,9,glow=True).tr((0,0,.17))]
    if sh==2:o+=[lathe([(.02,.34),(.06,.33),(.09,.27),(.11,.17),(.15,.09),(.12,.09),(.08,.18),(.0,.29)],24,'#b5803f',cap=False,mat='metal'),ell((.03,.03,.035),gl,10,8,glow=True).tr((0,0,.10)),tube([(.05*math.cos(a),0,.36+.05*math.sin(a)) for a in np.linspace(0,6.28,14)],[.011]*14,IR,7,mat='rusty')]
    if sh==3:o+=[cone(r,h,'#8ae0ff',6,smooth=False,glow=i==0,mat='ice').tr((x,y,.05),(rx,ry,0)) for i,(x,y,r,h,rx,ry) in enumerate(((0,0,.055,.36,0,0),(.07,.02,.036,.22,0,22),(-.06,.03,.040,.25,-10,-20),(.0,-.07,.030,.18,22,0)))]+[tube([(.10*math.cos(a),.10*math.sin(a),.07),(.13*math.cos(a),.13*math.sin(a),.20),(.05*math.cos(a),.05*math.sin(a),.27)],[.012,.010,.005],'#4b555b',7,mat='metal') for a in(.6,2.7,4.8)]
    return o
@bp
def i_tro1():   # раструб рога-трубы и осколок панциря
    o=tro_('#b98a3a','#ffd27a',9);o+=[lathe([(.018,.05),(.022,.12),(.030,.20),(.050,.27),(.095,.33),(.110,.345),(.104,.352),(.060,.29),(.030,.22)],22,'#c9ae7a',cap=False,mat='bone').tr((0,0,0),(10,0,0)),ell((.045,.045,.02),'#ffb84a',12,7,glow=True).tr((0,-.045,.285)),lathe([(.030,.20),(.036,.205),(.030,.21)],16,'#a87838',cap=False,mat='metal').tr((0,0,0),(10,0,0))]
    return o+[ell((.09,.05,.13),'#33422f',14,9,mat='chitin').tr((s*.10,.02,.13),(0,s*24,0)) for s in(-1,1)]
@bp
def i_tro2():   # перья совы веером и два янтарных глаза
    o=tro_('#b98a3a','#ffb060',9)
    for i in range(5):
        a=(i-2)*20;o+=[tube([(0,0,.05),(0,0,.40-.03*abs(i-2))],[.008,.003],'#cdbf9c',6,mat='bone').tr((0,.02,0),(0,a,0)),ell((.045,.006,.13),['#4a4038','#8d8068'][i%2],12,9,mat='cloth').tr((0,0,.27-.02*abs(i-2))).tr((0,.02,0),(0,a,0))]
    return o+[lathe([(.0,.0),(.040,.0),(.046,.012),(.034,.02),(.0,.016)],18,'#17120f',mat='gloss').tr((0,0,0),(90,0,0)).tr((s*.055,-.05,.14)) for s in(-1,1)]+[ell((.024,.012,.024),'#ff9a3a',12,8,glow=True).tr((s*.055,-.075,.14)) for s in(-1,1)]
@bp
def i_tro3():return tro_('#8a8f94','#b6ff7a',2)
@bp
def i_tro4():return tro_('#cfe6ff','#8ae0ff',3)
def fork_(c,mt,gl,k):   # камертон: две ветви, ножка и своя подвеска
    H=.34;o=[tube([(-.075,0,H),(-.078,0,.20),(-.060,0,.125),(0,0,.10),(.060,0,.125),(.078,0,.20),(.075,0,H)],[.019,.020,.022,.024,.022,.020,.019],c,10,mat=mt),tube([(0,0,.10),(0,0,.05),(0,0,-.06)],[.022,.018,.020],c,10,mat=mt),ell((.026,.026,.026),gl,12,9,glow=True).tr((0,0,-.08))]
    o+=[lathe([(.022,z),(.028,z+.006),(.022,z+.012)],14,'#6b5a42',cap=False,mat='bark') for z in(.0,.02,.04)]
    if k==0:o+=[tube([(.02,-.02,.03),(.06,-.03,-.02),(.05,-.03,-.10)],[.005,.004,.003],'#7a9a4a',5,mat='leaf'),ell((.014,.014,.014),'#c23a3a',8,6).tr((.05,-.03,-.11))]
    if k==1:o+=[ell((.03,.022,.035),'#c07a2a',10,8,mat='gloss').tr((-.075,0,H-.05)),ell((.025,.02,.03),'#c07a2a',10,8,mat='gloss').tr((.02,-.01,.10))]
    if k==2:o+=[tube([(x,0,z+.0) for x,z in((-.075,.30),(-.03,.27),(.03,.27),(.075,.30))],[.008]*4,'#6b7a4a',5,mat='bark'),ell((.018,.018,.022),'#b6ff7a',9,7,glow=True).tr((0,0,.235))]
    if k==3:o+=[cone(.020,.09,'#8ae0ff',6,smooth=False,glow=True,mat='ice').tr((x,0,H-.01)) for x in(-.075,.075)]
    if k==4:o+=[cone(.016,.07,'#d8f2ff',6,smooth=False,mat='ice').tr((x,.0,z),(0,a,0)) for x,z,a in((-.09,.22,-50),(.09,.26,50),(.09,.18,60),(-.09,.29,-40))]
    if k==5:o+=[lathe([(.030,z),(.036,z+.008),(.030,z+.016)],16,q,cap=False,mat='metal').tr((x,0,0)) for x,z,q in((-.077,.20,'#c9ae7a'),(.077,.20,'#ff9a3a'),(-.076,.26,'#b6ff7a'),(.076,.26,'#8ae0ff'),(0,.045,'#d8f2ff'))]
    return o
for _i,_a in enumerate((('#d8cfb4','bone','#ffd27a'),('#7a5a34','bark','#ffb060'),('#5a5f63','rusty','#b6ff7a'),('#4b555b','metal','#6ff0e0'),('#a9d8f0','ice','#a8e4ff'),('#c79a45','metal','#ffe2a0'))):B['i_fork%d'%(_i+1)]=(lambda a=_a,i=_i:fork_(*a,i))
if __name__=='__main__':
    for n in(A17 or B):reset();P=B[n]();to_mesh(P,n,True,16,.8);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
