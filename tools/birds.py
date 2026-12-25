# Птицы и тюлень: свой скелет, перья по одному, все движения
from creatures import *
from rig import rx,ry,rz,m2e
def q3(v,c,bone,n=None,c2=None,mat='cloth'):
    P=Part(v,[tuple(range(len(v)))],c,bone=bone,mat=mat,smooth=False,jit=.07)
    if c2:P.c[len(v)//2:]=lin(c2)
    return P
from hero import strands,pick,nz_,O
SPOT=lambda p,k,s=1.:noise.noise(Vector((p[0]*k,p[1]*k,p[2]*k+s)))
def surf(P):
    """поверхность сплавленного тела для перьев и шерсти"""
    b=O();b.V=np.array(P.v,float);T=[]
    for f in P.f:T+=[(f[0],f[i],f[i+1]) for i in range(1,len(f)-1)]
    b.T=np.array(T);n=np.cross(b.V[b.T[:,1]]-b.V[b.T[:,0]],b.V[b.T[:,2]]-b.V[b.T[:,0]]);N=np.zeros_like(b.V)
    for k in range(3):np.add.at(N,b.T[:,k],n)
    b.N=N/(np.linalg.norm(N,axis=1)[:,None]+1e-12);b.WD=P.w;b.C=P.c;b.bvh=BVHTree.FromPolygons([tuple(p) for p in b.V],[tuple(t) for t in b.T.tolist()]);return b
def feather(p,d,n,l,w,c0,c1,bend=.0,cup=.18):
    """перо: стержень, опахало, круглый конец; -> верш., грани, цвета"""
    d=nz_(d);n=nz_(n-d*(n@d));s=np.cross(n,d);v=[p,p+d*l*.35-s*w*.42,p+d*l*.35+s*w*.42,p+d*l*.35+n*w*cup,p+d*l*.78-s*w*.5+n*l*bend*.6,p+d*l*.78+s*w*.5+n*l*bend*.6,p+d*l*.78+n*(w*cup+l*bend*.6),p+d*l*.95-s*w*.28+n*l*bend*.9,p+d*l*.95+s*w*.28+n*l*bend*.9,p+d*l+n*l*bend]
    f=[(0,3,1),(0,2,3),(1,3,6,4),(3,2,5,6),(4,6,9,7),(6,5,8,9)];c=[c0*.7,c0*.86,c0*.86,c0*1.12,c1*.95,c1*.95,c1*1.12,c1,c1,c1];return v,f,c
class Fs:
    """копит перья в одну часть"""
    def __init__(s):s.v=[];s.f=[];s.c=[];s.w=[]
    def add(s,F,w):
        v,f,c=F;o=len(s.v);s.v+=list(v);s.f+=[tuple(i+o for i in q) for q in f];s.c+=list(c);s.w+=[w]*len(v)
    def part(s,mat='plain'):P=Part(np.array(s.v),s.f,'#fff',mat=mat);P.c=np.clip(np.array(s.c),0,1);P.w=s.w;return P
def birdie(name,S,L,r,span,ch,back,belly,head,wing,tip,tail,beak,leg,nk=.35,lh=.32,bill=(.22,.06),tl=.5,fan=.5,hr=.62,ex=None,eye='#0c0a08',flap=.3,amp=52,hook=False,bar=None,edge=None,spot=None,nw=1.,nf=720,fs=1.,extra=None):
    """S масштаб; L длина тела; r полутолщина; span полуразмах; ch хорда"""
    reset();rng.bit_generator.state=np.random.default_rng(len(name)*31+ord(name[-1])).bit_generator.state;q=np.random.default_rng(len(name)+ord(name[-1]))
    z=lh*S;L*=S;r*=S;span*=S;ch*=S;C=np.array([0,0,z+r]);nb=C+[0,-L*.36,r*.35];hd=nb+np.array([0,-nk*.42,nk])*S;hr*=r;tl_=tl*S
    B=dict(root=(None,(0,0,0),(0,0,.05)),body=('root',tuple(C),tuple(C+[0,-L*.4,0])),neck=('body',tuple(nb),tuple(hd)),head=('neck',tuple(hd),tuple(hd+[0,-hr*1.4,0])),tail=('body',tuple(C+[0,L*.42,r*.1]),tuple(C+[0,L*.42+tl_,r*.1])))
    for s,x in(('L',1),('R',-1)):
        sh=C+[x*r*.72,-L*.16,r*.42];B['w1'+s]=('body',tuple(sh),tuple(sh+[x*span*.42,0,0]));B['w2'+s]=('w1'+s,tuple(sh+[x*span*.42,0,0]),tuple(sh+[x*span,0,0]));h=C+[x*r*.42,L*.04,-r*.55];k=h*.5+np.array([x*r*.42,L*.02,0])*.5+[0,.035*S,0];B['l'+s]=('body',tuple(h),tuple(k));B['m'+s]=('l'+s,tuple(k),(x*r*.42,L*.02,0))
    R=Rig(B);hc,bc,wc,tc,kc=lin(head),lin(belly),lin(wing),lin(tip),lin(back)
    # единое тело: киль, грудь, зоб, гузка, голова
    E=lambda rr,p,c,b,rot=(0,0,0):ell(rr,c,18,13,bone=b,mat='plain').tr(p,rot)
    P=[E((r*.94,L*.46,r*.90),C+[0,.02*L,0],back,'body',(9,0,0)),E((r*.90,L*.32,r*.92),C+[0,-L*.14,-r*.12],belly,'body',(22,0,0)),E((r*.62,L*.26,r*.52),C+[0,L*.34,r*.10],back,'body',(4,0,0)),limb(nb+[0,L*.12,-r*.28],nb*.4+hd*.6,r*.74*nw,hr*.86,head,16,bone='neck',mat='plain'),limb(nb*.5+hd*.5,hd,hr*.92,hr*.86,head,16,bone='neck',mat='plain'),E((hr*.86,hr*1.06,hr*.92),hd+[0,-hr*.18,hr*.12],head,'head'),E((hr*.5,hr*.5,hr*.42),hd+[0,-hr*.86,hr*.02],head,'head')]
    for s,x in(('L',1),('R',-1)):P.append(limb(np.array(B['l'+s][1])+[0,0,r*.18],np.array(B['l'+s][2]),r*.40,.026*S,belly,12,bone='l'+s,mat='plain'))
    bd=fuse(P,max(.0035,r*.085),.42,3);b=surf(bd);n0=nb[2];q0=C[2]
    def pal(p,n):
        """окрас по месту: спина, брюхо, голова, крапины"""
        k=np.clip(.5-n[2]*.75-(p[2]-q0)/r*.35,0,1);c=kc*(1-k)+bc*k;h=np.clip((p[2]-(nb[2]*.45+hd[2]*.55))/(hr*.7)+.5,0,1)*np.clip((nb[1]+L*.10-p[1])/(L*.1),0,1);c=c*(1-h)+hc*h
        if spot is not None:
            u=SPOT(p,spot[1]/S,3.);c=c*(1-spot[2]*max(0,u*2.2)*(1-h*.6))+lin(spot[0])*spot[2]*max(0,u*2.2)*(1-h*.6)
        return c
    bd.c=np.array([pal(p,n)*.62 for p,n in zip(b.V,b.N)]);F=Fs()
    fl=lambda p:np.array([p[0]*.25/r*.4,1.,-.12]) if p[1]>nb[1]+L*.02 else np.array([0,.55,-1.])
    for i,p in pick(b,lambda p:p[2]>z*.55 and p[1]<C[1]+L*.52 and not(p[1]<hd[1]-hr*.72),int(nf),5):
        n=b.N[i];hd_=p[2]>nb[2]*.4+hd[2]*.6 and p[1]<nb[1]+L*.06;l=(hr*.42 if hd_ else r*.40)*fs*q.uniform(.8,1.2);c=pal(np.array(p),n)*q.uniform(.86,1.12);d=nz_(fl(p)+q.normal(size=3)*.10);F.add(feather(np.array(p)-n*l*.03,d+n*.10,n,l,l*.62,c*.80,(c*1.10 if edge is None or hd_ else c*.35+lin(edge)*.65),-.03),b.WD[i])
    M=[bd,F.part()]
    # клюв, глаза
    b0=hd+[0,-hr*1.22,hr*.0];bl,bw=bill[0]*S,bill[1]*S
    M+=[tube([b0+[0,bl*.35,bw*.12],b0-[0,bl*.35,-bw*.12],b0-[0,bl*.82,bl*.04],b0-[0,bl*1.0,bl*(.42 if hook else .1)]],[bw,bw*.78,bw*.40,.002*S],beak,12,bone='head',mat='bone'),tube([b0+[0,bl*.3,-bw*.42],b0-[0,bl*.45,bw*.42],b0-[0,bl*.82,bl*.06+bw*.2]],[bw*.62,bw*.42,.0015*S],beak,9,bone='head',mat='bone')]
    ry_=hr*(.17 if eye!='#0c0a08' else .15)
    for x in((-1,1) if nf<1000 else ()):
        o=hd+[x*hr*.2,-hr*.62,hr*.28];h=b.bvh.ray_cast(Vector((o+[x*hr*2,0,0]).tolist()),Vector((-x,0,0)));p=np.array(h[0]) if h[0] is not None else o+[x*hr*.7,0,0]
        if eye!='#0c0a08':M.append(ell(ry_*1.0,eye,12,9,bone='head',mat='gloss').tr(p))
        M+=[ell(ry_*(.72 if eye!='#0c0a08' else 1.),'#070606',11,8,bone='head',mat='gloss').tr(p+[x*ry_*.42,-ry_*.12,0]),ell(ry_*.22,'#ffffff',6,5,bone='head',glow=True).tr(p+[x*ry_*1.02,-ry_*.45,ry_*.42])]
    # хвост
    T=C+[0,L*.40,r*.16];F=Fs();n=9
    for lay,(ln,zz) in enumerate(((1.,0.),(.55,.010*S))):
        for i in range(n):
            a=(i-(n-1)/2)/((n-1)/2)*fan*(1 if lay==0 else .8);d=np.array([math.sin(a),math.cos(a),-.04]);F.add(feather(T+[math.sin(a)*r*.2,0,zz-.004*S*abs(i-4)],d,np.array([0,0,1.]),tl_*ln*(.92+.08*math.cos(a*2)),tl_*.24 if tl_<L*.7 else tl_*.17,lin(tail),lin(bar) if bar and lay==0 else lin(tail)*(1.25 if lay else 1.),0,.10),{'tail':1.})
    M.append(F.part())
    # ноги с настоящей пяткой и когтями
    for s,x in(('L',1),('R',-1)):
        k=np.array(B['m'+s][1]);f=np.array(B['m'+s][2]);M.append(tube([k+[0,-.004*S,.03*S],k,f+[0,0,.022*S],f+[0,0,.012*S]],[.0125*S,.0105*S,.0085*S,.010*S],leg,9,bone='m'+s,mat='skin'))
        for a_,ln in((-26,1.),(0,1.2),(26,1.),(180,.62)):
            u=np.array([math.sin(math.radians(a_)),-math.cos(math.radians(a_)),0]);t_=.060*S*ln;M+=[tube([f+[0,0,.016*S],f+u*t_*.5+[0,0,.017*S],f+u*t_+[0,0,.008*S]],[.0082*S,.0068*S,.0048*S],leg,7,bone='m'+s,mat='skin'),tube([f+u*t_*.96+[0,0,.009*S],f+u*(t_+.014*S)+[0,0,.010*S],f+u*(t_+.026*S)+[0,0,-.001*S]],[.0052*S,.0036*S,.0006*S],'#1a1613',6,bone='m'+s,mat='bone')]
        if name in('b_duck','b_gull'):M.append(Part([f+[0,0,.012*S]]+[f+np.array([math.sin(math.radians(a_)),-math.cos(math.radians(a_)),0])*.066*S*ln+[0,0,.008*S] for a_,ln in((-26,.95),(-13,.92),(0,1.12),(13,.92),(26,.95))],[(0,1,2),(0,2,3),(0,3,4),(0,4,5),(2,1,0),(3,2,0),(4,3,0),(5,4,0)],leg,bone='m'+s,mat='skin'))
    if ex:M+=ex(B,C,hd,hr,S)
    R.skin(M,'body')
    # сложенное крыло: кроющие, второстепенные, первостепенные ложатся по боку
    F=Fs()
    def side(u,v,x):
        """точка на боку: u вдоль спины (0 плечо .. 1 гузка), v вниз"""
        p=np.array([0,C[1]-L*.30+u*L*.74,q0+r*(.52-.95*v)+0.*u]);h=b.bvh.ray_cast(Vector((p+[x*r*3,0,0]).tolist()),Vector((-x,0,0)));o=np.array(h[0]) if h[0] is not None else p+[x*r*.35,0,0];n=np.array(h[1]) if h[0] is not None else np.array([x,0,.2]);n=n*np.sign(n[0]*x+1e-9);return o,n
    for s,x in(('L',1),('R',-1)):
        wd={'body':1.};up=np.array([0,0,1.])
        for i in range(8):   # первостепенные: длинные, сходятся над хвостом
            t=i/7;o,n=side(.40+.05*t,.60-.42*t,x);l=L*(.60+.22*t)+tl_*.18;tg=np.array([x*r*.10,C[1]+L*.40+tl_*(.10+.38*t),q0+r*(.16+.22*t)]);F.add(feather(o+n*(.004+.0016*i)*S,tg-o,n*.8+up*.35,l,ch*.27,tc*.9,tc,0,.12),wd)
        for i in range(8):   # второстепенные
            t=i/7;o,n=side(.26+.05*t,.80-.66*t,x);F.add(feather(o+n*(.015+.0016*i)*S,np.array([-x*.10,1.,-.10+.10*t]),n,L*(.44+.05*t),ch*.27,wc*.8,wc if not bar or i%2 else wc*.6+lin(bar)*.4,0,.12),wd)
        for row,(u0,ln,k) in enumerate(((.20,.30,.95),(.11,.24,1.05),(.03,.19,1.15))):   # кроющие черепицей
            for i in range(8):
                t=(i+.5*(row%2))/7.5;o,n=side(u0+.03*t,.84-.80*t,x);cc=wc*k*q.uniform(.9,1.1);F.add(feather(o+n*(.027+.006*row)*S,np.array([-x*.12,1.,-.12+.1*t]),n,L*ln,ch*.24,cc*.75,(cc*1.12 if edge is None else lin(edge)*.8+cc*.2),0,.16),wd)
    R.skin([F.part()],'fold')
    # раскрытое крыло
    W=[];
    for s,x in(('L',1),('R',-1)):
        F=Fs();sh=np.array(B['w1'+s][1]);W+=[tube([sh+[-x*r*.25,ch*.02,0],sh+[x*span*.2,-ch*.1,.012*S],sh+[x*span*.42,-ch*.14,0]],[ch*.19,ch*.15,ch*.10],wing,10,bone='w1'+s,mat='plain'),tube([sh+[x*span*.41,-ch*.14,0],sh+[x*span*.62,-ch*.11,0],sh+[x*span*.82,.0,0]],[ch*.105,ch*.07,ch*.02],wing,9,bone='w2'+s,mat='plain')]
        for sd in(1,-1):
            for lay,(m,ln,zz) in enumerate(((17,1.,0.),(15,.58,.010),(14,.36,.017),(12,.22,.024))):
                if sd<0 and lay>2:continue
                for i in range(m):
                    k=(i+.3)/m;X=x*span*(-.03+.80*k);bn='w1'+s if k<.55 else 'w2'+s;sw=x*(max(0,k-.48)*1.95)**1.45*1.05;d=np.array([math.sin(sw),math.cos(sw),0]);p=sh+[X,-ch*(.10-.03*lay)+ch*.10*max(0,k-.7),(zz+.0012*(i%2))*S*sd];prim=lay==0 and k>.52;l=ch*ln*(.94+(.55 if prim else .1)*max(0,k-.45));cc=(tc if k>.60 else wc*.86) if lay==0 else wc*(1.+.06*lay);
                    if sd<0:cc=cc*.55+bc*.45
                    F.add(feather(p,d+np.array([0,0,-.03*sd]),np.array([0,0,1.*sd]),l,span*(.088 if not prim else .066)*(1+.05*lay),cc*.82,(tc if lay==0 else cc*1.12 if edge is None else cc*.5+lin(edge)*.5),0,.10),{bn:1.})
        if nf>1000:   # у великана передний край крыла тоже покрыт мелким пером
            for i in range(260):
                k=q.uniform(.0,.96);an=q.uniform(-2.2,1.6);bn='w1'+s if k<.5 else 'w2'+s;rr=ch*np.interp(k,[0,.25,.5,.75,.96],[.19,.155,.115,.075,.03]);p=sh+np.array([x*span*(-.04+.86*k),-ch*np.interp(k,[0,.25,.5,.75,1],[-.02,.10,.14,.09,0])-math.cos(an)*rr*.9,math.sin(an)*rr*.9]);n=nz_(np.array([0,-math.cos(an),math.sin(an)]));cc=wc*q.uniform(.8,1.15);F.add(feather(p,nz_(np.array([x*.55,.8,.0])+n*.12),n,ch*.17*(1.2-.5*k),ch*.085,cc*.75,(cc*.5+lin(edge)*.5) if i%3==0 else cc*1.1,0,.14),{bn:1.})
        W.append(F.part())
    R.skin(W,'spread')
    G={}
    U=lambda t,k=1,p=0:math.sin(6.2832*(t*k+p));add=lambda *D:{b:tuple(np.sum([np.r_[np.array(d.get(b,()),float),np.zeros(6-len(d.get(b,())))] for d in D],0)) for b in set().union(*D)}
    lg=lambda a,b,c=0,e=0:{'lL':(a,0,0),'lR':(b,0,0),'mL':(c,0,0),'mR':(e,0,0)};snap=lambda v,k=5:max(-1,min(1,v*k))
    # птица смотрит рывками, переступает, чистит перо
    def idl(t):
        h=0;v=0
        for a,y,p_ in((.05,34,-4),(.16,-10,6),(.27,-46,0),(.38,-46,14),(.46,12,-8),(.82,40,4),(.92,0,0)):
            if t>a:k=sm(min(1,(t-a)/.018));h=h*(1-k)+y*k;v=v*(1-k)+p_*k
        pr=sm(max(0,min(1,(t-.55)/.05)))*sm(max(0,min(1,(.80-t)/.05)));nb_=pr*U(t,26)
        return add({'body':(1.*U(t,3)+3*pr,0,5*pr,0,0,-.010*S*pr),'neck':(-2*U(t,3)+18*pr,0,46*pr),'head':(v*(1-pr)+(44+7*nb_)*pr,0,h*(1-pr)+58*pr),'tail':(2*U(t,3,.3)+(9*U(t,12) if .47<t<.53 else 0),0,0)},{})
    R.anim('idle',7.5,idl)
    def wk(t):
        def ft(p):
            p%=1
            if p<.6:u=p/.6;return 24-48*u,0
            u=(p-.6)/.4;return -24+48*sm(u),46*math.sin(math.pi*u)
        a,c=ft(t);b_,e=ft(t+.5);hb=lambda t:(lambda p:(1-p/.62)*1. if p<.62 else (p-.62)/.38)((2*t)%1);k=hb(t)-.5;return add(lg(-a-c*.6,-b_-e*.6,c*1.35,e*1.35),{'body':(2,2.2*U(t),3*U(t),.004*S*U(t),0,.006*S*abs(U(t,1,.25))),'neck':(20*k,0,-3*U(t)),'head':(-20*k,0,0),'tail':(4*U(t,2,.3),0,4*U(t))})
    SPEED[(R.o.name,'walk')]=.16*S*4/.5*.5;R.anim('walk',.5,wk)
    def pk(t):
        u=sm(max(0,min(1,t/.12))) if t<.74 else sm((1-t)/.26);j=max(0,U(t,9))**2*(1 if .16<t<.7 else 0);sd=8*snap(U(t,2,.1),3);return add({'body':(27*u,0,0,0,.02*S*u,-.012*S*u),'neck':((58+16*j)*u,0,sd*u),'head':((18-16*j)*u,0,sd*.5*u),'tail':(-12*u+3*j,0,0)},lg(-27*u,-27*u))
    R.anim('graze',3.2,pk);R.anim('sleep',4.,lambda t:add(lg(-74,-74,96,96),{'body':(1*U(t),0,0,0,0,-lh*S*.70+.004*S*U(t)),'neck':(-34,0,0),'head':(28,0,150)}))
    def fl(t,A,b=0.):
        # мах: вниз быстрее, на подъёме кисть складывается; тело и голова компенсируют
        t2=t+.055*U(t);u=U(t2);up_=max(0,U(t2,1,.27));w={'lL':(78,0,0),'lR':(78,0,0),'mL':(30,0,0),'mR':(30,0,0),'neck':(34,0,0),'head':(-24+3*u*A/50,0,0),'body':(-6+2.5*U(t2,1,.2)*A/50,0,0,0,0,-.05*S*U(t2,1,.25)*A/50),'tail':(6*u*A/50,0,0)}
        for s,x in(('L',1),('R',-1)):w['w1'+s]=(-9*U(t2,1,.25)*A/50,-x*(b+A*u),x*(-6+10*up_*A/50));w['w2'+s]=(-14*U(t2,1,.2)*A/50,-x*(A*.66*U(t2,1,-.14)-6)+x*20*up_*A/50,x*(8+26*up_*A/50))
        return w
    R.anim('fly',flap,lambda t:fl(t,amp,8));R.anim('glide',3.,lambda t:add(fl(t,2.5,9),{'body':(0,3*U(t),0)}))
    R.anim('hurt',.3,lambda t:add({'body':(-20*math.sin(math.pi*t),0,14*math.sin(math.pi*t)),'neck':(-14*math.sin(math.pi*t),0,0)},{}))
    def dead(k):
        x,yw,rl=((1,24,158),(-1,-40,96),(1,64,12))[k]
        def f(t):
            u=sm(min(1,t*1.8));bn=math.sin(math.pi*min(1,max(0,(t-.5)*3)))*.02*S;dz=-(lh*S+r*(.02 if rl>120 else .10 if rl>60 else .12))*u;return add(lg((40 if rl>60 else -60)*u,(64 if rl>60 else 50)*u,(30 if rl>60 else 90)*u,-24*u),{'body':(6*u,x*rl*u,yw*u,0,0,dz+bn),'neck':((40 if rl>60 else 62)*u,0,x*50*u),'head':(20*u,x*20*u,x*20*u),'tail':(-6*u,0,0)})
        return f
    for i in range(3):R.anim('death%s'%('' if i==0 else i+1),.8,dead(i))
    if extra:extra(R,add,lg,fl,U,S)
    fin(name,R)
def crest(B,C,hd,hr,S):return [ell((hr*.3,hr*.12,hr*.5),'#c8281e',8,6,bone='head',mat='skin').tr(hd+[x*hr*.5,-hr*.35,hr*.72]) for x in(-1,1)]
def brow(B,C,hd,hr,S):return [ell((hr*.16,hr*.5,hr*.14),'#c8281e',8,6,bone='head',mat='skin').tr(hd+[x*hr*.72,-hr*.45,hr*.62]) for x in(-1,1)]
def owlx(B,C,hd,hr,S):return [lathe([(hr*.62,0),(hr*.5,hr*.1),(hr*.12,hr*.16)],16,'#e8dcc4',cap=False,bone='head',mat='plain').tr(hd+[x*hr*.42,-hr*1.02,hr*.12],(90,0,x*20)) for x in(-1,1)]+[ell(hr*.24,'#ffb02a',10,8,bone='head',mat='plain').tr(hd+[x*hr*.42,-hr*1.14,hr*.16]) for x in(-1,1)]+[ell(hr*.13,'#080606',8,6,bone='head',mat='plain').tr(hd+[x*hr*.42,-hr*1.33,hr*.17]) for x in(-1,1)]+[cone(hr*.2,hr*.6,'#7a5c40',5,bone='head',mat='fur').tr(hd+[x*hr*.55,-hr*.1,hr*.85],(0,x*18,0)) for x in(-1,1)]
def ringx(B,C,hd,hr,S):nb=np.array(B['neck'][1]);p=nb*.35+hd*.65;return [ell((hr*1.0,hr*.98,hr*.2),'#f4f4ee',14,6,bone='neck',mat='cloth').tr(p,(-28,0,0))]
def part():birdie('b_part',1.,.26,.092,.27,.13,'#8a6a48','#c4b49a','#c8783a','#7a5a3c','#a8906c','#a8562c','#8a8478','#b0a080',nk=.055,lh=.085,bill=(.032,.014),tl=.075,fan=.6,hr=.55,flap=.16,bar='#6a3a20',edge='#c8ae88',spot=('#4a3420',26,.5))
def ptar():birdie('b_ptar',1.05,.27,.095,.29,.135,'#eef2f6','#ffffff','#f6f8fa','#e8eef4','#ffffff','#20242a','#1a1c20','#e8ecf0',nk=.06,lh=.085,bill=(.03,.014),tl=.1,fan=.5,hr=.55,ex=brow,flap=.17,spot=('#b8c0c8',20,.4))
def grouse():birdie('b_grouse',1.5,.32,.12,.33,.17,'#23262c','#2c3036','#1f3a44','#3a2a20','#4a382a','#14161a','#d8ccac','#5a5248',nk=.13,lh=.12,bill=(.045,.022),tl=.25,fan=1.05,hr=.5,ex=brow,flap=.22,hook=True,bar='#3a3c40',nw=1.15)
def duck():birdie('b_duck',1.15,.33,.1,.33,.12,'#8c8478','#c8c4bc','#0f5a3c','#8a7e70','#2a3a6a','#e8e4da','#e0b02a','#e07a20',nk=.13,lh=.07,bill=(.075,.026),tl=.09,fan=.45,hr=.56,ex=ringx,flap=.17,edge='#b0a898')
def gull():birdie('b_gull',1.15,.3,.085,.52,.125,'#b0b8c2','#fafafa','#ffffff','#a8b2bc','#1a1c20','#ffffff','#f0b428','#e8a060',nk=.075,lh=.12,bill=(.06,.016),tl=.13,fan=.4,hr=.6,flap=.36,amp=42)
def raven():birdie('b_raven',1.2,.3,.085,.45,.16,'#16171d','#1c1e26','#14151b','#1a1c24','#0e0f14','#121318','#1c1c20','#1a1a1e',nk=.075,lh=.12,bill=(.075,.024),tl=.2,fan=.42,hr=.62,flap=.34,amp=46)
def owl():birdie('b_owl',1.35,.26,.11,.46,.2,'#8a6a48','#d8c4a0','#96754f','#7a5c40','#5a422c','#7a5c40','#3a3228','#d8c8a0',nk=.075,lh=.1,bill=(.03,.018),tl=.14,fan=.45,hr=.86,ex=owlx,flap=.42,amp=50,hook=True,bar='#4a3624',edge='#c8a878',spot=('#4a3420',22,.7),nw=1.5)
def eagle():birdie('b_eagle',1.9,.36,.105,.62,.23,'#4a3424','#5a4230','#8a6434','#3e2c1e','#1e1610','#e8e0d0','#f0b830','#e0b040',nk=.1,lh=.13,bill=(.075,.028),tl=.2,fan=.62,hr=.56,flap=.52,amp=40,hook=True,bar='#ffffff',edge='#7a5a3c',eye='#d8a020')
def seal():
    reset();B=dict(root=(None,(0,0,0),(0,0,.05)),body=('root',(0,.1,.22),(0,-.2,.24)),chest=('body',(0,-.2,.24),(0,-.5,.3)),neck=('chest',(0,-.5,.3),(0,-.68,.42)),head=('neck',(0,-.68,.42),(0,-.92,.46)),t1=('body',(0,.2,.2),(0,.5,.14)),t2=('t1',(0,.5,.14),(0,.85,.09)))
    for s,x in(('L',1),('R',-1)):B['f'+s]=('chest',(x*.2,-.36,.14),(x*.42,-.28,.03))
    R=Rig(B);c,c2='#6a7078','#b8bcc0';P=[ell((.25,.36,.22),c,16,11,bone='body',mat='skin').tr((0,.02,.23)),ell((.235,.3,.22),c,16,11,bone='chest',mat='skin').tr((0,-.3,.25)),limb((0,-.42,.27),(0,-.7,.44),.18,.125,c,13,bone='neck',mat='skin'),ell((.115,.14,.108),c,14,10,bone='head',mat='skin').tr((0,-.76,.46)),ell((.07,.075,.055),c2,11,8,bone='head',mat='skin').tr((0,-.87,.435)),limb((0,.16,.21),(0,.52,.14),.2,.11,c,13,bone='t1',mat='skin'),limb((0,.5,.14),(0,.74,.09),.11,.055,c,11,bone='t2',mat='skin'),ell((.18,.42,.12),c2,14,9,bone='body',mat='skin').tr((0,-.08,.1))]
    b=fuse(P,.0135,.45,5);q=np.random.default_rng(3)
    for i in range(len(b.v)):
        if b.v[i][2]>.2 and noise.noise(Vector(b.v[i]*7))>.28:b.c[i]=lin('#33373d')
    M=[b]+[ell(.0275,'#08080a',14,11,bone='head',mat='gloss').tr((x*.066,-.838,.497)) for x in(-1,1)]+[ell(.006,'#ffffff',5,4,bone='head',glow=True).tr((x*.080,-.860,.511)) for x in(-1,1)]+[ell((.026,.018,.018),'#141416',9,7,bone='head',mat='gloss').tr((0,-.94,.45))]+[tube([(x*.03,-.92,.43-.01*j),(x*(.12+.01*j),-.93,.42-.025*j)],[.003,.001],'#e8e4da',4,bone='head',mat='bone') for x in(-1,1) for j in range(3)]
    for s,x in(('L',1),('R',-1)):M+=[ell((.15,.075,.022),'#4a5058',11,7,bone='f'+s,mat='skin').tr((x*.31,-.3,.075),(0,x*24,x*28)),ell((.035,.15,.016),'#4a5058',9,6,bone='t2',mat='skin').tr((x*.06,.83,.07),(0,0,-x*20))]
    R.skin(M,'body');U=lambda t,k=1,p=0:math.sin(6.2832*(t*k+p))
    R.anim('idle',4.,lambda t:{'chest':(1.2*U(t),0,0),'neck':(-3*U(t),0,8*U(t,1,.2)),'head':(4*U(t,1,.1),0,14*U(t,1,.25)),'t2':(4*U(t,1,.3),0,0)})
    def crawl(a):return lambda t:{'body':(6*a*U(t),0,0,0,0,.05*a*max(0,U(t,1,.1))),'chest':(-12*a*U(t,1,.12),0,3*U(t)),'neck':(9*a*U(t,1,.2),0,0),'head':(-4*a*U(t),0,0),'t1':(-13*a*U(t,1,-.1),0,0),'t2':(-10*a*U(t,1,-.25),0,0),'fL':(0,-22*a*max(-.4,U(t,1,.3)),26*a*U(t)),'fR':(0,22*a*max(-.4,U(t,1,.3)),-26*a*U(t))}
    SPEED[(R.o.name,'walk')]=.45;SPEED[(R.o.name,'run')]=1.5;R.anim('walk',1.1,crawl(.7));R.anim('run',.55,crawl(1.2))
    R.anim('graze',3.,lambda t:{'neck':(16,0,10*U(t)),'head':(10+4*U(t,2),0,0)});R.anim('sleep',5.,lambda t:{'chest':(8+1.5*U(t),0,0),'neck':(26,0,14),'head':(20,18,0)})
    R.anim('attack1',.7,lambda t:{'neck':(-26*math.sin(math.pi*min(1,t*2)) if t<.5 else 22*math.sin(math.pi*(t-.5)*2),0,0),'head':(-10*math.sin(math.pi*t),0,0),'chest':(-12*math.sin(math.pi*min(1,t*2)) if t<.5 else 6*math.sin(math.pi*(t-.5)*2),0,0)})
    R.anim('hurt',.3,lambda t:{'neck':(-16*math.sin(math.pi*t),0,14*math.sin(math.pi*t)),'body':(0,0,-6*math.sin(math.pi*t))});R.anim('death',1.,lambda t:(lambda u:{'body':(0,74*u,0,0,0,-.03*u),'chest':(6*u,0,0),'neck':(20*u,0,12*u),'head':(10*u,0,0),'t2':(8*u,0,10*u)})(sm(min(1,t*1.3))));fin('seal',R)
def hare():
    from creatures import beast
    from rig import qbones,qanims
    reset();L,H=.36,.215;o=dict(w=.036,neck=.06,nup=.055,head=.088,hdrop=.34,tail=.05);B=qbones(L,H,o);g=lambda n,t=.5,d=(0,0,0):at(B,n,d,t)
    for s,x in(('L',1),('R',-1)):h=np.array(B['head'][1]);B['ear'+s]=('head',tuple(h+[x*.017,.004,.030]),tuple(h+[x*.032,.055,.135]))
    R=Rig(B);c,c2='#8a6d4c','#d9ccb4';E=lambda n,r,c,t=.5,d=(0,0,0),rot=(0,0,0):ell(r,c,16,11,bone=n,mat='fur').tr((0,0,0),rot).tr(g(n,t,d))
    P=[E('body',(.066,.092,.084),c,.35,(0,-.004,.008)),E('spine',(.058,.095,.066),c,.5,(0,0,.0)),E('chest',(.047,.075,.058),c,.5,(0,0,-.006)),E('spine',(.044,.11,.034),c2,.5,(0,0,-.042)),E('chest',(.036,.055,.040),c2,.8,(0,-.006,-.022)),limb(g('neck',0,(0,.02,-.012)),g('neck2',1),.044,.031,c,14,bone='neck',mat='fur'),E('head',(.034,.046,.038),c,.24,(0,0,.004)),limb(g('head',.35),g('head',.92,(0,0,-.002)),.031,.021,c,14,bone='head',mat='fur'),limb(g('head',.5,(0,0,-.014)),g('head',.9,(0,0,-.012)),.016,.011,c2,10,bone='head',mat='fur')]+[E('head',(.016,.020,.016),c,.70,(x*.012,0,-.006)) for x in(-1,1)]+[E('tail1',(.022,.026,.024),'#efe9dc',.6)]
    for s,x in(('L',1),('R',-1)):
        P+=[E('f%sU'%s,(.017,.025,.036),c,.25),limb(g('f%sU'%s,.2),g('f%sU'%s,1),.018,.0105,c,11,bone='f%sU'%s,mat='fur'),limb(g('f%sL'%s,0),g('f%sL'%s,1),.0105,.0072,c,10,bone='f%sL'%s,mat='fur'),limb(g('f%sF'%s,0),g('f%sF'%s,1,(0,-.012,0)),.0088,.0095,c2,9,bone='f%sF'%s,mat='fur'),E('b%sU'%s,(.032,.058,.058),c,.42,(-x*.004,.006,0)),limb(g('b%sU'%s,.3),g('b%sU'%s,1),.036,.020,c,12,bone='b%sU'%s,mat='fur'),limb(g('b%sL'%s,0),g('b%sL'%s,1),.021,.0105,c,11,bone='b%sL'%s,mat='fur'),limb(g('b%sF'%s,0),g('b%sF'%s,1,(0,-.03,0)),.0105,.0115,c2,10,bone='b%sF'%s,mat='fur')]
    bd=fuse(P,.0052,.5,3);b=surf(bd);q=np.random.default_rng(4);hy=g('head',0)[1]
    def pal(p,n):k=np.clip(.35-n[2]*1.1,0,1)*(p[2]<H*1.25);c_=lin(c)*(1-k)+lin(c2)*k;u=SPOT(p,55);return c_*(1-.30*max(0,u))*(1+.25*max(0,-u))*(1.0 if n[2]<.5 else .86)
    bd.c=np.array([pal(p,n)*.8 for p,n in zip(b.V,b.N)]);v=[];M=[bd]
    pts=pick(b,lambda p:p[2]>H*.16 and p[1]>hy-.045,3400,3);fl=lambda p,n:np.array([0,1.,-.30]) if p[2]>H*.62 else np.array([0,.35,-1.]);S1=strands(b,pts,lambda p:.022 if p[1]>hy+.02 else .008,.0018,c,c,fl,.0048,2,5,.22,'fur',.2)
    per=len(S1.v)//len(pts);bc_=np.array([pal(np.array(p),b.N[i])*q.uniform(.72,1.30) for i,p in pts]);t_=np.repeat(np.linspace(0,1,per//3),3);S1.c=np.clip((bc_[:,None,:]*(.66+.62*t_)[None,:,None]).reshape(-1,3),0,1);M.append(S1)
    for s,x in(('L',1),('R',-1)):
        a_,e_=g('ear'+s,0),g('ear'+s,1);d=e_-a_;ln=np.linalg.norm(d);d=d/ln;sd=nz_(np.cross(d,[x*.35,-1,.15]));fn=np.cross(sd,d);fn*=np.sign(-fn[1]);n1,m1=9,7;vv=[];cc=[]
        for k in range(n1):
            t=k/(n1-1);w=.0175*math.sin(math.pi*min(1,.16+t*.84))**.62*(1-.25*t)
            for j in range(m1):
                u=(j/(m1-1)-.5)*2;p=a_-d*.006+d*ln*t+sd*w*u+fn*(-.010*(1-u*u)*(1-.5*t));vv.append(p);cc.append(lin('#1d1713') if t>.84 else lin(c)*(.9 if abs(u)<.9 else 1.15))
        ff=[(k*m1+j,k*m1+j+1,(k+1)*m1+j+1,(k+1)*m1+j) for k in range(n1-1) for j in range(m1-1)];e1=Part(np.array(vv),ff,c,bone='ear'+s,mat='fur');e1.c=np.array(cc);e2=Part(np.array(vv)+fn*.0016,[f[::-1] for f in ff],c,bone='ear'+s,mat='skin');e2.c=np.array([lin('#c98d7c') if abs((i%m1)/(m1-1)-.5)<.36 and i//m1<7 else x_*1.1 for i,x_ in enumerate(cc)]);M+=[e1,e2]
        o_=g('head',.40);h=b.bvh.ray_cast(Vector((o_+[x*.09,0,.010]).tolist()),Vector((-x,0,0)));p=np.array(h[0]);M+=[ell(.0088,'#3a2212',12,9,bone='head',mat='gloss').tr(p-[x*.0032,0,0]),ell(.0062,'#050303',10,8,bone='head',mat='gloss').tr(p+[x*.0008,0,0]),ell(.0014,'#ffffff',5,4,bone='head',glow=True).tr(p+[x*.0062,-.002,.0032])]
        for j in range(5):p=g('head',.94);M.append(tube([p+[x*.010,0,-.003-.002*j],p+[x*(.030+.002*j),.004,-.002-.005*j],p+[x*(.048+.003*j),.012,-.003-.009*j]],[.0005,.0004,.0001],'#e8e2d6',4,bone='head',mat='bone'))
    M.append(ell((.0062,.0045,.0050),'#7a4a42',8,6,bone='head',mat='skin').tr(g('head',1.,(0,-.012,.001))))
    R.skin(M,'body');qanims(R,B,L,H,'hop');fin('hare',R)
BR=dict(b_part=part,b_ptar=ptar,b_grouse=grouse,b_duck=duck,b_gull=gull,b_raven=raven,b_owl=owl,b_eagle=eagle,seal=seal,hare=hare)
if __name__=='__main__':
    for n in (sys.argv[1:] or BR):BR[n]();print('OK',n,flush=True)
