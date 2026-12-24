# Птицы и тюлень: свой скелет, перья по одному, все движения
from creatures import *
from rig import rx,ry,rz,m2e
def q3(v,c,bone,n=None,c2=None,mat='cloth'):
    P=Part(v,[tuple(range(len(v)))],c,bone=bone,mat=mat,smooth=False,jit=.07)
    if c2:P.c[len(v)//2:]=lin(c2)
    return P
def birdie(name,S,L,r,span,ch,back,belly,head,wing,tip,tail,beak,leg,nk=.35,lh=.32,bill=(.22,.06),tl=.5,fan=.5,hr=.62,ex=None,eye='#0c0a08',flap=.3,amp=52,hook=False,bar=None):
    """S масштаб; L длина тела; r полутолщина; span полуразмах; ch хорда"""
    reset();rng.bit_generator.state=np.random.default_rng(len(name)*31+ord(name[-1])).bit_generator.state
    z=lh*S;L*=S;r*=S;span*=S;ch*=S;C=np.array([0,0,z+r]);nb=C+[0,-L*.36,r*.35];hd=nb+np.array([0,-nk*.42,nk])*S;hr*=r
    B=dict(root=(None,(0,0,0),(0,0,.05)),body=('root',tuple(C),tuple(C+[0,-L*.4,0])),neck=('body',tuple(nb),tuple(hd)),head=('neck',tuple(hd),tuple(hd+[0,-hr*1.4,0])),tail=('body',tuple(C+[0,L*.42,r*.1]),tuple(C+[0,L*.42+tl*S,r*.1])))
    for s,x in(('L',1),('R',-1)):
        sh=C+[x*r*.72,-L*.16,r*.42];B['w1'+s]=('body',tuple(sh),tuple(sh+[x*span*.42,0,0]));B['w2'+s]=('w1'+s,tuple(sh+[x*span*.42,0,0]),tuple(sh+[x*span,0,0]));h=C+[x*r*.42,L*.04,-r*.55];B['l'+s]=('body',tuple(h),(x*r*.42,L*.02,0))
    R=Rig(B);P=[ell((r,L*.5,r*.96),back,16,11,bone='body',mat='cloth').tr(C,(8,0,0)),ell((r*.86,L*.34,r*.86),belly,14,10,bone='body',mat='cloth').tr(C+[0,-L*.12,-r*.2]),limb(nb+[0,L*.1,-r*.2],hd,r*.72,hr*.78,head,12,bone='neck',mat='cloth'),ell((hr*.92,hr*1.12,hr),head,14,10,bone='head',mat='cloth').tr(hd+[0,-hr*.2,hr*.1])]
    for p in P[:1]:
        k=np.clip((C[2]-p.v[:,2])/r*.9+.35,0,1)[:,None];p.c=p.c*(1-k)+lin(belly)*k
    b0=hd+[0,-hr*1.15,hr*.02];bl,bw=bill[0]*S,bill[1]*S
    P.append(tube([b0+[0,bl*.2,0],b0-[0,bl*.45,0],b0-[0,bl*.9,bl*.08],b0-[0,bl*1.0,bl*(.42 if hook else .1)]],[bw,bw*.8,bw*.42,.002*S],beak,8,bone='head',mat='bone'));P+=[ell(hr*.17,eye,8,6,bone='head',mat='plain').tr(hd+[x*hr*.76,-hr*.62,hr*.28]) for x in(-1,1)]+[ell(hr*.05,'#ffffff',5,4,bone='head',glow=True).tr(hd+[x*hr*.86,-hr*.72,hr*.36]) for x in(-1,1)]
    # хвост веером
    n=7;T=C+[0,L*.4,r*.12]
    for i in range(n):
        a=(i-(n-1)/2)/((n-1)/2)*fan;d=np.array([math.sin(a),math.cos(a),0]);s=np.array([d[1],-d[0],0]);w=tl*S*.15;q=T+[0,0,.004*S*(i%2)-.02*S*abs(a)];P.append(q3([q-s*w*.5,q+s*w*.5,q+d*tl*S*.86+s*w,q+d*tl*S+s*w*.2,q+d*tl*S*.93-s*w],tail,'tail',c2=bar or None))
    for s,x in(('L',1),('R',-1)):
        sh=np.array(B['w1'+s][1])
        P+=[tube([sh+[-x*r*.1,0,0],sh+[x*span*.2,-ch*.1,.01*S],sh+[x*span*.42,-ch*.12,0]],[ch*.17,ch*.14,ch*.1],wing,8,bone='w1'+s,mat='cloth'),tube([sh+[x*span*.42,-ch*.12,0],sh+[x*span*.62,-ch*.1,0],sh+[x*span*.8,.0,0]],[ch*.1,ch*.07,ch*.02],wing,7,bone='w2'+s,mat='cloth')]
        for lay,(m,ln,zz,cc) in enumerate(((12,1.,0,wing),(9,.55,.012,back))):
            for i in range(m):
                k=(i+.3)/m;X=x*span*(.0+.74*k);b='w1'+s if k<.55 else 'w2'+s;p=sh+[X,-ch*.08,zz*S];sw=x*(max(0,k-.5)*2.1)**1.5*.95;d=np.array([math.sin(sw),math.cos(sw),0]);t=np.array([d[1],-d[0],0])*x;w=span*.052;l=ch*ln*(.92+.35*max(0,k-.5));cq=tip if (lay==0 and k>.62) else cc
                P.append(q3([p-t*w,p+t*w,p+d*l*.85+t*w*.95,p+d*l,p+d*l*.88-t*w*.9],cq,b,c2=(tip if lay==0 else None)))
        h=np.array(B['l'+s][1]);f=np.array([x*r*.42,L*.02,0]);P+=[limb(h+[0,0,r*.1],h*.5+f*.5+[0,.02*S,0],r*.3,.022*S,belly,8,bone='l'+s,mat='cloth'),tube([h*.5+f*.5+[0,.02*S,0],f+[0,.0,.02*S]],[.014*S,.012*S],leg,6,bone='l'+s,mat='skin')]+[tube([f+[0,0,.014*S],f+[y*.055*S,-.1*S*(1 if y!=9 else -.6),.006*S]],[.012*S,.005*S],leg,5,bone='l'+s,mat='skin') for y in(-1,0,1)]
    if ex:P+=ex(B,C,hd,hr,S)
    R.skin(P,'body')
    F={}
    for s,x in(('L',1),('R',-1)):F['w1'+s]=m2e(rz(9*x)@rx(14 if span<.5*S else 24)@ry(80*x));F['w2'+s]=m2e(ry(-168*x)@rz(40*x))
    U=lambda t,k=1,p=0:math.sin(6.2832*(t*k+p));add=lambda *D:{b:tuple(np.sum([np.r_[np.array(d.get(b,()),float),np.zeros(6-len(d.get(b,())))] for d in D],0)) for b in set().union(*D)}
    lg=lambda a,b:{'lL':(a,0,0),'lR':(b,0,0)}
    R.anim('idle',3.,lambda t:add(F,{'body':(1.2*U(t),0,0),'head':(0,0,26*max(-1,min(1,2.4*U(t,1,.1)))),'neck':(-2*U(t,2),0,0),'tail':(2*U(t,1,.3),0,0)}))
    SPEED[(R.o.name,'walk')]=.14*S*4/.5*.5;R.anim('walk',.5,lambda t:add(F,lg(26*U(t),-26*U(t)),{'body':(2*U(t,2),0,3*U(t),0,0,.008*S*abs(U(t,1,.25))),'neck':(13*U(t,2),0,0),'head':(-13*U(t,2),0,0),'tail':(4*U(t,2,.3),0,0)}))
    def pk(t):
        u=sm(max(0,min(1,t/.16))) if t<.7 else sm((1-t)/.3);j=max(0,U(t,7))*(1 if .2<t<.66 else 0);return add(F,{'body':(26*u,0,0,0,.02*S*u,-.01*S*u),'neck':((62+12*j)*u,0,0),'head':((16-14*j)*u,0,0),'lL':(-26*u,0,0),'lR':(-26*u,0,0),'tail':(-12*u,0,0)})
    R.anim('graze',2.4,pk);R.anim('sleep',4.,lambda t:add(F,lg(-70,-70),{'body':(1*U(t),0,0,0,0,-lh*S*.72+.004*S*U(t)),'neck':(-34,0,0),'head':(28,0,150)}))
    def fl(t,A,b=0.):
        u=U(t);q={'lL':(74,0,0),'lR':(74,0,0),'neck':(34,0,0),'head':(-22,0,0),'body':(-6,0,0,0,0,-.05*S*U(t,1,.25)*A/50),'tail':(6*u,0,0)}
        for s,x in(('L',1),('R',-1)):q['w1'+s]=(-8*U(t,1,.25),-x*(b+A*u),-x*6);q['w2'+s]=(-12*U(t,1,.2),-x*(A*.62*U(t,1,-.13)-6),x*(10+14*max(0,U(t,1,.4))))
        return q
    R.anim('fly',flap,lambda t:fl(t,amp,8));R.anim('glide',3.,lambda t:add(fl(t,2.5,9),{'body':(0,3*U(t),0)}))
    R.anim('hurt',.3,lambda t:add(F,{'body':(-20*math.sin(math.pi*t),0,14*math.sin(math.pi*t)),'w1L':(0,-45*math.sin(math.pi*t),0),'w1R':(0,45*math.sin(math.pi*t),0)}))
    def dead(t):
        u=sm(min(1,t*1.8));q=add(F,lg(40*u,64*u),{'body':(0,168*u,24*u,0,0,-(lh*S+r*.12)*u*1.0),'neck':(40*u,0,50*u),'head':(20*u,0,0)});q['w1L']=tuple(np.array(F['w1L'][:3])*(1-u)+np.array((0,30,10))*u);q['w1R']=tuple(np.array(F['w1R'][:3])*(1-.4*u));q['w2L']=tuple(np.array(F['w2L'][:3])*(1-u));return q
    R.anim('death',.7,dead);fin(name,R)
def crest(B,C,hd,hr,S):return [ell((hr*.3,hr*.12,hr*.5),'#c8281e',8,6,bone='head',mat='skin').tr(hd+[x*hr*.5,-hr*.35,hr*.72]) for x in(-1,1)]
def brow(B,C,hd,hr,S):return [ell((hr*.16,hr*.5,hr*.14),'#c8281e',8,6,bone='head',mat='skin').tr(hd+[x*hr*.72,-hr*.45,hr*.62]) for x in(-1,1)]
def owlx(B,C,hd,hr,S):return [lathe([(hr*.62,0),(hr*.5,hr*.1),(hr*.12,hr*.16)],16,'#e8dcc4',cap=False,bone='head',mat='cloth').tr(hd+[x*hr*.42,-hr*1.02,hr*.12],(90,0,x*20)) for x in(-1,1)]+[ell(hr*.24,'#ffb02a',10,8,bone='head',mat='plain').tr(hd+[x*hr*.42,-hr*1.14,hr*.16]) for x in(-1,1)]+[ell(hr*.13,'#080606',8,6,bone='head',mat='plain').tr(hd+[x*hr*.42,-hr*1.33,hr*.17]) for x in(-1,1)]+[cone(hr*.2,hr*.6,'#7a5c40',5,bone='head',mat='fur').tr(hd+[x*hr*.55,-hr*.1,hr*.85],(0,x*18,0)) for x in(-1,1)]
def ringx(B,C,hd,hr,S):nb=np.array(B['neck'][1]);p=nb*.35+hd*.65;return [ell((hr*1.0,hr*.98,hr*.2),'#f4f4ee',14,6,bone='neck',mat='cloth').tr(p,(-28,0,0))]
def part():birdie('b_part',1.,.26,.092,.27,.13,'#8a6a48','#c4b49a','#c8783a','#7a5a3c','#a8906c','#a8562c','#8a8478','#b0a080',nk=.055,lh=.085,bill=(.032,.014),tl=.075,fan=.6,hr=.55,flap=.16,bar='#6a3a20')
def ptar():birdie('b_ptar',1.05,.27,.095,.29,.135,'#eef2f6','#ffffff','#f6f8fa','#e8eef4','#ffffff','#20242a','#1a1c20','#e8ecf0',nk=.06,lh=.085,bill=(.03,.014),tl=.1,fan=.5,hr=.55,ex=brow,flap=.17)
def grouse():birdie('b_grouse',1.5,.32,.12,.33,.17,'#23262c','#2c3036','#1f3a44','#3a2a20','#4a382a','#14161a','#d8ccac','#5a5248',nk=.13,lh=.12,bill=(.045,.022),tl=.25,fan=1.05,hr=.5,ex=brow,flap=.22,hook=True,bar='#3a3c40')
def duck():birdie('b_duck',1.15,.33,.1,.33,.12,'#8c8478','#c8c4bc','#0f5a3c','#8a7e70','#2a3a6a','#e8e4da','#e0b02a','#e07a20',nk=.13,lh=.07,bill=(.075,.026),tl=.09,fan=.45,hr=.56,ex=ringx,flap=.17)
def gull():birdie('b_gull',1.15,.3,.085,.52,.125,'#b0b8c2','#fafafa','#ffffff','#a8b2bc','#1a1c20','#ffffff','#f0b428','#e8a060',nk=.075,lh=.12,bill=(.06,.016),tl=.13,fan=.4,hr=.6,flap=.36,amp=42)
def raven():birdie('b_raven',1.2,.3,.085,.45,.16,'#16171d','#1c1e26','#14151b','#1a1c24','#0e0f14','#121318','#1c1c20','#1a1a1e',nk=.075,lh=.12,bill=(.075,.024),tl=.2,fan=.42,hr=.62,flap=.34,amp=46)
def owl():birdie('b_owl',1.35,.26,.11,.46,.2,'#8a6a48','#d8c4a0','#96754f','#7a5c40','#5a422c','#7a5c40','#3a3228','#d8c8a0',nk=.075,lh=.1,bill=(.03,.018),tl=.14,fan=.45,hr=.86,ex=owlx,flap=.42,amp=50,hook=True,bar='#4a3624')
def eagle():birdie('b_eagle',1.9,.36,.105,.62,.23,'#4a3424','#5a4230','#8a6434','#3e2c1e','#1e1610','#e8e0d0','#f0b830','#e0b040',nk=.1,lh=.13,bill=(.075,.028),tl=.2,fan=.62,hr=.56,flap=.52,amp=40,hook=True,bar='#ffffff')
def seal():
    reset();B=dict(root=(None,(0,0,0),(0,0,.05)),body=('root',(0,.1,.22),(0,-.2,.24)),chest=('body',(0,-.2,.24),(0,-.5,.3)),neck=('chest',(0,-.5,.3),(0,-.68,.42)),head=('neck',(0,-.68,.42),(0,-.92,.46)),t1=('body',(0,.2,.2),(0,.5,.14)),t2=('t1',(0,.5,.14),(0,.85,.09)))
    for s,x in(('L',1),('R',-1)):B['f'+s]=('chest',(x*.2,-.36,.14),(x*.42,-.28,.03))
    R=Rig(B);c,c2='#6a7078','#b8bcc0';P=[ell((.25,.36,.22),c,16,11,bone='body',mat='skin').tr((0,.02,.23)),ell((.235,.3,.22),c,16,11,bone='chest',mat='skin').tr((0,-.3,.25)),limb((0,-.42,.27),(0,-.7,.44),.18,.125,c,13,bone='neck',mat='skin'),ell((.115,.14,.108),c,14,10,bone='head',mat='skin').tr((0,-.76,.46)),ell((.07,.075,.055),c2,11,8,bone='head',mat='skin').tr((0,-.87,.435)),limb((0,.16,.21),(0,.52,.14),.2,.11,c,13,bone='t1',mat='skin'),limb((0,.5,.14),(0,.74,.09),.11,.055,c,11,bone='t2',mat='skin'),ell((.18,.42,.12),c2,14,9,bone='body',mat='skin').tr((0,-.08,.1))]
    b=fuse(P,.022,.4,2);q=np.random.default_rng(3)
    for i in range(len(b.v)):
        if b.v[i][2]>.2 and noise.noise(Vector(b.v[i]*7))>.28:b.c[i]=lin('#33373d')
    M=[b]+[ell(.02,'#08080a',9,7,bone='head',mat='gloss').tr((x*.075,-.845,.5)) for x in(-1,1)]+[ell(.006,'#ffffff',5,4,bone='head',glow=True).tr((x*.082,-.862,.508)) for x in(-1,1)]+[ell((.026,.018,.018),'#141416',9,7,bone='head',mat='gloss').tr((0,-.94,.45))]+[tube([(x*.03,-.92,.43-.01*j),(x*(.12+.01*j),-.93,.42-.025*j)],[.003,.001],'#e8e4da',4,bone='head',mat='bone') for x in(-1,1) for j in range(3)]
    for s,x in(('L',1),('R',-1)):M+=[ell((.15,.075,.022),'#4a5058',11,7,bone='f'+s,mat='skin').tr((x*.31,-.3,.075),(0,x*24,x*28)),ell((.035,.15,.016),'#4a5058',9,6,bone='t2',mat='skin').tr((x*.06,.83,.07),(0,0,-x*20))]
    R.skin(M,'body');U=lambda t,k=1,p=0:math.sin(6.2832*(t*k+p))
    R.anim('idle',4.,lambda t:{'chest':(1.2*U(t),0,0),'neck':(-3*U(t),0,8*U(t,1,.2)),'head':(4*U(t,1,.1),0,14*U(t,1,.25)),'t2':(4*U(t,1,.3),0,0)})
    def crawl(a):return lambda t:{'body':(6*a*U(t),0,0,0,0,.05*a*max(0,U(t,1,.1))),'chest':(-12*a*U(t,1,.12),0,3*U(t)),'neck':(9*a*U(t,1,.2),0,0),'head':(-4*a*U(t),0,0),'t1':(-13*a*U(t,1,-.1),0,0),'t2':(-10*a*U(t,1,-.25),0,0),'fL':(0,-22*a*max(-.4,U(t,1,.3)),26*a*U(t)),'fR':(0,22*a*max(-.4,U(t,1,.3)),-26*a*U(t))}
    SPEED[(R.o.name,'walk')]=.45;SPEED[(R.o.name,'run')]=1.5;R.anim('walk',1.1,crawl(.7));R.anim('run',.55,crawl(1.2))
    R.anim('graze',3.,lambda t:{'neck':(16,0,10*U(t)),'head':(10+4*U(t,2),0,0)});R.anim('sleep',5.,lambda t:{'chest':(8+1.5*U(t),0,0),'neck':(26,0,14),'head':(20,18,0)})
    R.anim('attack1',.7,lambda t:{'neck':(-26*math.sin(math.pi*min(1,t*2)) if t<.5 else 22*math.sin(math.pi*(t-.5)*2),0,0),'head':(-10*math.sin(math.pi*t),0,0),'chest':(-12*math.sin(math.pi*min(1,t*2)) if t<.5 else 6*math.sin(math.pi*(t-.5)*2),0,0)})
    R.anim('hurt',.3,lambda t:{'neck':(-16*math.sin(math.pi*t),0,14*math.sin(math.pi*t)),'body':(0,0,-6*math.sin(math.pi*t))});R.anim('death',1.,lambda t:(lambda u:{'body':(0,74*u,0,0,0,-.03*u),'chest':(6*u,0,0),'neck':(20*u,0,12*u),'head':(10*u,0,0),'t2':(8*u,0,10*u)})(sm(min(1,t*1.3))));fin('seal',R)
def foxx(B,g,b):
    o=[]
    a,c=g('tail3',.35),g('tail3',1.15);q=np.random.default_rng(5);d=(c-a)/np.linalg.norm(c-a);T=q.uniform(0,1,50);A=q.uniform(0,6.28,50);o.append(tufts([a+(c-a)*t+np.array([math.cos(x),0,math.sin(x)])*.025 for t,x in zip(T,A)],[[math.cos(x),0,math.sin(x)] for x in A],[d*1.2+np.array([math.cos(x),0,math.sin(x)])*.3 for x in A],.09,.02,'#e8e0d4','#ffffff','tail3',q));return o
def fox():beast('fox',.62,.4,dict(w=.05,neck=.14,nup=.1,head=.19,hdrop=.3,tail=.4,ew=.36,bush=2.6,ruff=1.3),'#b5562a','#ece2d2','#d8783c','dog',foxx,.0115,.4,900,.05,.012,'#d89a2a',False,leg=.018,body=(.075,.095),hd=(.046,.05),snout=.46,dark='#2a201c')
BR=dict(b_part=part,b_ptar=ptar,b_grouse=grouse,b_duck=duck,b_gull=gull,b_raven=raven,b_owl=owl,b_eagle=eagle,seal=seal,fox=fox)
if __name__=='__main__':
    for n in (sys.argv[1:] or BR):BR[n]();print('OK',n,flush=True)
