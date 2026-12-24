# Руины и растения 1.5: python3 ruins.py [имя ...]. Перёд модели: -y (в игре +z)
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0]);A=sys.argv[1:];sys.argv=sys.argv[:1]
import props
from props import *
from builds2 import beam,board,LT,DK,IR
B={}
def rp(f):B[f.__name__]=f;return f
ST=['#7d7f7c','#6f7271','#8a8b86','#757876','#666a68','#82807a'];LG=['#6b5239','#5d452d','#6b4f35','#5a4330','#735539'];BR=['#8a5a44','#7a4c3a','#96664d','#6d4434']
R_=lambda s:np.random.default_rng(s)
def wall(a,b,top,t=.5,s=1,holes=(),c=ST,m='stone',cw=(.42,.85),ch=(.28,.42),moss=.16,z0=-1.):
    """каменная кладка от a до b; top(u) высота по длине; holes: (u0,u1,z0,z1) в метрах"""
    q=R_(s);a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);d=(b-a)/L;ang=math.degrees(math.atan2(d[1],d[0]));o=[];z=z0;row=0
    while z<9:
        hh=q.uniform(*ch) if z>-.05 else .5;u=-q.uniform(0,.3);any_=False
        while u<L:
            w=q.uniform(*cw)*(1.25 if z<0 else 1);u0,u1=max(0,u),min(L,u+w);u+=w
            if u1-u0<.12:continue
            m_=(u0+u1)/2;zc=z+hh/2
            if zc>top(m_)+q.uniform(-.12,.12):continue
            any_=True;sk=False
            for h in holes:
                if h[2]<zc<h[3] and u1>h[0]+.02 and u0<h[1]-.02:
                    if u0<h[0]-.14:u1=h[0]
                    elif u1>h[1]+.14:u0=h[1]
                    else:sk=True
            if sk:continue
            m_=(u0+u1)/2;p=a+d*m_+np.array([-d[1],d[0]])*q.uniform(-.03,.03);o.append(box((u1-u0-.02,t+q.uniform(-.05,.05),hh-.02),c[int(q.integers(len(c)))],.035,mat=m).tr((p[0],p[1],zc),(q.uniform(-1.2,1.2),q.uniform(-1.2,1.2),ang+q.uniform(-1.6,1.6))))
            if z>.2 and q.random()<moss and zc+hh>top(m_)-.25:o.append(ell((min(.5,(u1-u0)*.55),t*.52,.07),'#5f7440',9,5,mat='moss').tr((p[0],p[1],z+hh-.02),(0,0,ang)))
        if not any_ and z>.5:break
        z+=hh;row+=1
    return o
def rubble(cx,cy,r,n,s=1,c=ST,h=.3,m='stone'):
    q=R_(s);o=[]
    for i in range(n):
        a=q.uniform(0,6.28);d=r*math.sqrt(q.random());k=q.uniform(.4,1)
        o.append(box((q.uniform(.25,.6)*k,q.uniform(.2,.45)*k,q.uniform(.18,.34)*k),c[int(q.integers(len(c)))],.03,mat=m).tr((cx+d*math.cos(a),cy+d*math.sin(a),h*(1-d/r)*q.uniform(.3,1)+.04),(q.uniform(-40,40),q.uniform(-40,40),q.uniform(0,180))))
    return o
def logs(a,b,n,s=1,holes=(),r=.13,over=.28,c=LG,top=None,char=0):
    """бревенчатая стена: n венцов, прорези holes (u0,u1,z0,z1)"""
    q=R_(s);a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);d=(b-a)/L;o=[]
    for i in range(n):
        z=.14+i*r*1.86;seg=[(-over,L+over)]
        if top:
            e=top(z)
            if e<=.2:continue
            seg=[(-over,min(L+over,e+q.uniform(-.25,.25)))]
        for h in holes:
            if h[2]<z<h[3]:
                n_=[]
                for u,v in seg:
                    if h[0]>u:n_.append((u,min(v,h[0])))
                    if h[1]<v:n_.append((max(u,h[1]),v))
                seg=[x for x in n_ if x[1]-x[0]>.1]
        for u,v in seg:
            k=max(3,int((v-u)/.9)+2);C=c[int(q.integers(len(c)))];pts=[(*(a+d*(u+(v-u)*t)+np.array([-d[1],d[0]])*q.uniform(-.012,.012)),z+q.uniform(-.008,.008)) for t in np.linspace(0,1,k)]
            t_=tube(pts,[r*q.uniform(.95,1.04) for _ in pts],C,11,mat='planks-');o.append(t_)
            if char:t_.grad('#1c1816',char-1.0,char+.4)
            for e,sg in((u,-1),(v,1)):   # светлый торец
                p=a+d*(e+sg*.004);o.append(ell((.012,r*.93,r*.93),'#a98a5c' if not char else '#3a322c',11,6,mat='planks').tr((p[0],p[1],z),(0,0,math.degrees(math.atan2(d[1],d[0])))))
    return o
def floor_(w,d,s=1,gaps=.06,z=.0):
    q=R_(s);o=[];x=-w/2
    while x<w/2-.05:
        k=min(q.uniform(.2,.28),w/2-x)
        if q.random()>gaps:o.append(box((k-.012,d,.06),WD[int(q.integers(4))],.01).tr((x+k/2,0,z+q.uniform(-.006,.006)),(q.uniform(-.4,.4),0,q.uniform(-.2,.2))))
        x+=k
    return [p.tr((0,0,.055)) for p in o]+[box((w,d,.9),'#4a3b2b',.02,mat='plain').tr((0,0,z-.43))]
def stove(x,y,rz=0,h=2.9):
    o=[box((1.5,1.5,.95),'#c9c0ae',.05,mat='concrete').tr((0,0,.47)),box((1.6,1.6,.12),'#b4aa97',.03,mat='concrete').tr((0,0,1.0)),box((1.35,.95,.6),'#c9c0ae',.05,mat='concrete').tr((0,.2,1.34)),box((.5,.5,h-1.6),'#bfb5a2',.03,mat='concrete').tr((.3,.4,1.6+(h-1.6)/2)),box((.62,.62,.12),BR[0],.02,mat='stone').tr((.3,.4,h)),
       box((.62,.1,.5),'#17120f',.02,mat='plain').tr((-.15,-.74,.55)),box((.8,.12,.09),BR[1],.02,mat='stone').tr((-.15,-.77,.85)),box((.7,.3,.07),BR[2],.02,mat='stone').tr((-.15,-.86,.24))]+[box((.24,.05,.1),BR[i%4],.01,mat='stone').tr((-.5+.28*i,-.76,.98)) for i in range(5)]+[ell((.05,.03,.03),'#ff7a3a',6,4,glow=True).tr((-.3+.12*i,-.79,.36)) for i in range(3)]
    return [p.tr((x,y,0),(0,0,rz)) for p in o]
def bed(x,y,rz=0):
    o=[box((.95,2.,.1),WD[0],.02).tr((0,0,.36)),box((.95,.08,.85),WD[1],.02).tr((0,.98,.42)),box((.95,.08,.6),WD[1],.02).tr((0,-.98,.3)),box((.86,1.82,.16),'#b9a77e',.06,mat='linen').tr((0,0,.48)),box((.9,1.15,.07),'#7a3b32',.03,mat='linen').tr((0,-.32,.58)),ell((.32,.2,.09),'#cfc4a6',10,6,mat='linen').tr((0,.7,.6))]
    return [p.tr((x,y,0),(0,0,rz)) for p in o]
def shelf(x,y,rz=0,z=1.35,s=1):
    q=R_(s);o=[box((1.5,.28,.05),WD[2],.01).tr((0,0,z)),box((1.5,.28,.05),WD[2],.01).tr((0,0,z+.42))]+[box((.05,.26,.5),WD[1],.01).tr((k*.7,0,z+.2)) for k in(-1,1)]
    for j in range(2):
        for i in range(5):
            c=['#8a5a44','#6f7f6a','#a98a5c','#5b6f7d'][int(q.integers(4))];r=q.uniform(.05,.085);o.append(lathe([(r*.7,0),(r,.05),(r*.9,.12),(r*.5,.17),(r*.55,.2)],10,c,mat='gloss').tr((-.55+.27*i,0,z+.03+.42*j)))
    return [p.tr((x,y,0),(0,0,rz)) for p in o]
H_=2.68
# --- 1. изба, в неё можно войти: сени, печь, постель; крыша отдельной моделью
@rp
def q_house():
    W,D=7.2,5.6;o=floor_(W-.1,D-.1,3)+wall((-W/2,-D/2),(W/2,-D/2),lambda u:.1,.62,2,((1.2,3.0,-.3,.3),))+wall((-W/2,D/2),(W/2,D/2),lambda u:.1,.62,3)+wall((-W/2,-D/2),(-W/2,D/2),lambda u:.1,.62,4)+wall((W/2,-D/2),(W/2,D/2),lambda u:.1,.62,5)
    n=11;d=(1.2,2.9,-1,2.15)
    o+=logs((-W/2,-D/2),(W/2,-D/2),n,1,(d,(4.7,5.8,1.0,1.95)))+logs((-W/2,D/2),(W/2,D/2),n,2,((4.8,5.9,1.0,1.95),))+logs((-W/2,-D/2),(-W/2,D/2),n,3,((2.4,3.4,1.0,1.95),))+logs((W/2,-D/2),(W/2,D/2),n,4,((2.2,3.3,1.0,1.95),))
    x0=-W/2
    o+=[box((.16,.42,2.3),POST,.03).tr((x0+u,-D/2,1.05)) for u in(1.14,2.96)]+[box((2.1,.44,.18),POST,.03).tr((x0+2.05,-D/2,2.22))]
    o+=[p.tr((x0+1.2,-D/2-.05,0),(0,0,-112)) for p in [board((.27,.06,2.08),WD[i%4]).tr((.15+.28*i,0,1.08)) for i in range(5)]+[box((1.4,.03,.1),IR,.01,mat='metal').tr((.72,-.045,z)) for z in(.45,1.7)]]   # распахнутая дверь
    for a,b,rz in((4.7+x0,-D/2,0),(4.8+x0,D/2,0)):o+=[box((1.2,.36,.09),DK,.02).tr((a+.55,b,z)) for z in(.98,1.98)]+[box((.05,.06,.95),DK,.01).tr((a+.55,b,1.48))]
    for sx,yy in((-1,-D/2+2.9),(1,-D/2+2.75)):o+=[box((.36,1.2,.09),DK,.02).tr((sx*W/2,yy,z)) for z in(.98,1.98)]
    o+=logs((1.0,D/2),(1.0,.7),n,7,(),.11,0)      # перегородка
    o+=stove(-2.55,1.75,0,3.9)+bed(2.7,1.5)+shelf(-.4,D/2-.32,0,1.4,3)+shelf(W/2-.32,-1.1-.8,-90,1.4,8)
    o+=[box((1.5,.85,.07),WD[2],.02).tr((2.0,-1.55,.78))]+[box((.09,.09,.76),POST,.01).tr((2.0+a*.62,-1.55+b*.32,.38)) for a in(-1,1) for b in(-1,1)]+[box((1.4,.32,.06),WD[1],.02).tr((2.0,-2.2,.45))]+[box((.08,.28,.44),POST,.01).tr((2.0+a*.55,-2.2,.22)) for a in(-1,1)]
    o+=[lathe([(.09,0),(.13,.06),(.12,.1),(.105,.08)],12,'#8a5a44',mat='gloss').tr((1.7,-1.5,.82)),lathe([(.035,0),(.04,.02),(.03,.16),(.0,.17)],9,'#e8dcb8',mat='gloss').tr((2.3,-1.45,.82))]
    o+=[box((1.8,1.2,.02),'#6d3328',.005,mat='linen').tr((-.9,-.9,.045),(0,0,6)),box((1.5,.9,.022),'#a5803f',.005,mat='linen').tr((-.9,-.9,.047),(0,0,6))]
    o+=[beam((-W/2-.3,y,H_),(W/2+.3,y,H_),.2,DK) for y in(-1.4,1.4)]+[box((1.8,.7,.16),ST[i],.04,mat='stone').tr((x0+2.05,-D/2-.65-.45*i,-.02-.09*i)) for i in range(2)]
    return o
@rp
def q_house_roof():
    W,D=7.2,5.6;o=[];q=R_(4);up=1.95;hw=D/2+.55;L=math.hypot(hw,up);an=math.degrees(math.atan2(up,hw))
    o+=[beam((x,s*hw,H_-.32),(x,0,H_-.32+up+.1),.13,DK) for x in np.linspace(-W/2-.3,W/2+.3,8) for s in(-1,1)]+[beam((-W/2-.45,0,H_-.25+up),(W/2+.45,0,H_-.25+up),.16,DK)]
    for s in(-1,1):
        for r in range(9):
            x=-W/2-.5
            while x<W/2+.5:
                w=q.uniform(.26,.4);t=(r+.5)/9;cx=x+w/2;x+=w
                if s==-1 and (cx-2.5)**2/1.7+(t-.45)**2*14<.8+q.uniform(-.2,.2):continue   # провал
                if q.random()<.025:continue
                y=s*hw*(1-t);z=H_-.32+up*t+.16+.05*(r%2)*0;o.append(box((w-.02,L/9*1.35,.05),['#6b5a45','#5c4d3b','#75644c','#52463a','#66604a'][int(q.integers(5))],.01,mat='planks').tr((cx,y,z),(s*-an*-1*-1 if 0 else -s*an+(-s)*3.,q.uniform(-1.5,1.5),q.uniform(-2,2))))
                if q.random()<.12:o.append(ell((.3,.24,.05),'#5f7440',9,5,mat='moss').tr((cx,y,z+.035),(-s*an,0,0)))
    o+=[tube([(-W/2-.5,0,H_-.1+up),(0,0,H_-.13+up),(W/2+.5,0,H_-.1+up)],[.11]*3,LG[0],9,mat='planks-')]
    for sx in(-1,1):   # фронтоны
        for i in range(17):
            y=-hw+.3+i*(2*hw-.6)/16;hh=up*(1-abs(y)/hw)-.02
            if hh>.12:o.append(box((.05,.34,hh),WD[i%4],.01).tr((sx*(W/2+.02),y,H_-.2+hh/2)))
    return o
# --- 2. сгоревшая изба: печь с трубой, головешки
@rp
def q_burnt():
    W,D=6.4,5.2;t1=lambda k,m:(lambda z:max(0,k-z*m));o=floor_(W-.3,D-.3,9,.45,-.02)
    for p in o[:-1]:p.grad('#1c1816',-2,.5)
    o+=wall((-W/2,-D/2),(W/2,-D/2),lambda u:.12,.55,12,((2.4,4.0,-.3,.5),))+wall((-W/2,D/2),(W/2,D/2),lambda u:.12,.55,13)+wall((-W/2,-D/2),(-W/2,D/2),lambda u:.12,.55,14)+wall((W/2,-D/2),(W/2,D/2),lambda u:.12,.55,15)
    o+=logs((-W/2,-D/2),(W/2,-D/2),4,21,((2.4,4.0,-1,3),),char=.9,top=t1(6.6,2.5))+logs((-W/2,D/2),(W/2,D/2),9,22,((3.4,4.5,1.0,1.9),),char=1.2,top=t1(6.6,2.3))+logs((-W/2,D/2),(-W/2,-D/2),8,23,char=1.1,top=t1(5.6,2.2))+logs((W/2,D/2),(W/2,-D/2),4,24,char=.8,top=t1(4.4,3.))
    o+=stove(-1.9,1.5,0,4.3)+rubble(-1.7,.2,.9,14,3,BR,.25)
    o+=[beam(a,b,.17,'#241f1c') for a,b in(((-2.6,-2.0,.1),(1.2,1.9,1.5)),((2.9,-1.6,.12),(.4,1.2,.3)),((2.8,2.4,2.0),(1.0,-.6,.12)),((-3.,-2.4,1.0),(-1.2,-1.2,.1)))]
    o+=[ell((.8,.6,.09),'#2b2724',12,5,mat='plain').tr((x,y,0)) for x,y in((1.4,.4),(-.3,-1.2),(2.2,-1.4))]+[rock(.1,'#1c1816',1,.4,(1,1,.7),i,mat='bark').tr((U(-2.6,2.6),U(-2,1.2),.06)) for i in range(16)]
    return o
# --- 3. сторожевая башня: круглая, пролом спереди, лестница внутри
@rp
def q_tower():
    o=[];q=R_(31);R=2.9;n=20
    for r in range(-2,17):
        hh=.36;z=r*hh
        for i in range(n):
            a=(i+.5*(r%2))/n*6.283;f=((a+math.pi/2+math.pi)%6.283)-math.pi   # 0 = перёд
            top=5.6-3.6*max(0,1-abs(f)/1.5)+.7*math.sin(a*3)
            if z>top+q.uniform(-.3,.3) or (abs(f)<.42 and z<2.2):continue
            if z>1.2 and z<2.0 and i in(3,9):continue
            if 3.6<z<4.4 and i in(2,7,11):continue
            c=ST[int(q.integers(6))];o.append(box((2*math.pi*R/n*.99,.62+q.uniform(-.05,.05),hh-.015),c,.035,mat='stone').tr((R*math.cos(a),R*math.sin(a),z+hh/2),(q.uniform(-1,1),q.uniform(-1,1),math.degrees(a)+90+q.uniform(-1.5,1.5))))
            if z+hh>top-.2 and q.random()<.4:o.append(ell((.42,.3,.07),'#5f7440',9,5,mat='moss').tr((R*math.cos(a),R*math.sin(a),z+hh),(0,0,math.degrees(a)+90)))
    for i in range(12):   # ступени по стене
        a=-.35+i*.24;o.append(box((.95,.36,.13),ST[i%6],.03,mat='stone').tr((2.15*math.cos(a),2.15*math.sin(a),.2+.27*i),(0,0,math.degrees(a))))
    o+=[beam((-2.5,1.0,3.4),(2.4,1.3,3.45),.2,DK),beam((-2.6,-.1,3.4),(1.2,.9,.4),.18,DK)]+[board((.26,1.7,.05),None).tr((-1.6+.3*i,1.5,3.55),(0,0,U(-5,5))) for i in range(6)]
    o+=[cyl(2.62,.05,24,'#5c5b57',mat='stone').tr((0,0,-.05)),cyl(2.6,1.,20,'#5c5b57',mat='stone').tr((0,0,-1.05))]+rubble(-2.6,-3.5,1.0,20,7,h=.5)+rubble(2.5,-3.3,.8,12,17,h=.4)+rubble(-1.5,1.2,.6,8,8)
    return o
# --- 4. мельница: каменный низ, сорванная шапка, крыло на земле
@rp
def q_mill():
    o=[];q=R_(41);n=8;R0=2.8
    for r in range(-2,9):
        z=r*.34;R=R0-.05*r
        for i in range(n):
            a=i/n*6.283;w=2*R*math.tan(math.pi/n);f=((a+math.pi/2+math.pi)%6.283)-math.pi
            for k in range(3):
                if abs(f)<.3 and k==1 and z<2.1:continue
                if abs(f)<.3 and z<2.1 and k!=1:ww=w/3-.4
                else:ww=w/3
                u=(k-1)*w/3*(1.24 if abs(f)<.3 and z<2.1 else 1);o.append(box((ww-.01,.5,.33),ST[int(q.integers(6))],.03,mat='stone').tr((R*math.cos(a)-u*math.sin(a),R*math.sin(a)+u*math.cos(a),z+.17),(0,0,math.degrees(a)+90)))
    for i in range(n):   # дощатый верх, часть сорвана
        a=i/n*6.283;f=((a+math.pi/2+math.pi)%6.283)-math.pi
        for k in range(6):
            t=(k-2.5)/6;L=q.uniform(1.6,2.9) if i in(0,1,2) else 2.9
            if i in(6,5) and q.random()<.6:continue
            w0=2*2.4*math.tan(math.pi/n);w1=w0*.72;p0=np.array([2.38*math.cos(a)-t*w0*math.sin(a),2.38*math.sin(a)+t*w0*math.cos(a),3.0]);p1=np.array([1.72*math.cos(a)-t*w1*math.sin(a),1.72*math.sin(a)+t*w1*math.cos(a),5.9]);p1=p0+(p1-p0)*L/2.9;d=p1-p0;g=np.linalg.norm(d)
            P=box((w0/6-.01,.05,g),['#75644c','#66583f','#7a6142','#5c4d3b'][int(q.integers(4))],.01,mat='planks');P.tr((0,0,g/2),(0,0,0));P.tr((0,0,0),(math.degrees(math.atan2(2.38-1.72,2.9)),0,0));P.tr(p0,(0,0,math.degrees(a)+90));o.append(P)
        o.append(beam((2.42*math.cos(a-.39),2.42*math.sin(a-.39),2.9),(1.72*math.cos(a-.39),1.72*math.sin(a-.39),5.95),.15,DK))
    o+=[beam((0,.4,5.6),(0,-2.9,5.85),.26,DK),lathe([(.32,0),(.36,.1),(.3,.3)],12,DK,mat='planks').tr((0,-2.75,5.84),(90,0,0))]
    def sail(L,broken=0):
        k=[beam((0,0,0),(0,0,L),.12,LT)]+[beam((-.05,0,.8+.4*i),(.95,0,.8+.4*i),.045,WD[i%4]) for i in range(int((L-.9)/.4)) if not(broken and i%3==1)]+[beam((.95,0,.8),(.95,0,L-.3),.05,WD[1])]
        return k+[box((.8,.012,1.3),'#b9ad8e',.003,mat='linen').tr((.5,.03,1.6),(3,0,1))]
    for a,L in((25,4.2),(115,2.4),(205,3.4)):o+=[p.tr((0,0,0),(0,a,0)).tr((0,-2.95,5.86)) for p in sail(L,L<4)]
    o+=[p.tr((0,0,0),(-82,0,35)).tr((3.6,-3.4,.12)) for p in sail(4.2,1)]
    o+=[lathe([(.75,0),(.8,.06),(.78,.26),(.12,.28)],22,'#8a8b86',mat='stone').tr((1.0,1.1,.1)),lathe([(.72,0),(.76,.06),(.74,.24),(.12,.25)],22,'#757876',mat='stone').tr((-1.2,.8,.45),(38,0,20)),cyl(2.5,1.,8,'#5c5b57',mat='stone').tr((0,0,-1.0))]
    o+=[ell((.34,.26,.2),'#b7a784',10,7,mat='linen').tr((-1.0+.5*i,-.3-.2*(i%2),.16),(0,0,40*i)) for i in range(3)]+rubble(3.6,-1.0,.8,12,9)
    return o
# --- 5. часовня: стрельчатые арки, апсида, упавшие колонны
def arch(x,y,w,h,rz=0,c='#8a8b86',keep=1.,s=1):
    q=R_(s);o=[];k=11
    for sx in(-1,1):
        z=-.6
        while z<h-w*.5:hh=q.uniform(.3,.42);o.append(box((.46,.56,hh-.015),ST[int(q.integers(6))],.035,mat='stone').tr((sx*w/2,0,z+hh/2),(0,0,q.uniform(-2,2))));z+=hh
    for i in range(k):
        t=(i+.5)/k
        if t>keep:continue
        a=math.pi*t;px=-math.cos(a)*w/2;pz=h-w*.5+math.sin(a)*w*.62;o.append(box((w*1.62/k*1.12,.54,.42),ST[int(q.integers(6))],.03,mat='stone').tr((px,0,pz),(0,-math.degrees(math.pi/2-a) if 0 else 90-math.degrees(a),0)))
    return [p.tr((x,y,0),(0,0,rz)) for p in o]
def column(x,y,h,s=1):
    q=R_(s);o=[box((.8,.8,.25),ST[1],.04,mat='stone').tr((x,y,.08))];z=.2
    while z<h:hh=.55;o.append(lathe([(.27,0),(.285,.03),(.28,hh-.04),(.265,hh-.01)],14,ST[int(q.integers(6))],mat='stone').tr((x,y,z),(0,0,q.uniform(0,90))));z+=hh
    return o
@rp
def q_chapel():
    o=arch(0,-4.2,2.0,3.4,0,s=1);W=6.4
    for r in range(9):
        for c in range(7):
            q=R_(r*9+c)
            if q.random()<.13:continue
            o.append(box((.9,.9,.12),ST[int(q.integers(6))],.03,mat='stone').tr((-2.8+.93*c,-3.6+.93*r,-.04+q.uniform(-.02,.02)),(q.uniform(-1,1),q.uniform(-1,1),q.uniform(-1,1))))
    o+=wall((-W/2,-4.2),(-1.25,-4.2),lambda u:1.6+u*.8,.6,51)+wall((1.25,-4.2),(W/2,-4.2),lambda u:3.2-u*1.2,.6,52)
    o+=wall((-W/2,-4.2),(-W/2,4.0),lambda u:1.5+1.1*math.sin(u*.9)+.25*u,.6,53,((2.2,3.1,.9,9),(5.0,5.9,.9,3.0)))+wall((W/2,4.0),(W/2,-4.2),lambda u:3.4-.38*u,.6,54,((1.6,2.5,.9,3.0),(4.6,5.5,.9,9)))
    for i in range(7):   # апсида
        a=i/6*math.pi;b=(i+1)/6*math.pi
        if i<6:o+=wall((3.0*math.cos(a),4.0+2.4*math.sin(a)),(3.0*math.cos(b),4.0+2.4*math.sin(b)),lambda u,i=i:[2.6,3.4,3.9,3.7,2.6,1.6][i],.55,60+i,((.55,1.05,1.3,2.6),) if i in(1,2,3,4) else ())
    o+=column(-1.9,-1.8,2.3,1)+column(1.9,-1.8,1.1,2)+column(-1.9,1.2,3.0,3)+column(1.9,1.2,2.6,4)
    o+=[p.tr((0,0,0),(88,0,28)).tr((1.4,-3.0,.3)) for p in column(0,0,1.6,5)[1:]]+[box((1.7,.9,.85),'#8a8b86',.05,mat='stone').tr((0,4.1,.42)),box((1.95,1.1,.14),'#757876',.03,mat='stone').tr((0,4.1,.92)),box((.05,.02,.4),'#ffb45a',0,glow=True).tr((0,3.64,.45)),box((.26,.02,.05),'#ffb45a',0,glow=True).tr((0,3.64,.5))]
    return o+rubble(2.6,-2.8,1.1,14,11)+rubble(-2.4,2.9,.9,10,12)+[lathe([(.05,0),(.05,.16),(.0,.18)],8,'#e8dcb8',mat='gloss').tr((x,4.0,.99)) for x in(-.6,-.45,.55)]
# --- 6. амбар: каркас, дырявая кровля сбоку, сено; проход насквозь
@rp
def q_barn():
    W,D,Hh=6.2,7.6,2.7;o=[];q=R_(71)
    for y in np.linspace(-D/2,D/2,5):
        for s in(-1,1):o+=[beam((s*W/2,y,-1),(s*W/2,y,Hh),.2,DK),beam((s*W/2,y,Hh-.75),(s*(W/2-.75),y,Hh+.02),.12,DK)]
        o.append(beam((-W/2-.1,y,Hh),(W/2+.1,y,Hh),.18,DK))
        if y<2:o+=[beam((s*(W/2+.3),y,Hh-.15),(0,y,Hh+1.75),.14,DK) for s in(-1,1)]
    for s in(-1,1):
        o.append(beam((s*W/2,-D/2-.2,Hh+.05),(s*W/2,D/2+.2,Hh+.05),.17,DK));y=-D/2
        while y<D/2:
            w=q.uniform(.24,.34);yy=y+w/2;y+=w
            if q.random()<(.16 if s<0 else .42) or (s>0 and abs(yy-1.2)<.9):continue
            hh=Hh-.1 if q.random()<.8 else q.uniform(.7,1.8);o.append(box((.06,w-.02,hh+.7),WD[int(q.integers(4))],.012).tr((s*(W/2+.08),yy,(hh-.7)/2),(q.uniform(-1.5,1.5),0,0)))
    an=math.degrees(math.atan2(1.9,W/2+.3))
    for s in(-1,1):
        for i in range(26):
            y=-D/2-.3+i*.31
            if (s>0 and 5<i<17 and q.random()<.85) or q.random()<.12 or y>2.6:continue
            c=['#6b5a45','#5c4d3b','#75644c','#52463a'][int(q.integers(4))];P=box((3.75,.3,.045),c,.01,mat='planks-');P.tr((0,0,0),(q.uniform(-1.5,1.5),s*an,0));P.tr((s*(W/4+.12),y,Hh+.88));o.append(P)
    o.append(beam((0,-D/2-.2,Hh+1.8),(0,2.2,Hh+1.75),.16,DK))
    for x,y,r in((-1.9,2.3,1.15),(-2.2,.6,.8),(1.9,-2.6,.75)):
        o.append(ell((r,r*.95,r*.8),'#c2a552',22,12,mat='fur').tr((x,y,.05)).noise(.13,2.2));o+=[box((.012,.5,.012),'#d8bd6a',0,mat='plain').tr((x+q.uniform(-1.3,1.3)*r,y+q.uniform(-1.3,1.3)*r,.03),(0,0,q.uniform(0,180))) for _ in range(18)]
    o+=[p.tr((2.1,2.4,0),(0,0,24)) for p in [box((1.2,2.0,.1),WD[1],.02).tr((0,0,.72)),beam((-.4,-1.0,.7),(-.4,-2.6,.3),.08,LT),beam((.4,-1.0,.7),(.4,-2.6,.3),.08,LT),box((.05,1.9,.35),WD[2],.01).tr((-.6,0,.92)),box((.05,1.9,.35),WD[3],.01).tr((.6,0,.92))]+sum([[lathe([(.5,-.04),(.56,-.04),(.56,.04),(.5,.04)],20,DK,cap=False,mat='planks').tr((0,0,0),(0,90,0)).tr((sx*.72,.1,.56))]+[beam((sx*.72,.1,.56),(sx*.72,.1+.5*math.cos(a),.56+.5*math.sin(a)),.05,LT) for a in np.arange(8)*.785] for sx in(-1,1)],[])]   # телега
    return o
# --- 7. акведук: три арки, средняя обвалилась
@rp
def q_aqua():
    o=[]
    def big(x,keep,s):
        q=R_(s);k=[];w=3.4;h=3.6
        for i in range(13):
            t=(i+.5)/13
            if not keep[0]<=t<=keep[1]:continue
            a=math.pi*t;k.append(box((.95,1.3,.5),ST[int(q.integers(6))],.05,mat='stone').tr((x-math.cos(a)*w/2,0,h-.2+math.sin(a)*w*.5),(0,90-math.degrees(a),0)))
        return k
    def pier(x,h,s):
        q=R_(s);k=[];z=-1.
        while z<h:hh=q.uniform(.36,.5);k+=[box((.52,.72,hh-.015),ST[int(q.integers(6))],.04,mat='stone').tr((x+sx*.27,sy*.36,z+hh/2),(0,0,q.uniform(-1.5,1.5))) for sx in(-1,1) for sy in(-1,1)];z+=hh
        return k+[box((1.35,1.7,.35),ST[2],.06,mat='stone').tr((x,0,.1))]
    P=[-6.3,-2.1,2.1,6.3]
    for i,h in enumerate((5.6,5.2,3.2,4.6)):o+=pier(P[i],h,80+i)
    o+=big(-4.2,(0,1),1)+big(0,(0,.36),2)+big(4.2,(.62,1),3)
    q=R_(88);x=-7.0
    while x<-1.1:w=q.uniform(.6,1.);o+=[box((w-.02,.4,.5),ST[int(q.integers(6))],.05,mat='stone').tr((x+w/2,s*.55,6.0),(0,0,q.uniform(-2,2))) for s in(-1,1)]+[box((w-.02,1.2,.28),ST[int(q.integers(6))],.04,mat='stone').tr((x+w/2,0,5.62))];x+=w
    o+=[ell((.5,.4,.09),'#5f7440',10,5,mat='moss').tr((-6.6+.8*i,(-1)**i*.5,6.26)) for i in range(7)]+[tube([(-5.5+1.3*i,-.72,6.1),(-5.45+1.3*i,-.86,5.2),(-5.5+1.3*i,-.8,4.4+.3*(i%2))],[.03,.022,.008],'#4a5a2c',5) for i in range(4)]+[leaves((-5.5+1.3*i,-.85,5.2),(.16,.1,.75),60,.1,'#3b5822','#7d9a42',i) for i in range(4)]
    return o+rubble(.4,-.6,1.7,30,14,h=.7)+rubble(3.7,-.9,1.1,14,15,h=.4)
# --- 8. хижина на сваях, осела набок
@rp
def q_stilt():
    o=[beam((x,y,-1.2),(x+U(-.1,.1),y+U(-.1,.1),1.9 if x<0 else 1.3),.2,'#4a4436') for x in(-2,0,2) for y in(-1.6,1.6)]
    b=[box((4.7,.24,.06),['#6f6653','#5d5545','#7a6f58'][i%3],.01,mat='planks-').tr((0,-1.85+.26*i,0),(0,0,U(-1,1))) for i in range(15) if i!=4]+[beam((-2.2,y,-.1),(2.2,y,-.1),.14,'#4a4436') for y in(-1.6,1.6)]
    for s,x0,x1,y0,y1 in((1,-1.6,1.8,1.5,1.5),(2,-1.6,-1.6,-1.3,1.5),(3,1.8,1.8,-.2,1.5)):
        L=max(abs(x1-x0),abs(y1-y0));n=int(L/.24)
        for i in range(n):
            if U(0,1)<.14:continue
            t=(i+.5)/n;h=2.0 if U(0,1)<.8 else 1.2;b.append(box((.22,.05,h),['#6f6653','#5d5545','#7a6f58'][i%3],.01,mat='planks').tr((x0+(x1-x0)*t,y0+(y1-y0)*t,h/2),(0,U(-2,2),0 if y0==y1 else 90)))
    b+=[beam((x,y,0),(x,y,2.1),.13,'#4a4436') for x in(-1.6,1.8) for y in(-1.3,1.5)]
    for i in range(9):
        for j in range(5):
            if U(0,1)<.1 or (i>5 and j<2):continue
            b.append(box((.52,.9,.09),['#8f8550','#7d7444','#a0935a'][int(U(0,3))],.03,mat='fur').tr((-1.95+.5*i,-1.7+.85*j,2.2+.12*j),(8,U(-3,3),U(-4,4))))
    b+=[tube([(-1.2,-1.75,1.7),(0,-1.9,1.5),(1.2,-1.75,1.72)],[.015]*3,'#b9a77e',5)]+[ell((.03,.08,.2),'#a9b8bf',8,6,mat='scale').tr((-.8+.4*i,-1.85,1.32)) for i in range(5)]
    o+=[p.tr((0,0,1.5),(3,8,2)) for p in b]
    o+=[beam((-2.6,-1.4,0),(-2.35,-1.4,1.8),.07,LT),beam((-2.6,-.9,0),(-2.35,-.9,1.8),.07,LT)]+[beam((-2.58+.05*i,-1.45,.3+.33*i),(-2.58+.05*i,-.85,.3+.33*i),.055,LT) for i in range(5)]
    o+=[p.tr((2.9,-2.2,.12),(0,0,-32)) for p in [tube([(-1.5,0,.3),(-.8,s*.42,.12),(0,s*.5,.08),(.8,s*.42,.12),(1.5,0,.3)],[.06]*5,'#5d5545',6) for s in(-1,1)]+[box((2.4,.7,.05),'#4a4436',.02,mat='planks-').tr((0,0,-.02))]]
    return o
# --- 9. лаборатория: вскрытый белый корпус, можно зайти
@rp
def q_lab():
    W,D,Hh=8.0,5.4,2.9;wc='#c9ccca';o=[box((W+.4,D+.4,1.2),'#5b5f61',.05,mat='concrete').tr((0,0,-.6))];q=R_(91)
    for i in range(10):
        for j in range(7):o.append(box((.78,.75,.03),['#6c7274','#62686a','#747a7b'][int(q.integers(3))],.01,mat='metal').tr((-W/2+.42+.795*i,-D/2+.4+.77*j,.01)))
    def pan(a,b,skip=(),s=1):
        a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);d=(b-a)/L;an=math.degrees(math.atan2(d[1],d[0]));n=round(L/1.0);k=[]
        for i in range(n):
            u=(i+.5)*L/n;p=a+d*u
            if not(i in skip and i-1 in skip):k.append(box((.1,.3,Hh+.1),'#4b555b',.02,mat='metal').tr((*(a+d*(i*L/n)),Hh/2),(0,0,an)))
            if i in skip:continue
            k.append(box((L/n-.1,.2,1.05),wc,.03,mat='concrete').tr((p[0],p[1],.52),(0,0,an)));k.append(box((L/n-.1,.18,.75),wc,.03,mat='concrete').tr((p[0],p[1],Hh-.38),(0,0,an)))
            if i%2:k.append(box((L/n-.1,.18,.95),wc,.03,mat='concrete').tr((p[0],p[1],1.6),(0,0,an)))
            else:k.append(box((L/n-.1,.04,.95),'#7fa6a8',.01,mat='gloss').tr((p[0],p[1],1.6),(0,0,an)))
            k.append(box((L/n-.1,.22,.09),'#c9922f',.01).tr((p[0],p[1],.95),(0,0,an)))
        return k+[box((L+.3,.34,.2),'#4b555b',.03,mat='metal').tr((*((a+b)/2),Hh+.08),(0,0,an))]
    o+=pan((-W/2,-D/2),(W/2,-D/2),(3,4),1)+pan((-W/2,D/2),(W/2,D/2),(6,),2)+pan((-W/2,-D/2),(-W/2,D/2),(),3)+pan((W/2,-D/2),(W/2,D/2),(2,),4)
    o+=[p.tr((2.9,-3.9,.1),(-86,0,16)) for p in [box((1.7,.2,2.4),wc,.03,mat='concrete')]]
    for x in(-3.0,-1.6):o+=[box((1.2,.7,.9),'#b4b8b6',.04,mat='metal').tr((x,D/2-.6,.45)),box((1.1,.05,.6),'#17343a',.02,mat='gloss').tr((x,D/2-.45,1.3),(-12,0,0)),box((.8,.03,.02),'#7ff5b0',0,glow=True).tr((x,D/2-.49,1.36),(-12,0,0)),box((.5,.03,.02),'#7ff5b0',0,glow=True).tr((x-.12,D/2-.5,1.25),(-12,0,0))]
    o+=[lathe([(.48,0),(.52,.05),(.5,.3)],18,'#4b555b',mat='metal').tr((2.6,1.5,0)),lathe([(.42,.3),(.42,2.0)],18,'#4fa8a0',cap=False,mat='ice').tr((2.6,1.5,0)),lathe([(.5,2.0),(.5,2.25),(.3,2.35)],18,'#4b555b',mat='metal').tr((2.6,1.5,0)),ell((.2,.2,.5),'#5ff0dd',10,8,glow=True).tr((2.6,1.5,1.1))]
    o+=[box((.75,2.0,.12),'#aeb4b2',.03,mat='metal').tr((-3.2,-.6,.62)),box((.68,1.8,.1),'#d8d8d0',.04,mat='linen').tr((-3.2,-.6,.72)),box((.12,.9,.6),'#4b555b',.02,mat='metal').tr((-3.2,-.6,.3))]
    o+=[tube([(-2+2*i,-.4+.3*i,Hh),(-1.9+2*i,-.3+.3*i,2.0-.3*i),(-1.7+2*i,-.35+.3*i,1.5-.2*i)],[.025]*3,'#2b2f31',6,mat='leather') for i in range(3)]+rubble(2.6,-1.6,.7,9,16,['#b4b8b6','#8b9092','#c9ccca'],.2,'concrete')
    return o
@rp
def q_lab_roof():
    W,D,Hh=8.0,5.4,2.9;o=[]
    for i in range(8):
        for j in range(3):
            if (i,j) in((4,0),(5,0),(4,1),(5,1),(3,0)):continue
            o.append(box((.97,1.78,.12),['#c9ccca','#b9bdbb','#c2c6c3'][(i+j)%3],.02,mat='concrete').tr((-W/2+.5+i,-D/2+.9+1.8*j,Hh+.25+U(-.01,.01)),(0,0,0)))
    o+=[beam((-W/2+i*2,-D/2,Hh+.12),(-W/2+i*2,D/2,Hh+.12),.12,'#4b555b') for i in range(5)]+[box((1.3,1.0,.6),'#7d868b',.05,mat='metal').tr((-2.6,1.2,Hh+.6)),cyl(.32,.1,14,'#2b2f31',mat='metal').tr((-2.6,1.2,Hh+.9)),beam((3.2,1.8,Hh+.2),(3.2,1.8,Hh+2.3),.06,'#4b555b'),ell(.07,'#ff5a3c',8,6,glow=True).tr((3.2,1.8,Hh+2.35))]
    return o
# --- 10. купол теплицы: рёбра, осколки стекла, внутри заросли; проход спереди
@rp
def q_dome():
    R=4.2;o=[];n=12;q=R_(101);P=lambda a,e:(R*math.cos(a)*math.cos(e),R*math.sin(a)*math.cos(e),.35+R*.92*math.sin(e));E=[0,.35,.7,1.05,1.4]
    for i in range(n):
        a=i/n*6.283;br=i in(2,3);es=[e for e in np.linspace(0,1.4,8) if not(br and e>.7)];o.append(tube([P(a,e) for e in es],[.065]*len(es),'#8f979a',7,mat='metal'))
        for j in range(4):
            b=(i+1)/n*6.283;door=i==8 and j<2
            if not door and not(i in(2,3) and j>1):o.append(tube([P(a,E[j+1]),P((a+b)/2,E[j+1]),P(b,E[j+1])],[.045]*3,'#8f979a',6,mat='metal'))
            if door or q.random()<.52:continue
            v=[np.array(P(a,E[j])),np.array(P(b,E[j])),np.array(P(b,E[j+1])),np.array(P(a,E[j+1]))]
            if q.random()<.45:v=[v[0],v[1],(v[1]+v[2])/2,(v[0]*2+v[3])/3]
            o.append(Part([tuple(x) for x in v],[(0,1,2,3),(3,2,1,0)],'#a8cfd0',smooth=False,mat='ice'))
        a2=a+math.pi/n
        if i!=8:o.append(box((2*R*math.tan(math.pi/n)*1.02,.3,1.35),'#9fa3a0',.03,mat='concrete').tr((R*.985*math.cos(a2),R*.985*math.sin(a2),-.3),(0,0,math.degrees(a2)+90)))
    for x,y,rz in((-1.6,.8,10),(1.7,1.0,-8),(0,2.5,90)):
        o+=[p.tr((x,y,0),(0,0,rz)) for p in [box((.95,2.2,.5),'#8a8d8a',.04,mat='concrete').tr((0,0,.2)),box((.8,2.05,.1),'#3f2d20',.02,mat='plain').tr((0,0,.45))]+sum([[f.tr((U(-.2,.2),-.8+.42*k,.45)) for f in fronds(7,U(.5,.95),.07,['#3f6a3a','#4f7a3a','#2f6f5a'][k%3],['#86b04a','#a5c46a','#5fc0a0'][k%3],1.1,4)] for k in range(5)],[])]
    o+=[tube([(R*.7*math.cos(a),R*.7*math.sin(a),.1),(R*.86*math.cos(a+.1),R*.86*math.sin(a+.1),1.6),(R*.62*math.cos(a+.25),R*.62*math.sin(a+.25),3.0)],[.05,.04,.015],'#4a5a2c',6,mat='bark') for a in(.6,2.4,3.6)]+[leaves((R*.76*math.cos(a+.12),R*.76*math.sin(a+.12),1.9),(.35,.35,1.0),150,.15,'#35511f','#86a03c',int(a*9)) for a in(.6,2.4,3.6)]
    return o+[box((.5,.35,.015),'#b8dcdc',0,mat='ice').tr((q.uniform(-3,3),q.uniform(-3.4,0),.04),(0,0,q.uniform(0,180))) for _ in range(14)]
# --- 11. гробница: каменный ход с плитами
@rp
def q_tomb():
    o=[];q=R_(111)
    for i in range(5):
        for s in(-1,1):o.append(rock(1.,ST[(i+s)%6],3,.16,(.42,.85,1.35),110+i*2+s,'#8a9a8a').tr((s*(1.35+.1*(i%2)),-2.6+1.5*i,.85),(0,s*-3,q.uniform(-8,8))))
    o+=[rock(1.,ST[1],3,.14,(1.25,.4,1.5),131).tr((0,4.6,.95))]
    for i in(1,2,3):o.append(rock(1.,ST[i],3,.12,(2.15,.86,.3),120+i,'#8a9a8a').tr((0,-2.6+1.5*i,2.42),(q.uniform(-2,2),q.uniform(-3,3),q.uniform(-3,3))))
    o+=[rock(1.,ST[4],3,.12,(2.0,.8,.3),127).tr((1.9,-3.7,.75),(12,48,14))]
    o+=[box((.9,1.9,.65),ST[2],.06,mat='stone').tr((0,2.9,.3)),box((1.1,2.1,.16),ST[1],.04,mat='stone').tr((.16,2.8,.72),(0,4,7))]+[box((.045,.02,.24),'#7fd8ff',0,glow=True).tr((x,1.92,.35),(0,r,0)) for x,r in((-.25,0),(-.12,35),(.05,0),(.2,-35))]
    return o+[box((2.0,7.2,.8),'#5c5b57',.05,mat='stone').tr((0,.8,-.42))]
# ---- растения и лес ----
@rp
def tree_maple():
    o,p=trunk(5.4,.27,'#5f4a3a',.18,9,.45)
    for i in range(8):
        a=i*2.4+.5;z=2.5+.33*i;b=np.array([p[3][0],p[3][1],z]);d=np.array([math.cos(a),math.sin(a),.75])*(1.85-.13*i);o.append(tube([b,b+d*.55,b+d],[.1,.07,.02],'#5f4a3a',5));o.append(leaves(b+d*1.05,(1.05,1.05,.8),270,.2,['#8a2f1c','#a8441c'][i%2],['#d9772a','#e2a23a'][i%2],140+i,.15))
    o.append(leaves([p[-1][0],p[-1][1],5.9],(1.15,1.15,1.0),300,.2,'#96381c','#e08a30',149,.1));return o
@rp
def tree_aspen():
    o,p=trunk(7.4,.15,'#a9ad98',.12,8,.3,True,'#5a5c50')
    for i in range(11):a=i*2.4;z=2.9+.4*i;b=p[min(5,int(z/7.4*5))]*[1,1,0]+[0,0,z];d=np.array([math.cos(a),math.sin(a),.8])*(.95-.05*i);o.append(tube([b,b+d],[.04,.01],'#8d917e',5));o.append(leaves(b+d*.95,(.62,.62,.6),150,.13,'#4a6a34','#a9bd52',160+i,.1))
    return o
@rp
def tree_fir():return conifer(12.0,2.5,10,'#1a2f22','#37593b')
@rp
def tree_larch():return conifer(8.8,1.55,7,'#8a6a24','#d2a443','#eef2f4',.18)
@rp
def log_fallen():
    o=[tube([(-2.2,0,.26),(-.7,.06,.3),(.9,-.02,.28),(2.3,.05,.24)],[.33,.3,.27,.22],'#5a4636',12,mat='bark'),ell((.02,.3,.3),'#a98a5c',12,6,mat='planks').tr((-2.21,0,.26)),ell((.02,.2,.2),'#8a6f4a',12,6,mat='planks').tr((2.31,.05,.24))]
    o+=[tube([(x,0,.45),(x+.12,s*.35,.72),(x+.2,s*.6,.95)],[.08,.055,.015],'#5a4636',6,mat='bark') for x,s in((-1.1,1),(.3,-1),(1.3,1))]+[ell((.5,.2,.07),'#5f7440',11,6,mat='moss').tr((x,.02,.53+.0*x)) for x in(-1.4,-.4,.7)]
    return o+[lathe([(.0,0),(.03,.0),(.028,.09),(.09,.1),(.05,.15),(0,.16)],9,'#c98a4a',mat='gloss').tr((-1.7+.2*i,-.26,.4),(-35,0,0)) for i in range(4)]
@rp
def stump():return [lathe([(.52,-.3),(.42,.0),(.33,.14),(.31,.46)],14,'#5a4636',mat='bark').noise(.04,3.),ell((.305,.305,.02),'#b5925f',14,5,mat='planks').tr((0,0,.46)),ell((.2,.2,.022),'#9a7848',12,5,mat='planks').tr((0,0,.462)),ell((.24,.1,.05),'#5f7440',9,5,mat='moss').tr((.2,-.2,.35),(0,40,-40))]+[tube([(.3*math.cos(a),.3*math.sin(a),.1),(.62*math.cos(a),.62*math.sin(a),.0),(.85*math.cos(a+.2),.85*math.sin(a+.2),-.08)],[.1,.07,.02],'#5a4636',6,mat='bark') for a in np.arange(5)*1.257+.3]
@rp
def wheat():
    o=[]
    for i in range(34):
        a=U(0,6.28);r=.62*math.sqrt(U(0,1));x,y=r*math.cos(a),r*math.sin(a);h=U(.75,1.1);b=U(-.14,.14);c=U(-.1,.1);o.append(tube([(x,y,0),(x+b*.4,y+c*.4,h*.6),(x+b,y+c,h)],[.009,.008,.005],'#c2a552',3,mat='plain'));o.append(ell((.017,.017,.075),'#dbbd68',5,5,mat='plain').tr((x+b*1.12,y+c*1.12,h+.05),(-c*60,b*60,0)))
    return o+fronds(7,.6,.02,'#a08f45','#cdb765',1.2,3,.35)
@rp
def heather():return [leaves([U(-.4,.4),U(-.35,.35),.16],(.3,.28,.18),110,.065,'#4a4a34',['#9a5a8a','#a86a9a','#7a4a80'][i%3],170+i) for i in range(5)]
if __name__=='__main__':
    for n in(A or B):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=B[n]();to_mesh(P,n,True,14 if len(P)>30 else 20,1.2);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
