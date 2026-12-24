# Новые постройки 1.5: python3 builds2.py [имя ...]
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0]);A=sys.argv[1:];sys.argv=sys.argv[:1]
import props
from props import *
B={}
def bp(f):B[f.__name__]=f;return f
IR='#5f6468';GD='#b98a3a';DK='#4a3423';LT='#866747'
def board(s,c=None,b=.015,**k):return box(s,c or WD[int(U(0,4))],b,**k)
def nail(x,y,z,r=.014):return ell((r,r*.6,r),IR,6,4,mat='metal').tr((x,y,z))
def hoop(r,z,h=.05,c=IR,seg=20,t=.012):return lathe([(r,z),(r+t,z),(r+t,z+h),(r,z+h)],seg,c,cap=False,mat='metal')
def beam(a,b,w=.12,c=POST):
    a=np.array(a,float);b=np.array(b,float);d=b-a;L=np.linalg.norm(d);p=box((w,w,L),c,.018);q=Vector((0,0,1)).rotation_difference(Vector(d/L));p.v=p.v@np.array(q.to_matrix()).T+(a+b)/2;return p
@bp
def b_wall2():return frame()+planks(-.92,.92,0,2.3,.02,.07,True,.23,.5)+[beam((-.92,-.06,.12),(.0,-.06,2.2),.12),beam((.92,-.06,.12),(.0,-.06,2.2),.12),box((1.86,.13,.13),POST,.02).tr((0,-.05,.08)),box((1.0,.13,.12),POST,.02).tr((0,-.06,1.18))]+[nail(x,-.13,z) for x,z in((-.5,1.05),(.5,1.05),(0,2.1),(-.85,.2),(.85,.2))]
@bp
def b_log():
    o=[]
    for i in range(-3,10):
        r=.128+U(-.008,.008);z=.12+.245*i
        if z>2.45:break
        L=2.0;o.append(tube([(-L/2,0,z),(-.3,U(-.01,.01),z),(.35,U(-.01,.01),z),(L/2,0,z)],[r,r*.98,r*1.01,r],['#6b5239','#7a6142','#5d452d','#6b4f35'][i%4],14,mat='planks-'))
        o.append(box((1.96,.10,.05),'#8a8350',.02,mat='moss').tr((0,0,z+.125)))
    return o+[tube([(x,0,-.9),(x,0,2.42)],[.13,.13],DK,12,mat='planks') for x in(-1,1)]
@bp
def b_window2():
    o=frame()+planks(-.92,.92,0,.95,0,.09,True,.23,.5)+planks(-.92,-.42,.95,2.3)+planks(.42,.92,.95,2.3)+planks(-.42,.42,1.85,2.3)+[box((1.02,.16,.08),POST,.02).tr((0,-.01,z)) for z in(.95,1.87)]+[box((.045,.05,.86),POST).tr((0,0,1.41)),box((.84,.05,.045),POST).tr((0,0,1.41))]
    for s in(-1,1):   # открытые ставни
        for p in [board((.11,.03,.86),['#7a3b2e','#6d3328','#83443a'][i],.008).tr((-.135+.12*i,0,0)) for i in range(3)]+[box((.36,.02,.06),IR,.004,mat='metal').tr((0,-.025,z)) for z in(-.28,.28)]:o.append(p.tr((s*.21,0,0)).tr((s*.44,-.08,1.41),(0,0,-s*16)))
    return o+[box((.9,.2,.13),DK,.02).tr((0,-.18,.86))]+[ell((.07,.07,.06),c,8,6,mat='leaf').tr((-.35+.1*i,-.19+U(-.03,.03),.97+U(0,.03))) for i,c in enumerate(['#4f7a3a','#c8503a','#5a8a3a','#e0b23a','#4f7a3a','#c8503a','#5a8a3a','#d86aa0'])]
@bp
def b_arch():return [box((.2,.2,2.6+1.4),POST,.03).tr((x,0,.6)) for x in(-.98,.98)]+[box((2.1,.18,.2),POST,.03).tr((0,0,2.42)),beam((-.92,0,1.75),(-.42,0,2.34),.12),beam((.92,0,1.75),(.42,0,2.34),.12)]+[box((.1,.05,.1),GD,.02,mat='metal').tr((x,-.11,1.7)) for x in(-.98,.98)]
@bp
def b_rail():return [box((.15,.15,2.3),POST,.02).tr((x,0,-.1)) for x in(-1,1)]+[ell(.095,LT,10,7,mat='planks').tr((x,0,1.1)) for x in(-1,1)]+[box((1.9,.11,.09),LT,.025,mat='planks-').tr((0,0,.95)),box((1.9,.08,.07),POST,.015).tr((0,0,.18))]+[lathe([(.03,.2),(.045,.34),(.028,.45),(.05,.6),(.03,.76),(.034,.92)],9,WD[i%4],mat='planks').tr((-.75+.25*i,0,0)) for i in range(7)]
@bp
def b_floor2():
    o=[box((1.99,1.99,.05),'#5c5b57',0,mat='stone').tr((0,0,-.06))];r=np.random.default_rng(5);y=-1.
    while y<.99:
        h=min(r.uniform(.3,.48),1-y);h=1-y if 1-y-h<.2 else h;x=-1.
        while x<.99:
            w=min(r.uniform(.34,.62),1-x);w=1-x if 1-x-w<.22 else w;o.append(box((w-.03,h-.03,.1),['#7d7f7c','#6f7271','#8a8b86','#757876','#82807a'][int(r.integers(5))],.025,mat='stone').tr((x+w/2,y+h/2,-.05+r.uniform(-.006,.006))));x+=w
        y+=h
    return o+[box((1.9,1.9,1.5),'#6a6a66',.05,mat='stone').tr((0,0,-.85))]
@bp
def b_roof2():
    o=[box((2,1.98,.06),'#7d6a38',0,mat='fur').tr((0,0,2.5))];r=np.random.default_rng(3)
    for j in range(7):
        for i in range(17):
            x=-1+.125*i+r.uniform(-.03,.03);y=-.96+.31*j;a=r.uniform(-7,7);c=['#b89a4e','#a5883f','#c7ab61','#8f7535','#b09247'][int(r.integers(5))];o.append(box((.15,.46,.05),c,.02,mat='fur').tr((np.clip(x,-.93,.93),y+.05,2.555+.012*(j%2)+r.uniform(0,.02)),(5,0,a)))
    return o+[box((2,.1,.1),POST).tr((0,y,2.42)) for y in(-.95,0,.95)]+[tube([(-1,y,2.63),(-.3,y+.01,2.64),(.4,y-.01,2.64),(1,y,2.63)],[.022]*4,'#6b4f35',6,mat='bark') for y in(-.55,.55)]
@bp
def b_pillar2():
    o=[lathe([(.17,-1.4),(.17,.05),(.2,.07),(.2,.2),(.14,.26),(.125,.5),(.15,.58),(.15,.68),(.12,.76),(.115,1.7),(.15,1.8),(.15,1.9),(.12,1.98),(.19,2.2),(.21,2.34),(.21,2.42)],14,POST,mat='planks')]
    for k in range(3):o.append(tube([(.125*math.cos(a+k*2.09),.125*math.sin(a+k*2.09),.8+.9*t) for t,a in((t,t*6.6) for t in np.linspace(0,1,22))],[.02]*22,LT,6,mat='planks'))
    return o+[ell((.05,.02,.05),GD,8,6,mat='metal').tr((.15*math.cos(a),.15*math.sin(a),1.85),(0,0,math.degrees(a)+90)) for a in np.linspace(0,6.283,7)[:-1]]
def barrel_(r=.34,h=.86,c0=0):
    o=[];n=16
    for i in range(n):
        a=i/n*6.283;pts=[(r*(.84+.16*math.sin(math.pi*t))*math.cos(a),r*(.84+.16*math.sin(math.pi*t))*math.sin(a),h*t) for t in np.linspace(0,1,7)];w=6.283*r/n*.98
        v=[];f=[]
        for p in pts:
            rr=math.hypot(p[0],p[1])
            for q,k in((-1,0),(1,0),(1,.03),(-1,.03)):b=a+q*3.1416/n*.965;v.append(((rr-k)*math.cos(b),(rr-k)*math.sin(b),p[2]))
        for j in range(6):
            for k in range(4):f.append((j*4+k,j*4+(k+1)%4,j*4+4+(k+1)%4,j*4+4+k))
        o.append(Part(v,f,['#7a5c3e','#6d5137','#735539','#866747','#6b4f33'][i*7%5],smooth=False,mat='planks'))
    return o+[hoop(r*s+.004,z,.05) for s,z in((.885,.07),(.965,.25),(.965,.57),(.885,.75))]+[cyl(r*.82,.03,16,'#6b5239',mat='planks-').tr((0,0,h-.07)),cyl(r*.82,.02,16,DK).tr((0,0,.02))]
@bp
def b_barrel():return barrel_()+[cyl(.03,.05,8,'#c9a878').tr((0,.36,.42),(90,0,0)),cyl(r2=.02,r=.02,h=.03,seg=8,c=IR).tr((.1,.05,.8))]
@bp
def b_chest2():
    o=[box((1.18,.68,.46),'#5d3f2a',.03).tr((0,0,.31)),box((1.24,.74,.1),DK,.03).tr((0,0,.06))]
    v=[];f=[];n=9
    for x in(-.6,.6):
        for i in range(n+1):a=math.pi*i/n;v.append((x,-.36*math.cos(a),.55+.27*math.sin(a)))
    f=[(i,i+1,n+2+i,n+1+i) for i in range(n)]+[tuple(range(n+1))[::-1],tuple(range(n+1,2*n+2)),(0,n+1,2*n+1,n)]
    o.append(Part(v,f,'#6b4a30',smooth=False,mat='planks-'))
    for x in(-.44,0,.44):
        o.append(tube([(x,-.375*math.cos(a),.55+.285*math.sin(a)) for a in np.linspace(0,math.pi,14)],[.026]*14,IR,6,mat='metal'));o+=[box((.075,.03,.46),IR,.008,mat='metal').tr((x,y,.32)) for y in(-.35,.35)];o+=[nail(x,-.375,z,.016) for z in(.16,.3,.46)]
    o+=[box((1.2,.03,.05),IR,.008,mat='metal').tr((0,-.355,z)) for z in(.53,.13)]+[box((.2,.05,.22),GD,.02,mat='polish').tr((0,-.375,.5)),cyl(.018,.03,8,'#1c1a18').tr((0,-.395,.5),(90,0,0))]
    return o+[tube([(s*.62,-.1,.42),(s*.68,-.08,.36),(s*.69,0,.33),(s*.68,.08,.36),(s*.62,.1,.42)],[.014]*5,IR,7,mat='metal') for s in(-1,1)]
def jar(c,h=.2,r=.07):return [lathe([(.0,0),(r*.7,0),(r,h*.4),(r*.8,h*.75),(r*.5,h*.85),(r*.58,h),(r*.45,h)],12,c,cap=False,mat='gloss')]
@bp
def b_shelf():
    o=[box((.07,.36,1.9),POST,.015).tr((x,0,.95)) for x in(-.62,.62)]+[board((1.2,.36,.045)).tr((0,0,z)) for z in(.16,.62,1.08,1.54)]+[board((.2,.02,1.8),None,.006).tr((-.5+.2*i,.17,.95)) for i in range(6)]+[box((1.4,.42,.06),POST,.02).tr((0,0,1.91))]
    P=lambda q,x,z,y=0:[p.tr((x,y-.02,z)) for p in q]
    o+=P(jar('#8a4a2e'),-.45,.645)+P(jar('#5a6a4a',.16,.08),-.24,.645)+P(jar('#a87a4a',.24,.06),.42,.645)+[box((.28,.2,.16),LT,.02).tr((.12,0,.72))]
    o+=[box((.045,.2,.24),c,.006,mat='leather').tr((-.46+.052*i,0,1.225),(0,(6 if i==5 else 0),0)) for i,c in enumerate(['#7a3b2e','#3a4a52','#6d5a2e','#5a2e3a','#2e4a3a','#7a3b2e'])]+P(jar('#3a5a6a',.22,.075),.2,1.105)+P(jar('#c9b98a',.13,.07),.42,1.105)
    o+=[tube([(-.4,-.02,1.6),(.05,-.02,1.6)],[.05,.05],'#cbbd9a',10,mat='linen'),tube([(-.35,.05,1.69),(.0,.05,1.69)],[.045,.045],'#8a3b2e',10,mat='linen'),ell((.1,.1,.09),'#cbbd9a',10,7,mat='linen').tr((.36,0,1.64)),box((.5,.26,.22),'#6d5137',.03).tr((-.28,0,.295)),ell((.14,.12,.12),'#b8a070',10,7,mat='linen').tr((.3,0,.29))]
    return o
@bp
def b_well():
    o=[]
    for j in range(5):
        n=12
        for i in range(n):a=(i+(j%2)*.5)/n*6.283;o.append(box((.4,.26,.21),['#7d7f7c','#6f7271','#8a8b86','#757876'][int(U(0,4))],.045,mat='stone').tr((.76*math.cos(a),.76*math.sin(a),-.1+.2*j),(U(-2,2),U(-2,2),math.degrees(a)+90)))
    o+=[lathe([(.95,.78),(.95,.86),(.6,.86),(.6,.78)],24,LT,cap=False,smooth=False),cyl(.62,.02,20,'#16323a',mat='ice').tr((0,0,.28))]
    o+=[box((.13,.13,2.1),POST,.02).tr((x,0,1.2)) for x in(-.86,.86)]+[tube([(-.98,0,1.75),(1.1,0,1.75)],[.06,.06],LT,10,mat='planks-'),tube([(1.08,0,1.75),(1.14,0,1.75),(1.14,0,1.5),(1.28,0,1.5)],[.02]*4,IR,7,mat='metal')]
    o+=[lathe([(.075,0),(.075,.34)],10,'#b8a070',mat='linen').tr((-.17,0,1.75),(0,90,0)),tube([(0,-.07,1.75),(0,-.07,1.12)],[.012,.012],'#b8a070',5,mat='linen')]+[p.tr((0,-.07,.86)) for p in [lathe([(.1,0),(.135,.22),(.12,.22),(.09,.02)],12,'#6d5137',mat='planks'),hoop(.112,.05,.025),hoop(.128,.16,.025),tube([(-.13,0,.22),(0,0,.32),(.13,0,.22)],[.01]*3,IR,5,mat='metal')]]
    for s in(-1,1):
        for i in range(5):o.append(box((.42,.72,.045),['#6b4f33','#5d452d','#775a3b'][i%3],.012).tr((-.84+.42*i,s*.32,2.33),(s*-34,0,0)))
    return o+[box((2.2,.1,.09),POST,.02).tr((0,0,2.55))]+[ell((.16,.1,.03),'#6b7f3d',8,5,mat='moss').tr((U(-.7,.7),-.35,2.36),(34,0,0)) for _ in range(3)]
@bp
def b_rack():
    o=[box((.1,.1,1.5),POST,.02).tr((x,.1,.75)) for x in(-.72,.72)]+[box((.12,.55,.08),POST,.02).tr((x,0,.05)) for x in(-.72,.72)]+[box((1.6,.09,.09),LT,.02).tr((0,.06,z)) for z in(1.3,.42)]
    sw=[p.tr((-.5,-.04,1.2),(172,0,0)) for p in M['w_sword_iron']()];sp=[p.tr((.0,-.05,.85),(-4,0,0)) for p in M['w_spear_iron']()];ax=[p.tr((.48,-.05,.55),(-6,0,0)) for p in M['w_axe_iron']()]
    return o+sw+sp+ax+[nail(x,.0,1.32,.02) for x in(-.56,-.44,-.05,.05,.43,.53)]
@bp
def b_woodpile():
    o=[box((.1,.1,1.25),POST,.02).tr((x,y,.6)) for x in(-.86,.86) for y in(-.2,.2)]+[box((1.85,.08,.08),POST).tr((0,y,.06)) for y in(-.2,.2)];r=np.random.default_rng(9);z=.17;j=0
    while z<1.12:
        x=-.74+(j%2)*.085
        while x<.78:
            q=r.uniform(.068,.092);o+=[tube([(x,-.3+r.uniform(-.03,.03),z),(x,.3+r.uniform(-.03,.03),z)],[q,q],['#5f4a35','#4a3a2c','#6b6257','#54412f'][int(r.integers(4))],9,mat='bark')];y0=o[-1].v[:,1].min();o.append(cyl(q*.9,.004,9,['#c9a878','#b8935f','#d2b58a'][int(r.integers(3))]).tr((x,y0-.001,z),(90,0,0)));x+=.17
        z+=.15;j+=1
    for i in range(5):o.append(box((.42,.86,.04),WD[i%4],.01).tr((-.84+.42*i,0,1.3),(-9,0,0)))
    return o
@bp
def b_bench():return [board((1.7,.17,.06),None,.02,mat='planks-').tr((0,-.1+.19*i,.45)) for i in range(2)]+[beam((x,-.17,0),(x*.94,-.08,.43),.07) for x in(-.68,.68)]+[beam((x,.27,0),(x*.94,.17,.43),.07) for x in(-.68,.68)]+[box((1.3,.05,.07),POST).tr((0,.04,.2)),ell((.32,.2,.03),'#8a6240',12,6,mat='fur').tr((-.42,0,.495)),ell((.32,.2,.03),'#8c8d90',12,6,mat='fur').tr((.42,0,.495))]
@bp
def b_armchair():
    o=[box((.62,.58,.08),'#5d3f2a',.02).tr((0,0,.42)),ell((.29,.26,.05),'#7a3b2e',14,8,mat='cloth').tr((0,-.01,.475))]+[box((.09,.09,.95 if y<0 else 1.35),POST,.02).tr((x,y,(.47 if y<0 else .67)-(.12 if y<0 else 0))) for x in(-.3,.3) for y in(-.27,.27)]
    o+=[box((.1,.62,.06),LT,.025).tr((x,-.02,.72)) for x in(-.3,.3)]+[ell((.06,.07,.05),LT,9,6,mat='planks').tr((x,-.33,.72)) for x in(-.3,.3)]
    o+=[board((.13,.045,.72),None,.015).tr((-.21+.14*i,.27,.84)) for i in range(4)]+[box((.72,.07,.13),'#5d3f2a',.03).tr((0,.27,1.24))]
    return o+[tube([(s*.1,.27,1.28),(s*.3,.27,1.36),(s*.42,.27,1.5),(s*.4,.27,1.62)],[.035,.03,.022,.006],'#e6dec8',8,mat='bone') for s in(-1,1)]+[cyl(.05,.02,12,GD,mat='polish').tr((0,.235,1.24),(90,0,0)),ell((.27,.035,.33),'#8c8d90',12,8,mat='fur').tr((0,.235,.88))]
@bp
def b_lamp():
    o=[lathe([(.055,-.4),(.055,1.9),(.045,2.15)],9,POST,mat='planks'),beam((0,0,2.0),(0,-.5,2.08),.07),beam((0,0,1.6),(0,-.3,2.03),.05),tube([(0,-.44,2.05),(0,-.44,1.95)],[.009,.009],IR,5,mat='metal')]
    L=[box((.24,.24,.03),IR,.008,mat='metal').tr((0,0,.0)),lathe([(.17,.3),(.05,.42),(.02,.45)],4,IR,smooth=False,mat='metal').tr(rot=(0,0,45)),box((.15,.15,.24),'#ffd48a',.01,glow=True).tr((0,0,.15))]+[box((.022,.022,.3),IR,.004,mat='metal').tr((x,y,.15)) for x in(-.1,.1) for y in(-.1,.1)]
    return o+[p.tr((0,-.44,1.5)) for p in L]
@bp
def b_brazier():
    o=[lathe([(.02,.72),(.2,.74),(.34,.86),(.4,1.0),(.38,1.0),(.3,.88),(.16,.8)],16,'#3d4246',cap=False,mat='metal'),hoop(.385,.985,.035,IR,20,.02)]+[tube([(.3*math.cos(a),.3*math.sin(a),.88),(.2*math.cos(a),.2*math.sin(a),.45),(.36*math.cos(a),.36*math.sin(a),0)],[.024]*3,IR,7,mat='metal') for a in(.5,2.6,4.7)]+[hoop(.2,.43,.025,IR,16,.015)]
    return o+[rock(U(.05,.08),['#26262a','#3a2a22'][i%2],1,.3,(1,1,.8),i).tr((.24*math.cos(i*2.4)*(i/14)**.5,.24*math.sin(i*2.4)*(i/14)**.5,.92)) for i in range(14)]+[p.tr((0,0,.9)) for p in fire(0,.75)]
@bp
def b_rug2():
    o=[box((1.9,1.25,.018),'#7a2e2a',.004,mat='linen').tr((0,0,.012)),box((1.7,1.05,.02),'#c9a85a',.004,mat='linen').tr((0,0,.013)),box((1.62,.97,.022),'#7a2e2a',.004,mat='linen').tr((0,0,.014))]
    for i in range(5):
        for s in(1,.55):o.append(box((.2*s,.2*s,.024+.002*(s<1)),'#c9a85a' if s==1 else '#2e4a5a',.002,mat='linen').tr((-.62+.31*i,0,.015),(0,0,45)))
    for i in range(9):
        for y in(-.36,.36):o.append(box((.075,.075,.025),['#2e4a5a','#d8cfa8'][i%2],.002,mat='linen').tr((-.64+.16*i,y,.015),(0,0,45)))
    return o+[box((.012,.09,.008),'#d8cfa8',0,mat='linen').tr((x,.0,.01),(0,0,90)).tr((0,-.6+.05*k,0)) for x in(-.99,.99) for k in range(25)]
@bp
def b_idol():
    o=[tube([(0,0,-.4),(0,0,.4),(0,.01,1.1),(0,0,1.75),(0,0,2.1)],[.24,.235,.22,.2,.13],DK,12,mat='planks'),rock(.34,'#6f7271',2,.15,(1.2,1.2,.35),4,mat='stone').tr((0,0,.02))]
    o+=[box((.34,.12,.07),LT,.02).tr((0,-.17,1.62)),box((.08,.12,.26),LT,.02).tr((0,-.2,1.46))]+[ell((.045,.03,.03),'#1c1613',8,6).tr((s*.085,-.2,1.54)) for s in(-1,1)]+[box((.2,.06,.035),'#1c1613',.01).tr((0,-.2,1.26))]
    o+=[tube([(s*.05,-.2,1.33),(s*.15,-.2,1.28),(s*.17,-.19,1.05),(s*.06,-.2,.92)],[.03,.03,.025,.01],LT,7,mat='planks') for s in(-1,1)]+[tube([(s*.21,-.02,1.1),(s*.24,-.12,.85),(s*.1,-.22,.72)],[.05,.045,.04],DK,8,mat='planks') for s in(-1,1)]
    return o+[tube([(.225*math.cos(a),.225*math.sin(a),z+.02*math.sin(a*4)) for a in np.linspace(0,6.283,26)],[.014]*26,c,5,mat='cloth') for z,c in((.55,'#8a3b2e'),(.6,'#c9a85a'),(1.9,'#8a3b2e'))]+[lathe([(.17,2.02),(.2,2.05),(.15,2.16),(.02,2.3)],12,LT,mat='planks')]
@bp
def b_flowers():
    o=[p.tr(sc=(1.05,1.05,.55)) for p in barrel_(.36,.8)]+[cyl(.29,.03,14,'#3a2a1e',mat='moss').tr((0,0,.38))];r=np.random.default_rng(2)
    o.append(leaves((0,0,.5),(.33,.33,.14),150,.13,'#3f6a2a','#8ab04a',3))
    for i in range(16):
        a=i*2.4;q=.3*((i+.5)/16)**.5;c=['#d8503a','#f0c23a','#e8e0f0','#b06ad0','#e88aa8'][i%5];h=.62+r.uniform(-.06,.1);P=(q*math.cos(a),q*math.sin(a),h);o.append(tube([(P[0]*.7,P[1]*.7,.4),P],[.008,.006],'#4f7a3a',4,mat='leaf'))
        for k in range(5):o.append(ell((.035,.02,.01),c,6,4,mat='leaf').tr((.035,0,0)).tr((0,0,0),(0,-18,k*72)).tr(P))
        o.append(ell(.014,'#e0b23a',6,4).tr((P[0],P[1],P[2]+.006)))
    return o
@bp
def b_loom():
    o=[beam((x,.12,0),(x,-.02,1.75),.09) for x in(-.7,.7)]+[beam((x,-.32,0),(x,.02,.8),.06) for x in(-.7,.7)]+[tube([(-.82,-.03,1.7),(.82,-.03,1.7)],[.05,.05],LT,10,mat='planks-'),tube([(-.74,.03,.95),(.74,.03,.95)],[.022,.022],LT,8,mat='planks-')]
    o+=[box((1.15,.012,.62),'#8a3b2e',.003,mat='linen').tr((0,-.005,1.36),(-4.6,0,0))]+[box((1.15,.016,.05),c,.003,mat='linen').tr((0,-.002-.0*i,1.2+.12*i),(-4.6,0,0)) for i,c in enumerate(['#c9a85a','#2e4a5a','#d8cfa8'])]
    for i in range(24):o.append(tube([(-.56+.049*i,.03,1.06),(-.56+.049*i,.07,.36)],[.004,.004],'#d8cfa8',4,mat='linen'))
    return o+[lathe([(.02,0),(.045,.02),(.045,.06),(.02,.08)],9,'#8a7a6a',mat='stone').tr((-.5+.2*i,.075,.28)) for i in range(6)]+[ell(.08,c,9,7,mat='linen').tr((x,-.36,.08)) for x,c in((-.3,'#8a3b2e'),(-.12,'#c9a85a'),(.08,'#2e4a5a'))]
@bp
def b_drying():
    o=[beam((x+s*.26,s*.0+k*.3,0),(x,0,1.62),.06) for x in(-.85,.85) for s,k in((0,-1),(0,1))]+[tube([(-1.02,0,1.6),(1.02,0,1.6)],[.032,.03],LT,8,mat='bark'),tube([(-.98,-.13,1.2),(.98,-.13,1.2)],[.022,.022],LT,8,mat='bark')]
    for i in range(6):
        x=-.68+.27*i;c=['#a9b8bf','#b58a6a','#9aa8a0'][i%3];o+=[ell((.028,.06,.19),c,9,8,mat='scale').tr((x,-.13,.98)),Part([(x,-.13,.8),(x-.0,-.19,.7),(x,-.07,.7)],[(0,1,2),(2,1,0)],c,smooth=False,mat='scale'),tube([(x,-.13,1.2),(x,-.13,1.14)],[.005,.005],'#c9b98a',4)]
    v=[(-.55,0,0),(-.2,0,.02),(.2,0,.02),(.5,0,0),(.42,0,-.35),(.55,0,-.62),(.3,0,-.55),(.0,0,-.7),(-.3,0,-.55),(-.58,0,-.62),(-.44,0,-.35)]
    return o+[Part([(a,b+.05,c+1.58) for a,b,c in v]+[(a,b+.075,c+1.58) for a,b,c in v],[tuple(range(11)),tuple(range(11,22))[::-1]]+[(i,(i+1)%11,11+(i+1)%11,11+i) for i in range(11)],'#8a6240',smooth=False,mat='fur')]
@bp
def b_barr():
    o=[beam((-.95,.25,-.1),(-.45,-.35,1.35),.11),beam((-.95,-.3,-.1),(-.5,.3,1.3),.1),beam((.95,.25,-.1),(.45,-.35,1.35),.11),beam((.95,-.3,-.1),(.5,.3,1.3),.1)]+[board((2.1,.05,.2),None,.015,mat='planks-').tr((U(-.04,.04),-.1+.04*(i%2),.35+.3*i),(0,U(-5,5),U(-2,2))) for i in range(4)]
    return o+[lathe([(.045,0),(.035,.75),(0,1.0)],7,WD[i%4]).tr((-.8+.32*i,.1,.2),(48,0,U(-8,8))) for i in range(6)]+[nail(x,-.15,.35+.3*i,.016) for i in range(4) for x in(-.7,.7)]
@bp
def w_shovel():return [tube([(0,0,-.18),(0,.006,.3),(0,0,.8)],[.02,.021,.02],'#7a5c3e',9,mat='planks'),tube([(-.09,0,-.2),(.09,0,-.2)],[.02,.02],LT,8,mat='planks-'),lathe([(.028,.74),(.03,.86)],10,IR,mat='metal'),
    Part([(-.1,.01,.86),(.1,.01,.86),(.115,-.005,1.0),(.085,-.03,1.14),(0,-.05,1.22),(-.085,-.03,1.14),(-.115,-.005,1.0),(0,.035,.86),(0,.02,1.0),(0,-.02,1.14)],[(0,7,8,6),(7,1,2,8),(6,8,9,5),(8,2,3,9),(5,9,4),(9,3,4),(6,8,7,0),(8,2,1,7),(5,9,8,6),(9,3,2,8),(4,9,5),(4,3,9)],'#8f99a3',mat='polish')]
@bp
def i_soil():return [rock(.17,'#4a3626',2,.35,(1.2,1.1,.6),3,mat='plain').tr((0,0,.06)),rock(.09,'#5a4430',1,.4,(1,1,.7),5,mat='plain').tr((.15,.08,.04)),rock(.07,'#3f2d20',1,.4,(1,1,.7),7,mat='plain').tr((-.14,-.1,.04))]
if __name__=='__main__':
    for n in(A or B):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=regem(B[n](),n) if n[:2]!='b_' else B[n]();to_mesh(P,n,True,14 if len(P)>30 else 20,1.2 if n[:2]=='b_' else .5);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
