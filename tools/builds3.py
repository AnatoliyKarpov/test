# Постройки 1.6: дом, мебель, двор, скот. python3 builds3.py [имя ...]. Перёд: -y
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0]);A3=sys.argv[1:];sys.argv=sys.argv[:1]
import builds2
from builds2 import *
B={}
def bp(f):B[f.__name__]=f;return f
RED,BLU,OCH,CRM='#7a2e2a','#2e4a5a','#c9a85a','#d8cfa8';ST=['#7d7f7c','#6f7271','#8a8b86','#757876','#666a68'];MOS='#5f7440'
R=lambda s:np.random.default_rng(s)
def rod(a,b,r=.02,c=LT,n=8,m='planks'):return tube([a,b],[r,r],c,n,mat=m)
def turned(z0,z1,r=.035,c=LT,x=0,y=0):h=z1-z0;return lathe([(r*.7,z0),(r*1.1,z0+h*.08),(r*.6,z0+h*.16),(r*1.15,z0+h*.42),(r*.65,z0+h*.60),(r*.95,z0+h*.80),(r*.6,z0+h*.92),(r*1.1,z1)],10,c,mat='planks').tr((x,y,0))
def slab(w,d,t,z,c=None,n=4):o=[];k=d/n;return [board((w,k-.006,t),None if c is None else c,.012,mat='planks-').tr((0,-d/2+k*(i+.5),z)) for i in range(n)]
def flame_(x,y,z,s=1.):return [ell((.022*s,.022*s,.045*s),'#ffb84a',8,6,glow=True).tr((x,y,z))]
def candle(x,y,z,h=.12):return [cyl(.022,h,9,'#e9dfc4').tr((x,y,z))]+flame_(x,y,z+h+.03,.8)
def cloth_(w,h,c,y=0,waves=3,amp=.03,z=0,bot=0.):
    n=18;m=8;V=[];F=[]
    for j in range(m+1):
        for i in range(n+1):u=i/n;v=j/m;V.append((-w/2+w*u,y+amp*math.sin(u*math.pi*2*waves)*(.35+.65*v),z-h*v-bot*(1-abs(2*u-1))*(v>.99)))
    for j in range(m):
        for i in range(n):a=j*(n+1)+i;F+=[(a,a+1,a+n+2,a+n+1),(a+n+1,a+n+2,a+1,a)]
    return Part(V,F,c,mat='linen')
def stones(w,h,d=.34,s=1,z0=-.9,c=ST,holes=()):
    q=R(s);o=[];z=z0
    while z<h-.06:
        hh=min(q.uniform(.24,.36),h-z);x=-w/2-q.uniform(0,.2)
        while x<w/2-.05:
            L=q.uniform(.34,.66);a=max(-w/2,x);b=min(w/2,x+L);x+=L
            if b-a<.09:continue
            m=(a+b)/2;zc=z+hh/2
            if any(h_[0]<m<h_[1] and h_[2]<zc<h_[3] for h_ in holes):continue
            o.append(box((b-a-.015,d+q.uniform(-.05,.05),hh-.015),c[int(q.integers(len(c)))],.035,mat='stone').tr((m,q.uniform(-.02,.02),zc),(q.uniform(-1.5,1.5),0,q.uniform(-1.5,1.5))))
        z+=hh
    return o
# ---- дом ----
@bp
def b_deck():   # помост: настил на сваях, высота 1.2
    o=slab(2.0,2.0,.07,1.165,n=9)+[box((2.0,.10,.16),POST,.02).tr((0,y,1.05)) for y in(-.95,0,.95)]+[box((.17,.17,2.6),POST,.02).tr((x,y,-.22)) for x in(-.9,.9) for y in(-.9,.9)]
    for a in(0,90,180,270):o+=[p.tr((0,0,0),(0,0,a)) for p in [board((.23,.035,1.62),None,.01).tr((-.86+.245*i,-.955,.22+U(-.02,.02))) for i in range(8)]]
    return o
@bp
def b_stairs():   # пролёт на 1.2: поднимается от +y (зад) к -y (перёд)
    n=6;o=[]
    for i in range(n):y=.92-i*(1.84/(n-1));z=1.2*(i+1)/n;o+=[board((1.72,.40,.065),None,.014,mat='planks-').tr((0,y-.02,z-.03)),board((1.66,.03,1.2/n+.02),DK,.008).tr((0,y+.17,z-.12))]
    for s in(-1,1):
        o+=[beam((s*.90,1.12,-.35),(s*.90,-.98,1.12),.13),beam((s*.90,1.02,.78),(s*.90,-.92,2.02),.075,LT)]+[turned(z-.02,z+.80,.035,LT,s*.90,y) for y,z in((.95,.10),(.32,.52),(-.32,.92),(-.92,1.26))]+[box((.15,.15,2.2),POST,.02).tr((s*.92,-.92,.1))]
    return o
@bp
def b_porch():return slab(1.7,.52,.09,.13,n=3)+[p.tr((0,.40,.15)) for p in slab(1.5,.42,.09,.13,n=2)]+[box((.12,.9,.24),POST,.02).tr((x,.1,.0)) for x in(-.7,.7)]
def wall_st(holes=()):return stones(2.0,2.42,.36,5,-1.,ST,holes)
@bp
def b_stonewin():return wall_st(((-.46,.46,.95,1.95),))+[box((1.12,.44,.12),'#8a8b86',.03,mat='stone').tr((0,0,.93)),box((1.2,.42,.2),'#8a8b86',.03,mat='stone').tr((0,0,2.02))]+[box((.05,.05,1.0),POST).tr((x,0,1.45)) for x in(-.44,0,.44)]+[box((.9,.05,.05),POST).tr((0,0,1.45))]
@bp
def b_stonearch():
    o=[];q=R(7)
    for s in(-1,1):
        z=-1.
        while z<1.5:h=q.uniform(.26,.36);o.append(box((.36,.42,h-.015),ST[int(q.integers(5))],.035,mat='stone').tr((s*.84,0,z+h/2),(0,0,q.uniform(-2,2))));z+=h
    for i in range(9):a=math.pi*(i+.5)/9;o.append(box((.30,.42,.26),ST[i%5],.03,mat='stone').tr((.80*math.cos(a),0,1.52+.72*math.sin(a)),(0,90-math.degrees(a),0)))
    return o+[box((2.0,.40,.16),'#8a8b86',.03,mat='stone').tr((0,0,2.42))]
@bp
def b_wattle():   # плетень с обмазкой
    o=[box((.16,.16,3.4),POST,.02).tr((x,0,.75)) for x in(-.97,.97)]+[box((2.0,.12,.12),POST,.02).tr((0,0,z)) for z in(.06,2.38)]+[rod((-.95+.316*i,0,-.3),(-.95+.316*i,0,2.36),.028,DK,6,'bark') for i in range(1,6)]
    for j in range(34):
        z=.16+.065*j;V=[(-.96+.08*i,.045*math.cos(i*.25*math.pi+j*math.pi),z+U(-.008,.008)) for i in range(25)];o.append(tube(V,[.021]*25,['#6b5239','#7d6446','#5a452f','#877050'][j%4],5,mat='bark'))
    return o
@bp
def b_whitewall():   # белёная стена с тёмными брусьями
    return [box((1.94,.13,3.3),'#cfc6ac',.01,mat='plain').tr((0,0,.72))]+[box((.17,.19,3.4),DK,.02).tr((x,0,.75)) for x in(-.95,.95)]+[box((2.0,.19,.16),DK,.02).tr((0,0,z)) for z in(.06,1.2,2.36)]+[beam((-.88,-.02,.12),(0,-.02,1.14),.15,DK),beam((.88,-.02,.12),(0,-.02,1.14),.15,DK),box((.14,.18,1.1),DK,.02).tr((0,0,1.78))]
@bp
def b_fence():   # плетёный заборчик
    o=[tube([(x,U(-.02,.02),-.5),(x+U(-.02,.02),U(-.02,.02),1.0+U(-.06,.08))],[.045,.036],DK,7,mat='bark') for x in(-.98,-.5,0,.5,.98)]
    for j in range(11):o.append(tube([(-1.02+.085*i,.05*math.cos(i*.34*1.0*math.pi/2+j*math.pi),.12+.066*j+U(-.01,.01)) for i in range(25)],[.022]*25,['#6b5239','#7d6446','#5a452f'][j%3],5,mat='bark'))
    return o
@bp
def b_hedge():
    o=[]
    for i in range(6):o.append(leaves((-.84+.336*i,U(-.03,.03),.62),(.30,.27,.50),210,.115,'#2f4c22','#6f9444',500+i,.05))
    return o+[tube([(x,0,-.2),(x+U(-.05,.05),0,.9)],[.03,.012],DK,5,mat='bark') for x in(-.7,-.2,.3,.8)]+[ell(.035,c,6,4,mat='leaf').tr((U(-.95,.95),-.26+U(-.03,.03),U(.3,1.05))) for c in['#e8e0f0','#d86a7a']*7]
@bp
def b_arbor():   # арка с вьюном, вход во двор
    o=[box((.12,.12,2.9),LT,.02).tr((x,y,.55)) for x in(-.92,.92) for y in(-.26,.26)]
    P=[(-.92*math.cos(math.pi*i/14),0,2.0+.55*math.sin(math.pi*i/14)) for i in range(15)]
    for y in(-.26,.26):o.append(tube([(x,y,z) for x,_,z in P],[.05]*15,LT,8,mat='planks'))
    o+=[rod((x,-.30,z),(x,.30,z),.022) for x,_,z in P]+[rod((x,-.26,z),(x,.26,z),.02) for x in(-.92,.92) for z in(.5,.95,1.4,1.85)]
    q=R(3);L=[(x,z) for x,_,z in P]+[(s*.92,z) for s in(-1,1) for z in np.linspace(.3,1.9,6)]
    for k,(x,z) in enumerate(L):o.append(leaves((x,0,z),(.17,.34,.17),46,.10,'#33552a','#7fa047',700+k))
    for i in range(34):x,z=L[int(q.integers(len(L)))];o.append(ell((.05,.05,.03),['#e8e0f0','#c86aa8','#8a7ad8'][i%3],7,4,mat='leaf').tr((x*1.02+q.uniform(-.14,.14),q.choice([-1,1])*q.uniform(.12,.36),z+q.uniform(-.02,.2)),(q.uniform(-50,50),0,0)))
    return o
@bp
def b_gate2():return [box((.15,.15,1.9),POST,.02).tr((x,0,.35)) for x in(-.97,.97)]+[ell(.10,LT,9,6,mat='planks').tr((x,0,1.34)) for x in(-.97,.97)]
@bp
def b_gate2door():return [board((.17,.035,1.0),None,.01).tr((.10+.2*i,0,.62+.05*math.sin(i*.8))) for i in range(9)]+[box((1.76,.05,.10),POST,.015).tr((.90,.03,z)) for z in(.32,.92)]+[beam((.1,.04,.32),(1.7,.04,.92),.07)]
@bp
def b_roof3():   # дерновая кровля
    P=[p for p in B_ROOF()];o=[]
    for p in P:p.c=np.asarray(p.c)*.25+lin('#54682c')*U(.55,.95)*.75;p.m=mid('bark');p.__dict__.pop('mv',None);o.append(p)
    q=R(11);zf=lambda x,y:TOPZ(x,y)
    for i in range(420):x,y=q.uniform(-1.02,1.02),q.uniform(-1.02,1.02);h=q.uniform(.10,.26);z=zf(x,y);d=q.normal(size=2)*.06;o.append(Part([(x-.018,y,z-.02),(x+.018,y,z-.02),(x+d[0],y+d[1],z+h)],[(0,1,2),(2,1,0)],['#5f7a34','#7d9444','#4f6a2c','#94a552'][i%4],n=np.array([[0,0,1.]]*3),mat='leaf'))
    return o
# ---- мебель ----
@bp
def b_wardrobe():
    o=[board((1.1,.5,.05),DK,.012,mat='planks-').tr((0,0,z)) for z in(.10,1.92)]+[box((.05,.5,1.84),LT,.01).tr((s*.53,0,1.0)) for s in(-1,1)]+[board((1.06,.03,1.8),LT,.005).tr((0,.235,1.0))]+[box((1.22,.6,.07),DK,.025).tr((0,0,1.99)),box((1.16,.54,.09),DK,.02).tr((0,0,.045))]
    for s in(-1,1):o+=[board((.50,.035,1.74),None,.01).tr((s*.262,-.255,1.0)),box((.36,.02,.62),DK,.01).tr((s*.262,-.278,1.42)),box((.28,.025,.54),LT,.01).tr((s*.262,-.284,1.42)),box((.36,.02,.62),DK,.01).tr((s*.262,-.278,.58)),box((.28,.025,.54),LT,.01).tr((s*.262,-.284,.58)),ell(.022,GD,8,6,mat='metal').tr((s*.05,-.30,1.0))]
    return o+[lathe([(.0,0),(.05,.02),(.03,.07),(.06,.12),(0,.18)],9,DK,mat='planks').tr((x,-.2,2.02)) for x in(-.5,.5)]+[beam((-.44,-.24,2.06),(0,-.24,2.22),.05,DK),beam((.44,-.24,2.06),(0,-.24,2.22),.05,DK)]
@bp
def b_dresser():
    o=[box((1.2,.52,.06),DK,.02,mat='planks-').tr((0,0,.90)),box((1.12,.46,.80),LT,.015).tr((0,.01,.47))]+[turned(0,.1,.05,DK,x,y) for x in(-.5,.5) for y in(-.18,.18)]
    for j in range(3):
        for s in(-1,1):o+=[box((.52,.03,.22),['#8a6a48','#7d5f40'][(j+s)%2],.012).tr((s*.277,-.225,.20+.255*j)),ell((.02,.025,.02),GD,8,6,mat='metal').tr((s*.277,-.255,.20+.255*j))]
    return o+[box((.6,.34,.012),RED,.003,mat='linen').tr((0,0,.937))]+[lathe([(.05,0),(.07,.05),(.045,.14),(.055,.18)],12,'#4a6a7a',mat='gloss').tr((-.42,.05,.93))]+candle(.42,.08,.93)
@bp
def b_bookcase():
    q=R(4);o=[box((.05,.34,2.0),DK,.01).tr((s*.56,0,1.0)) for s in(-1,1)]+[board((1.1,.34,.045),LT,.01,mat='planks-').tr((0,0,.08+.47*i)) for i in range(5)]+[board((1.1,.02,1.95),DK,.004).tr((0,.16,1.0))]
    for i in range(4):
        x=-.50
        while x<.42:
            if q.random()<.12:x+=q.uniform(.05,.14);continue
            w=q.uniform(.035,.07);h=q.uniform(.24,.36);o.append(box((w,.22,h),[RED,BLU,'#4a5a34','#6a4a2a','#8a7a4a','#4a3a5a'][int(q.integers(6))],.006,mat='leather').tr((x+w/2,-.03,.105+.47*i+h/2),(0,0,0)));x+=w+.004
    return o+[ell(.07,'#cfc4a4',12,9,mat='bone').tr((.44,-.02,1.59)),lathe([(.05,0),(.06,.06),(.03,.14)],10,'#6a8a7a',mat='gloss').tr((.44,-.02,.58))]
@bp
def b_bed2():   # большая кровать под балдахином, голова у +y как у обычной
    o=[turned(.0,2.02,.07,DK,x,y) for x in(-.72,.72) for y in(-1.04,1.04)]+[box((1.5,.07,.34),LT,.02).tr((0,s*1.04,.34)) for s in(-1,1)]+[box((.07,2.0,.24),LT,.02).tr((s*.72,0,.34)) for s in(-1,1)]+[box((1.5,.07,.62),LT,.03).tr((0,1.05,.80)),box((1.2,.09,.36),DK,.03).tr((0,1.04,.84))]
    o+=[box((1.36,1.98,.20),CRM,.06,mat='linen').tr((0,0,.44)),box((1.44,1.34,.10),RED,.045,mat='linen').tr((0,-.30,.545)),box((1.46,.24,.11),OCH,.045,mat='linen').tr((0,.34,.55)),ell((.62,.24,.10),'#8a7a68',14,7,mat='fur').tr((0,-.86,.585))]+[box((.56,.36,.14),'#e4dcc6',.06,mat='linen').tr((s*.33,.74,.58),(-9,0,0)) for s in(-1,1)]
    o+=[box((1.56,.06,.07),DK,.02).tr((0,s*1.04,2.05)) for s in(-1,1)]+[box((.06,2.14,.07),DK,.02).tr((s*.74,0,2.05)) for s in(-1,1)]
    for s in(-1,1):o+=[cloth_(.42,1.45,BLU,0,2.5,.035,2.02).tr((0,0,0),(0,0,90)).tr((s*.75,.80,0)),tube([(s*.755,.62,1.05),(s*.79,.80,1.0),(s*.755,.98,1.05)],[.018]*3,GD,6,mat='cloth')]
    return o+[cloth_(1.44,.30,BLU,-1.05,6,.02,2.02)]+[cloth_(1.44,.30,BLU,1.05,6,.02,2.02)]
@bp
def b_cradle():return [box((.62,.05,.34),LT,.02).tr((0,s*.40,.40)) for s in(-1,1)]+[board((.05,.8,.26),None,.012).tr((s*.29,0,.38),(0,s*9,0)) for s in(-1,1)]+[tube([(-.36,y,.16),(-.18,y,.05),(0,y,.02),(.18,y,.05),(.36,y,.16)],[.028]*5,DK,7,mat='planks') for y in(-.36,.36)]+[box((.5,.72,.12),CRM,.05,mat='linen').tr((0,0,.32)),box((.5,.46,.06),BLU,.03,mat='linen').tr((0,-.12,.40)),ell((.17,.10,.05),'#e4dcc6',10,6,mat='linen').tr((0,.26,.41))]
@bp
def b_longtable():return slab(2.1,.86,.07,.80,n=5)+[box((1.9,.09,.09),DK,.02).tr((0,0,.20))]+[beam((s*.80,-.34,0),(s*.80,.24,.76),.10,DK) for s in(-1,1)]+[beam((s*.80,.34,0),(s*.80,-.24,.76),.10,DK) for s in(-1,1)]+[box((1.9,.30,.012),RED,.003,mat='linen').tr((0,0,.842))]+[lathe([(.0,0),(.12,.01),(.15,.05),(.14,.055),(.11,.02),(0,.015)],14,'#8a6a48',mat='planks').tr((x,y,.838)) for x,y in((-.65,-.27),(.1,.28),(.7,-.26))]+[lathe([(.035,0),(.045,.03),(.045,.13),(.05,.14)],10,'#9a7a4a',mat='planks').tr((x,y,.838)) for x,y in((-.38,-.3),(.38,.25),(.95,-.18))]+[ell((.16,.10,.07),'#b5793a',12,8,mat='bone').tr((-.15,-.02,.90))]+candle(-.7,.05,.845,.16)+candle(.62,.02,.845,.12)
@bp
def b_stool():return [cyl(.19,.05,14,LT,mat='planks-').tr((0,0,.42))]+[rod((.10*math.cos(a),.10*math.sin(a),.42),(.17*math.cos(a),.17*math.sin(a),0),.022,DK) for a in(.5,2.6,4.7)]
@bp
def b_desk():return slab(1.3,.66,.05,.78,n=3)+[box((.06,.58,.76),LT,.01).tr((s*.58,0,.38)) for s in(-1,1)]+[box((.34,.5,.40),'#7d5f40',.015).tr((.38,.02,.54))]+[box((.30,.02,.16),LT,.01).tr((.38,-.24,.44+.2*i)) for i in range(2)]+[ell(.016,GD,6,5,mat='metal').tr((.38,-.26,.44+.2*i)) for i in range(2)]+[box((.36,.26,.008),'#e2d8b8',.001,mat='linen').tr((-.10,-.08,.81),(0,0,8)),box((.20,.15,.05),RED,.01,mat='leather').tr((-.44,.14,.83),(0,0,-20)),box((.18,.14,.045),BLU,.01,mat='leather').tr((-.43,.14,.878),(0,0,4)),lathe([(.03,0),(.038,.03),(.02,.06)],9,'#23262a',mat='gloss').tr((.14,.12,.805)),tube([(.14,.12,.84),(.20,.10,1.05)],[.004,.012],'#e8e4da',5,mat='leaf')]+candle(.50,.16,.805,.14)
@bp
def b_candles():return [lathe([(.17,0),(.15,.03),(.04,.06),(.025,.2),(.035,.75),(.02,1.2),(.03,1.3)],12,IR,mat='metal')]+[tube([(0,0,1.18),(.13*math.cos(a),.13*math.sin(a),1.12),(.24*math.cos(a),.24*math.sin(a),1.20),(.24*math.cos(a),.24*math.sin(a),1.28)],[.014]*4,IR,6,mat='metal') for a in(0,2.094,4.189)]+sum([[lathe([(.0,0),(.05,.01),(.055,.03)],10,IR,mat='metal').tr((x,y,z))]+candle(x,y,z+.02,.14) for x,y,z in[(.24*math.cos(a),.24*math.sin(a),1.28) for a in(0,2.094,4.189)]+[(0,0,1.3)]],[])
@bp
def b_chandelier():   # колесо со свечами под потолком
    o=[tube([(.52*math.cos(a),.52*math.sin(a),2.0) for a in np.linspace(0,6.283,28)],[.045]*28,LT,8,mat='planks')]+[rod((-.5*math.cos(a),-.5*math.sin(a),2.0),(.5*math.cos(a),.5*math.sin(a),2.0),.03,LT) for a in(0,1.571)]+[cyl(.07,.10,10,DK).tr((0,0,1.95))]+[tube([(.5*math.cos(a),.5*math.sin(a),2.03),(0,0,2.42)],[.008,.008],IR,5,mat='metal') for a in(.785,2.356,3.927,5.498)]+[rod((0,0,2.40),(0,0,2.75),.012,IR,6,'metal')]
    for i in range(8):a=i*.785+.39;o+=[cyl(.045,.02,10,IR,mat='metal').tr((.52*math.cos(a),.52*math.sin(a),2.04))]+candle(.52*math.cos(a),.52*math.sin(a),2.06,.11)
    return o
@bp
def b_fireplace():   # камин с трубой: очаг, тепло, еда
    o=[p.tr((0,.18,0)) for p in stones(1.7,1.25,.70,21,-.3,ST,((-.50,.50,-.05,.82),))]+[box((1.02,.10,.95),'#2a2624',.01,mat='stone').tr((0,.50,.40)),box((1.12,.72,.14),'#8a8b86',.03,mat='stone').tr((0,.16,.88)),box((1.9,.86,.10),DK,.025,mat='planks-').tr((0,.14,1.30)),box((1.4,1.0,.10),'#666a68',.03,mat='stone').tr((0,.02,.02))]
    q=R(5);z=1.35
    while z<3.5:h=.28;w=max(.62,1.25-.45*(z-1.35));o+=[box((w/2-.01,.56,h-.012),ST[int(q.integers(5))],.03,mat='stone').tr((s*w/4,.24,z+h/2),(0,0,q.uniform(-1.5,1.5))) for s in(-1,1)];z+=h
    return o+[rod((-.32,-.02+.10*i,.13),(.34,.06+.08*i,.15),.055,['#4a3525','#2f2622','#5a4030'][i],8,'bark') for i in range(3)]+[ell((.30,.16,.05),'#e8762a',12,6,glow=True).tr((0,.08,.10))]+candle(-.62,.0,1.35)+candle(.66,.05,1.35,.09)+[lathe([(.05,0),(.08,.06),(.05,.16),(.06,.19)],12,'#6a4a5a',mat='gloss').tr((.30,.05,1.35))]
@bp
def b_tapestry():
    o=[rod((-.62,0,2.12),(.62,0,2.12),.022,DK)]+[ell(.04,GD,8,6,mat='metal').tr((s*.64,0,2.12)) for s in(-1,1)]+[cloth_(1.12,1.36,RED,0,2,.012,2.10,.16)]
    def em(s,x,z,c,r=0):return box((s[0],.03,s[1]),c,.004,mat='linen').tr((x,0,z),(0,r,0))
    o+=[em((1.04,.05),0,2.0,OCH),em((1.04,.05),0,.86,OCH)]+[em((.13,.13),-.42+.21*i,1.90,CRM,45) for i in range(5)]+[em((.13,.13),-.42+.21*i,.97,BLU,45) for i in range(5)]
    return o+[em((.34,.34),0,1.44,OCH,45),em((.24,.24),0,1.44,BLU,45),em((.10,.52),0,1.44,CRM),em((.52,.10),0,1.44,CRM)]
@bp
def b_trophy():
    o=[ell((.24,.05,.30),DK,16,8,mat='planks').tr((0,.02,1.72)),ell((.20,.06,.26),LT,16,8,mat='planks').tr((0,.0,1.72)),ell((.09,.16,.11),'#8a6a4a',12,8,mat='fur').tr((0,-.13,1.70)),ell((.055,.13,.06),'#7a5a3e',10,7,mat='fur').tr((0,-.27,1.63)),ell(.022,'#1c1613',7,5).tr((0,-.39,1.63))]
    for s in(-1,1):
        P=[(s*.05,-.10,1.80),(s*.20,-.08,2.0),(s*.36,-.12,2.20),(s*.36,-.20,2.42)];o+=[tube(P,[.026,.022,.018,.006],'#cdbb98',7,mat='bone'),ell((.02,.05,.045),'#7a5a3e',7,5,mat='fur').tr((s*.11,-.08,1.76),(0,s*30,0)),ell(.012,'#14100e',6,4,mat='gloss').tr((s*.07,-.20,1.72))]
        for a,b in((P[1],(s*.30,-.24,2.12)),(P[2],(s*.50,-.18,2.34)),(P[2],(s*.26,-.22,2.34))):o.append(tube([a,b],[.016,.004],'#cdbb98',6,mat='bone'))
    return o
@bp
def b_bearrug():
    n=26;V=[(0,0,.035)];q=R(2)
    for i in range(n*2):a=i/(n*2)*6.283;r=.62+.10*math.cos(2*a);r+=.42*max(0,math.cos(4*(a-.785))**3)*(1 if True else 0);V.append((r*math.cos(a)*.80,r*math.sin(a)*1.06,.012+.006*q.random()))
    o=[Part(V,[(0,1+i,1+(i+1)%(n*2)) for i in range(n*2)],'#5a4030',mat='fur')]+[ell((.17,.20,.10),'#5a4030',12,8,mat='fur').tr((0,-1.18,.09)),ell((.08,.11,.055),'#6d5138',9,6,mat='fur').tr((0,-1.36,.07)),ell(.025,'#17120f',6,5).tr((0,-1.46,.085))]
    return o+[ell((.05,.03,.05),'#4a3426',7,5,mat='fur').tr((s*.12,-1.06,.17)) for s in(-1,1)]+[ell(.014,'#17120f',6,4,mat='gloss').tr((s*.06,-1.28,.14)) for s in(-1,1)]
@bp
def b_rug3():
    o=[]
    for i,(r,c) in enumerate(((1.0,BLU),(.90,OCH),(.84,BLU),(.62,CRM),(.56,RED),(.30,OCH),(.24,BLU))):o.append(cyl(r,.016+.002*i,34,c,mat='linen'))
    return o+[box((.10,.10,.030),[CRM,RED][i%2],.002,mat='linen').tr((.73*math.cos(i*.3927),.73*math.sin(i*.3927),.012),(0,0,math.degrees(i*.3927)+45)) for i in range(16)]
@bp
def b_vase():
    o=[lathe([(.0,0),(.10,.0),(.15,.12),(.14,.26),(.07,.36),(.085,.42)],16,'#4a6a7a',mat='gloss'),lathe([(.152,.14),(.156,.17),(.152,.20)],16,OCH,cap=False,mat='gloss')];q=R(9)
    for i in range(9):a=i*2.4;r=.05+.02*i;h=.62+q.uniform(0,.24);x,y=r*math.cos(a),r*math.sin(a);o+=[tube([(x*.2,y*.2,.36),(x,y,h)],[.008,.006],'#4f7a3a',5,mat='leaf')]+[ell((.05,.03,.012),['#e8e0f0','#e0b23a','#c86a8a','#7a8ad8'][i%4],7,4,mat='leaf').tr((.045,0,0)).tr((0,0,0),(0,-22,k*60)).tr((x,y,h)) for k in range(6)]+[ell(.02,'#d8a03a',6,4).tr((x,y,h+.01))]
    return o+[leaves((0,0,.46),(.16,.16,.10),40,.09,'#3f6a2a','#7a9a48',90)]
@bp
def b_basket():
    o=[tube([(.24*math.cos(a)*(1+.10*k),.24*math.sin(a)*(1+.10*k),.03+.055*j) for a in np.linspace(0,6.283,24)],[.026]*24,['#a5864f','#8a6f3f'][j%2],6,mat='cloth') for j in range(6) for k in[j/6]]+[cyl(.23,.03,16,'#8a6f3f',mat='cloth')]
    return o+[ell(.075,['#b5422e','#c8582e','#9aa83a'][i%3],9,7,mat='gloss').tr((.13*math.cos(i*2.1)*(i>0),.13*math.sin(i*2.1)*(i>0),.33+.05*(i==0))) for i in range(7)]+[tube([(-.26,0,.30),(-.18,0,.55),(0,0,.64),(.18,0,.55),(.26,0,.30)],[.018]*5,'#8a6f3f',6,mat='cloth')]
@bp
def b_tub():return barrel_(.62,.8) and [lathe([(.60,0),(.66,.30),(.68,.62),(.62,.62),(.58,.06),(0,.05)],22,LT,cap=False,mat='planks'),cyl(.61,.02,22,'#5f8a96',mat='gloss').tr((0,0,.48)),hoop(.635,.12,.05,IR,24),hoop(.675,.48,.05,IR,24)]+[box((.34,.05,.02),CRM,.01,mat='linen').tr((.0,-.69,.62)),cloth_(.34,.34,CRM,-.71,1.5,.02,.62)]+[ell((.05,.04,.012),'#e8c0d0',6,4,mat='leaf').tr((U(-.4,.4),U(-.4,.4),.50)) for i in range(9)]
@bp
def b_wallshelf():return [board((1.1,.24,.04),LT,.012,mat='planks-').tr((0,-.10,1.45)),board((1.1,.24,.04),LT,.012,mat='planks-').tr((0,-.10,1.88))]+[beam((x,.0,1.25),(x,-.18,1.43),.04,DK) for x in(-.42,.42)]+[beam((x,.0,1.68),(x,-.18,1.86),.04,DK) for x in(-.42,.42)]+[lathe([(.05,0),(.075,.05),(.05,.14),(.06,.17)],11,c,mat='gloss').tr((x,-.10,z)) for x,z,c in((-.40,1.47,'#6a4a5a'),(-.20,1.47,'#4a6a7a'),(.38,1.90,'#8a6a3a'))]+[box((.05,.16,.22),c,.006,mat='leather').tr((x,-.09,1.58)) for x,c in((.10,RED),(.16,BLU),(.22,'#4a5a34'),(.29,'#8a7a4a'))]+[ell(.07,'#cfc4a4',11,8,mat='bone').tr((-.32,-.10,1.96))]+[leaves((.05,-.10,2.0),(.13,.11,.12),46,.08,'#3f6a2a','#8ab04a',44),cyl(.07,.10,10,'#9a5a3a',mat='stone').tr((.05,-.10,1.90))]
# ---- двор ----
@bp
def b_path():   # каменная дорожка
    q=R(6);o=[]
    for i in range(5):
        for j in range(5):
            if q.random()<.10:continue
            x=-.8+.4*i+q.uniform(-.06,.06)+(.12 if j%2 else 0);y=-.8+.4*j+q.uniform(-.05,.05);r=q.uniform(.17,.23)
            if abs(x)<.98:o.append(rock(r,ST[int(q.integers(5))],2,.16,(1.1,1,.30),int(q.integers(999)),mat='stone').tr((x,y,.0),(0,0,q.uniform(0,180))))
    return o
@bp
def b_flowerbed():
    o=[p for p in [rod((-.95,s*.42,.10),(.95,s*.42,.10),.09,DK,9,'bark') for s in(-1,1)]]+[rod((s*.95,-.42,.10),(s*.95,.42,.10),.085,DK,9,'bark') for s in(-1,1)]+[box((1.86,.80,.14),'#3a2a1e',.03,mat='plain').tr((0,0,.05))];q=R(8)
    for i in range(30):
        x,y=q.uniform(-.84,.84),q.uniform(-.32,.32);h=q.uniform(.26,.52);c=['#d8503a','#f0c23a','#e8e0f0','#b06ad0','#e88aa8','#6a8ae0'][int((x+.84)/1.68*5.99)];o.append(tube([(x,y,.1),(x+q.uniform(-.04,.04),y,h)],[.008,.006],'#4f7a3a',4,mat='leaf'));o+=[ell((.042,.024,.012),c,6,4,mat='leaf').tr((.038,0,0)).tr((0,0,0),(0,-20,k*72)).tr((x,y,h)) for k in range(5)]+[ell(.017,'#e0b23a',6,4).tr((x,y,h+.008))]
    return o+[leaves((-.7+.35*i,0,.22),(.2,.3,.10),60,.10,'#3f6a2a','#7a9a48',800+i) for i in range(5)]
@bp
def b_statue():   # каменный волк на постаменте
    g='#8a8b86';o=[box((.95,1.15,.24),'#75787a',.04,mat='stone').tr((0,0,.10)),box((.78,.96,.50),g,.04,mat='stone').tr((0,0,.45)),box((.90,1.08,.10),'#75787a',.03,mat='stone').tr((0,0,.74))]
    o+=[ell((.20,.34,.22),g,14,10,mat='stone').tr((0,.10,1.12),(32,0,0)),ell((.17,.20,.26),g,12,9,mat='stone').tr((0,-.14,1.30)),ell((.13,.16,.14),g,12,9,mat='stone').tr((0,-.24,1.66)),ell((.065,.15,.06),g,9,7,mat='stone').tr((0,-.40,1.62)),ell((.14,.17,.13),g,10,8,mat='stone').tr((0,-.17,1.50))]
    for s in(-1,1):o+=[tube([(s*.10,-.24,1.18),(s*.11,-.28,.95),(s*.11,-.30,.80)],[.07,.05,.055],g,9,mat='stone'),ell((.06,.09,.04),g,8,6,mat='stone').tr((s*.11,-.35,.81)),ell((.11,.18,.15),g,10,8,mat='stone').tr((s*.15,.28,.94)),ell((.06,.12,.045),g,8,6,mat='stone').tr((s*.17,.10,.81)),cone(.05,.13,g,6,mat='stone').tr((s*.08,-.19,1.76),(0,s*8,0))]
    return o+[tube([(0,.40,.86),(.10,.52,.84),(.22,.50,.84),(.28,.38,.83)],[.06,.06,.05,.02],g,8,mat='stone')]+[ell((.10,.07,.02),MOS,8,4,mat='bark').tr((U(-.3,.3),U(-.4,.4),.80)) for i in range(4)]
@bp
def b_fountain():
    o=[lathe([(1.0,-.2),(1.02,.34),(1.08,.42),(1.06,.48),(.90,.48),(.86,.30),(.0,.26)],28,'#7d7f7c',cap=False,mat='stone'),cyl(.89,.02,28,'#5f94a4',mat='gloss').tr((0,0,.38)),lathe([(.22,.2),(.14,.5),(.12,.9),(.18,1.0),(.50,1.12),(.54,1.18),(.50,1.20),(.0,1.12)],20,'#8a8b86',cap=False,mat='stone'),cyl(.47,.015,20,'#5f94a4',mat='gloss').tr((0,0,1.165)),lathe([(.07,1.1),(.05,1.35),(.10,1.42),(.0,1.52)],12,'#8a8b86',mat='stone')]
    for i in range(6):a=i*1.047;c,s=math.cos(a),math.sin(a);o.append(tube([(.50*c,.50*s,1.19),(.60*c,.60*s,1.12),(.66*c,.66*s,.85),(.68*c,.68*s,.39)],[.022,.020,.018,.026],'#9ec8d4',6,mat='gloss'))
    return o
@bp
def b_swing():return [beam((s*1.0,k*.55,0),(s*.92,0,2.35),.11) for s in(-1,1) for k in(-1,1)]+[rod((-1.15,0,2.38),(1.15,0,2.38),.065,DK,10,'bark')]+[tube([(s*.42,0,2.34),(s*.42,-.02,.52)],[.014]*2,'#b59a62',6,mat='cloth') for s in(-1,1)]+[board((1.0,.34,.05),LT,.015,mat='planks-').tr((0,-.02,.50)),box((.92,.30,.05),RED,.02,mat='linen').tr((0,-.02,.545))]
@bp
def b_sign():return [tube([(0,0,-.5),(.02,0,1.9)],[.07,.055],DK,9,mat='bark')]+[p.tr((0,-.08,z),(0,r,a)) for z,r,a,s in((1.62,3,14,1),(1.28,-4,-18,-1)) for p in [Part([(-.42*s,-.02,-.10),(.30*s,-.02,-.10),(.48*s,-.02,0),(.30*s,-.02,.10),(-.42*s,-.02,.10),(-.42*s,.02,-.10),(.30*s,.02,-.10),(.48*s,.02,0),(.30*s,.02,.10),(-.42*s,.02,.10)],[(0,1,2,3,4),(9,8,7,6,5)]+[(i,(i+1)%5,5+(i+1)%5,5+i) for i in range(5)]+[(5+i,5+(i+1)%5,(i+1)%5,i) for i in range(5)],LT,smooth=False,mat='planks-')]+[box((.10,.05,.02),DK,.004).tr((-.22*s+.16*k*s,0,.02*(k%2)),(0,30*(k%2),0)) for k in range(3)]]
@bp
def b_scarecrow():return [rod((0,0,-.4),(0,0,1.75),.035,DK),rod((-.62,0,1.32),(.62,0,1.32),.03,DK),ell((.15,.14,.17),'#c9b07a',12,9,mat='cloth').tr((0,0,1.72)),lathe([(.30,0),(.28,.02),(.14,.04),(.12,.18),(.0,.22)],14,'#9a7a3a',mat='cloth').tr((0,0,1.80),(6,8,0)),cloth_(.62,.66,'#6a4a3a',-.02,2,.06,1.38,.06),cloth_(.62,.66,'#6a4a3a',.04,2,.06,1.38,.06)]+[cloth_(.36,.22,'#6a4a3a',0,1,.03,1.36).tr((s*.44,0,0)) for s in(-1,1)]+[tube([(s*.60,0,1.32),(s*(.70+.03*k),U(-.05,.05),1.28+.05*k)],[.01,.004],'#d8b85a',4,mat='cloth') for s in(-1,1) for k in range(4)]+[ell(.02,'#1c1613',6,4).tr((s*.055,-.135,1.74)) for s in(-1,1)]
@bp
def b_haystack():return [lathe([(.85,0),(.95,.25),(.86,.62),(.60,1.0),(.25,1.28),(.0,1.36)],18,'#c2a04a',mat='cloth').noise(.06,2.4),rod((0,0,1.2),(0,0,1.75),.03,DK)]+[Part([(0,-.012,0),(0,.012,0),(.26,0,U(-.10,.06))],[(0,1,2),(2,1,0)],['#dcbc62','#a88a3a'][i%2],mat='leaf',n=np.array([[0,0,1.]]*3)).tr((.84*(1-.5*t),0,.10+1.0*t),(0,20,a)) for i,(t,a) in enumerate([(U(0,.9),U(0,360)) for _ in range(90)])]
@bp
def b_beehive():return [lathe([(.36,0),(.40,.14),(.40,.34),(.32,.58),(.18,.74),(.0,.80)],18,'#c2963f',mat='cloth').tr((0,0,.48))]+[tube([(rr*math.cos(a),rr*math.sin(a),z) for a in np.linspace(0,6.283,24)],[.028]*24,['#b5862f','#cda24c'][i%2],6,mat='cloth').tr((0,0,.48)) for i,(rr,z) in enumerate(((.39,.08),(.41,.18),(.41,.28),(.39,.38),(.35,.48),(.29,.58),(.21,.67),(.12,.74)))]+[ell((.06,.03,.05),'#20160f',9,6).tr((0,-.395,.62)),slab(.8,.8,.05,.45,n=4)[0].tr((0,.3,0))]+slab(.86,.86,.05,.45,n=4)+[rod((x,y,0),(x*.9,y*.9,.44),.035,DK) for x in(-.34,.34) for y in(-.34,.34)]
@bp
def b_lampost():return [box((.13,.13,3.0),POST,.02).tr((0,0,.95)),box((.62,.09,.09),POST,.02).tr((.24,0,2.36)),beam((.03,0,1.98),(.36,0,2.32),.06),rod((.48,0,2.32),(.48,0,2.16),.008,IR,5,'metal')]+[box((.24,.24,.025),IR,.008,mat='metal').tr((.48,0,z)) for z in(1.80,2.12)]+[cone(.18,.12,IR,4,mat='metal').tr((.48,0,2.13),(0,0,45))]+[rod((.48+sx*.105,sy*.105,1.81),(.48+sx*.105,sy*.105,2.12),.009,IR,5,'metal') for sx in(-1,1) for sy in(-1,1)]+candle(.48,0,1.82,.12)
# ---- скот ----
def pen(w,d,h=.72,door=True):
    o=[]
    for (ax,ay),(bx,by) in(((-w/2,d/2),(w/2,d/2)),((-w/2,-d/2),(-w/2,d/2)),((w/2,-d/2),(w/2,d/2)),((-w/2,-d/2),(w/2,-d/2))):
        L=math.hypot(bx-ax,by-ay);n=max(2,round(L/.9))
        for i in range(n+1):t=i/n;o.append(tube([(ax+(bx-ax)*t,ay+(by-ay)*t,-.4),(ax+(bx-ax)*t,ay+(by-ay)*t,h+.10)],[.05,.045],DK,7,mat='bark'))
        o+=[tube([(ax,ay,z+U(-.02,.02)),((ax+bx)/2,(ay+by)/2,z+U(-.03,.03)),(bx,by,z+U(-.02,.02))],[.035,.032,.035],LT,7,mat='bark') for z in(.26,h*.66,h)]
    return o
def trough(x,y,a=0):return [p.tr((x,y,0),(0,0,a)) for p in [board((.86,.04,.20),None,.01).tr((0,s*.14,.24),(s*14,0,0)) for s in(-1,1)]+[board((.86,.24,.04),None,.01).tr((0,0,.14))]+[board((.04,.30,.22),DK,.01).tr((s*.42,0,.24)) for s in(-1,1)]+[ell((.36,.09,.04),'#c2a04a',10,5,mat='cloth').tr((0,0,.24))]]
def hut(w,d,h,rh):return [board((w,.05,h),None,.01).tr((0,d/2,h/2))]+[board((.05,d,h),None,.01).tr((s*w/2,0,h/2)) for s in(-1,1)]+[board((w*.30,.05,h),None,.01).tr((s*w*.35,-d/2,h/2)) for s in(-1,1)]+[board((w*.42,.05,h*.28),None,.01).tr((0,-d/2,h*.86))]+[box((w*.66,d+.34,.06),'#7d6446',.015,mat='planks-').tr((s*w*.27,0,h+rh/2-.02),(0,s*math.degrees(math.atan2(rh,w*.58)),0)) for s in(-1,1)]+[box((w*.92,d*.9,.05),'#c2a04a',.01,mat='cloth').tr((0,0,.05))]
@bp
def b_hutch():return pen(2.6,2.2,.55)+[p.tr((-.55,.55,0)) for p in hut(1.1,.8,.55,.30)]+trough(.60,-.55,20)
@bp
def b_coop():return pen(3.0,2.8,.80)+[p.tr((-.60,.70,.42)) for p in hut(1.3,1.0,.75,.42)]+[rod((-.60+x,.70+y,0),(-.60+x,.70+y,.45),.05,DK) for x in(-.55,.55) for y in(-.42,.42)]+[board((.30,1.05,.035),LT,.01,mat='planks-').tr((-.60,-.18,.20),(24,0,0))]+[rod((-.74,-.60+.16*i,.06+.066*i),(-.46,-.60+.16*i,.06+.066*i),.012) for i in range(6)]+trough(.75,-.70,-14)
@bp
def b_sty():return pen(3.6,3.2,.95)+[p.tr((-.70,.78,0)) for p in hut(1.7,1.3,1.0,.5)]+trough(.95,-.85,10)+[ell((.62,.46,.02),'#3f2d20',14,4,mat='plain').tr((.7,.55,.015))]
@bp
def i_egg():return [ell((.062,.062,.08),c,14,10,mat='bone').tr((x,y,.065),(r,0,0)) for x,y,c,r in((-.07,0,'#e8dcc4',18),(.07,.02,'#d8c0a0',-14),(0,-.09,'#eee6d2',60))]
@bp
def i_live():return [p for p in pen(.42,.32,.26)][:0]+[box((.44,.32,.03),LT,.008,mat='planks-').tr((0,0,z)) for z in(.02,.30)]+[rod((-.20+.08*i,s*.15,.02),(-.20+.08*i,s*.15,.30),.008,DK,5) for i in range(6) for s in(-1,1)]+[rod((s*.21,-.12+.08*i,.02),(s*.21,-.12+.08*i,.30),.008,DK,5) for i in range(4) for s in(-1,1)]+[ell((.12,.08,.08),'#9a8468',10,8,mat='fur').tr((0,0,.12)),ell((.05,.05,.05),'#a89070',8,6,mat='fur').tr((-.12,0,.17))]+[ell((.012,.02,.06),'#a89070',6,5,mat='fur').tr((-.11,s*.02,.23),(0,-15,0)) for s in(-1,1)]+[tube([(-.1,0,.31),(0,0,.40),(.1,0,.31)],[.012]*3,'#b59a62',5,mat='cloth')]
@bp
def i_rune():return [ell((.15,.05,.19),'#4a5560',14,9,mat='stone').tr((0,0,.20)).noise(.012,6)]+[tube(p,[.012]*len(p),'#7fd8ff',5,glow=True) for p in([(0,-.052,.30),(0,-.056,.11)],[(0,-.054,.27),(.065,-.048,.21),(0,-.056,.16)],[(0,-.056,.20),(-.06,-.048,.26)])]+[tube([(.17*math.cos(a),.0,.20+.21*math.sin(a)) for a in np.linspace(0,6.283,22)],[.014]*22,GD,6,mat='metal'),tube([(-.03,0,.41),(0,0,.47),(.03,0,.41)],[.008]*3,'#6a4a2a',5,mat='leather')]
if __name__=='__main__':
    RF=None
    try:
        import props as _p;B_ROOF=_p.M['b_roof'];_r=[p for p in B_ROOF()];_V=np.concatenate([p.v for p in _r])
        def TOPZ(x,y):d=np.hypot(_V[:,0]-x,_V[:,1]-y);return float(_V[d<.22][:,2].max()) if (d<.22).any() else float(_V[d.argmin(),2])
    except Exception as e:print('кровля',e)
    for n in(A3 or B):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        try:P=B[n]()
        except Exception as e:
            import traceback;traceback.print_exc();print('!!',n,e);continue
        if n[:2]=='i_':P=regem(P,n)
        to_mesh(P,n,True,14 if len(P)>30 else 20,1.2 if n[:2]=='b_' else .5);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
