def bell(sc,c='#5f7a5a',bone=None,glow=False):
    return lathe([(.02,1.),(.16,.97),(.3,.84),(.36,.6),(.42,.3),(.55,.06),(.6,0),(.52,0),(.36,.3),(.3,.6),(.0,.85)],18,c,cap=False,bone=bone,glow=glow,mat='metal').tr(sc=sc)
# ---------- паук / машина ----------
def spider(name,k=1.,c1='#4a4f55',c2='#2c3034',eye='#ff5a3c',machine=True,boss=False):
    reset();h=.55*k;B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,.1*k,h),(0,-.3*k,h)),'head':('body',(0,-.3*k,h),(0,-.6*k,h-.03))}
    ang=[-55,-20,20,55]
    for i in range(8):
        x=1 if i<4 else -1;a=math.radians(ang[i%4]);d=np.array([x*math.cos(a),math.sin(a),0]);n='leg%d'%i
        p0=np.array([0,0,h])+d*.2*k;p1=p0+d*.42*k+[0,0,.36*k];p2=p1+d*.42*k;p2[2]=0
        B[n+'U']=('body',tuple(p0),tuple(p1));B[n+'L']=(n+'U',tuple(p1),tuple(p2))
    R=Rig(B);P=[];Q=np.random.default_rng(5)
    def T(x,y,z):return np.array([x*k,y*k,h+z*k])
    if machine:
        # корпус из бронелистов поверх каркаса
        P+=[box((.44*k,.56*k,.2*k),c2,.06*k,bone='body',mat='metal').tr(T(0,.06,0))]
        P+=[box((.5*k,.15*k,.05*k),c1,.018*k,bone='body',mat='metal').tr(T(0,-.13+.155*q,.12+.02*math.sin(q*1.1)),(8-6*q,0,0)) for q in range(4)]
        P+=[box((.05*k,.17*k,.2*k),c1,.018*k,bone='body',mat='rusty' if q==1 else 'metal').tr(T(x*.255,-.1+.19*q,.0),(0,x*-14,0)) for x in(-1,1) for q in range(3)]
        P+=[ell(.014*k,'#9aa0a4',6,4,bone='body',mat='metal').tr(T(x*(.2-.05*(q%2)),-.18+.115*q/1.,.155+.012*math.sin(q))) for x in(-1,1) for q in range(5)]
        P+=[box((.3*k,.3*k,.07*k),c2,.025*k,bone='body',mat='metal').tr(T(0,.1,.19))]+[box((.24*k,.018*k,.04*k),'#1b1e21',.004*k,bone='body',mat='metal').tr(T(0,.0+.05*q,.23)) for q in range(5)]
        P+=[lathe([(.075*k,0),(.08*k,.03*k),(.08*k,.3*k),(.07*k,.34*k),(.03*k,.36*k)],14,'#7b6a35',bone='body',mat='rusty').tr(T(x*.19,.2,-.02),(-90,0,0)) for x in(-1,1)]+[lathe([(.086*k,0),(.086*k,.025*k)],14,'#3d4246',bone='body',mat='metal').tr(T(x*.19,.28+.13*q,-.02),(-90,0,0)) for x in(-1,1) for q in(0,1)]
        for x in(-1,1):
            for q in range(3):P.append(tube([T(x*(.1+.03*q),.32,.1),T(x*(.18+.05*q),.42,.2-.03*q),T(x*(.24+.03*q),.2,.24-.04*q),T(x*(.2+.03*q),-.1,.17),T(x*.1,-.26,.06)],[.014*k]*5,['#2a2d31','#6b3a2a','#3b3f34'][q],7,bone='body',mat='leather'))
        P+=[tube([T(.12,.2,.2),T(.125,.21,.5),T(.12,.2,.7)],[.018*k,.01*k,.008*k],'#5f6468',7,bone='body',mat='metal'),ell(.03*k,eye,9,7,bone='body',glow=True).tr(T(.12,.2,.72))]+[tube([T(-.1,.24,.2),T(-.15,.3,.62)],[.006*k,.003*k],'#5f6468',5,bone='body',mat='metal')]
        # голова-прожектор
        P+=[lathe([(.02*k,-.14*k),(.13*k,-.12*k),(.165*k,-.03*k),(.17*k,.05*k),(.15*k,.09*k),(.12*k,.085*k),(.115*k,.05*k)],18,c1,cap=False,bone='head',mat='metal').tr(T(0,-.42,.01),(90,0,0)),ell((.11*k,.035*k,.11*k),eye,16,10,bone='head',glow=True).tr(T(0,-.485,.01)),box((.36*k,.12*k,.035*k),c2,.012*k,bone='head',mat='metal').tr(T(0,-.45,.17),(-14,0,0))]
        P+=[ell((.03*k,.02*k,.03*k),eye,8,6,bone='head',glow=True).tr(T(x*.19,-.42,.06)) for x in(-1,1)]+[box((.05*k,.1*k,.1*k),c2,.015*k,bone='head',mat='metal').tr(T(x*.19,-.37,.04)) for x in(-1,1)]
        P+=[tube([T(x*.08,-.46,-.1),T(x*.12,-.6,-.17),T(x*.05,-.68,-.2)],[.022*k,.016*k,.004*k],'#5f6468',7,bone='head',mat='metal') for x in(-1,1)]
    else:
        ab=fuse([ell((.25*k,.35*k,.23*k),c1,20,14,bone='body',mat='chitin').tr(T(0,.32,.1)),ell((.07*k,.1*k,.07*k),c2,12,8,bone='body',mat='chitin').tr(T(0,.02,.03)),ell((.17*k,.2*k,.12*k),c2,16,11,bone='body',mat='chitin').tr(T(0,-.12,.0)),ell((.115*k,.12*k,.095*k),c2,14,10,bone='head',mat='chitin').tr(T(0,-.33,.02))],.018*k,.6,2);P.append(ab)
        P+=furcover(ab,lambda p:p[1]>.04*k and p[2]>h-.02*k,620,.085*k,.009*k,c1,'#8a6a4a',lambda p:[p[0]*.6,.8,.1],3,curl=.25)+furcover(ab,lambda p:p[1]<.0,230,.05*k,.007*k,c2,'#7a5c42',lambda p:[p[0],.3,.3],4,curl=.2)
        P+=[ell((.03*k,.055*k,.012*k),'#b5532e',8,5,bone='body',mat='chitin').tr(T(x*(.05+.02*q),.2+.1*q,.325-.018*q*q),(0,x*12,x*24)) for x in(-1,1) for q in range(3)]
        P+=[ell(r*k,eye,9,7,bone='head',glow=True).tr(T(x*dx,y,z)) for x in(-1,1) for r,dx,y,z in((.026,.032,-.435,.055),(.017,.07,-.415,.07),(.013,.055,-.4,.1),(.012,.09,-.375,.09))]
        P+=[tube([T(x*.04,-.42,-.02),T(x*.06,-.5,-.05),T(x*.045,-.53,-.12),T(x*.02,-.51,-.17)],[.034*k,.03*k,.018*k,.002*k],'#1c1512',9,bone='head',mat='chitin') for x in(-1,1)]+[tube([T(x*.09,-.4,-.02),T(x*.15,-.52,.0),T(x*.13,-.62,-.08)],[.018*k,.014*k,.006*k],c1,7,bone='head',mat='chitin') for x in(-1,1)]
    for i in range(8):
        for q,r1,r2 in(('U',.045,.032),('L',.034,.008)):
            n='leg%d%s'%(i,q);_,a,b=B[n];a=np.array(a);b=np.array(b);d=(b-a)/np.linalg.norm(b-a);L_=np.linalg.norm(b-a)
            if machine:
                P+=[limb(a,b,r1*.55*k,max(.014,r2*.6)*k,'#5f6468',9,bone=n,mat='metal'),tube([a+d*L_*.14,a+d*L_*.2,a+d*L_*.66,a+d*L_*.74],[r1*.9*k,r1*1.3*k,r1*(1.1 if q=='U' else .8)*k,r1*.5*k],c1 if q=='U' else c2,7,bone=n,mat='metal',smooth=False),tube([a+d*L_*.1+[0,0,-.05*k],(a+b)/2+[0,0,-.075*k],a+d*L_*.9+[0,0,-.03*k]],[.011*k]*3,'#2a2d31',6,bone=n,mat='leather')]
                if q=='L':P+=[tube([b-d*.13*k,b],[.03*k,.003*k],'#9aa0a4',6,bone=n,mat='metal',smooth=False)]
            else:
                c=a+d*L_*.5+[0,0,.03*k];P.append(tube([a,a+(c-a)*.5,c,c+(b-c)*.6,b],[r1*.8*k,r1*1.15*k,r1*.95*k,r2*1.05*k,r2*.6*k],c2 if q=='U' else c1,9,bone=n,mat='chitin'))
                pt=[a+d*L_*t+np.array([Q.uniform(-.02,.02),Q.uniform(-.02,.02),.02])*k for t in Q.uniform(.08,.92,34)];nn=[[Q.normal(),Q.normal(),abs(Q.normal())+.2] for _ in pt];P.append(tufts(pt,nn,[list(d*.7) for _ in pt],.06*k,.006*k,c2,'#8a6a4a',n,Q,jit=.3,curl=.2))
        if machine:P+=[lathe([(.052*k,-.045*k),(.06*k,-.03*k),(.06*k,.03*k),(.052*k,.045*k)],12,'#8a7a3c',bone='leg%dL'%i,mat='metal').tr((0,0,0),(90,0,math.degrees(math.atan2(*(np.array(B['leg%dU'%i][2])-B['leg%dU'%i][1])[[1,0]])))).tr(B['leg%dL'%i][1]),ell(.062*k,c2,10,7,bone='leg%dU'%i,mat='metal').tr(B['leg%dU'%i][1])]
    if boss:
        for i in range(60):
            a=Q.uniform(0,6.28);r=Q.uniform(.03,.25)*k;L_=Q.uniform(.12,.6)*k*(1-.5*r/(.25*k));P.append(lathe([(.03*k,0),(.045*k,L_*.12),(.04*k,L_*.72),(.002,L_)],6,['#5ff0dd','#2c8f8a','#3fc4b8'][i%3],bone='body',glow=i%3==0,smooth=False,mat='ice').tr((r*math.cos(a),r*math.sin(a)+.12*k,h+.14*k),(-math.sin(a)*46*r/(.25*k),math.cos(a)*46*r/(.25*k),0)))
        # торс, вросший в машину
        w='#b98b2d';to=fuse([ell((.12*k,.085*k,.13*k),w,16,11,bone='head',mat='cloth').tr(T(0,-.33,.4)),ell((.1*k,.08*k,.12*k),w,14,10,bone='head',mat='cloth').tr(T(0,-.31,.24)),ell((.05*k,.05*k,.05*k),w,10,8,bone='head',mat='cloth').tr(T(0,-.35,.52)),ell((.08*k,.085*k,.1*k),'#d0a03a',16,12,bone='head',mat='leather').tr(T(0,-.38,.6))]+[q for x in(-1,1) for q in(limb(T(x*.11,-.34,.45),T(x*.25,-.42,.28),.045*k,.036*k,w,12,bone='head',mat='cloth'),limb(T(x*.25,-.42,.28),T(x*.2,-.62,.3),.036*k,.026*k,w,12,bone='head',mat='cloth'),ell((.03*k,.05*k,.02*k),'#2a2d31',10,7,bone='head',mat='leather').tr(T(x*.19,-.66,.3)))],.013*k,.55,2)
        for v in range(len(to.v)):to.v[v]+=np.array(noise.noise_vector(Vector(to.v[v]*3.2)))*.02*k
        P.append(to)
        P+=[lathe([(.052*k,0),(.058*k,.012*k),(.05*k,.03*k)],20,'#3d4246',bone='head',mat='metal').tr(T(0,-.448,.61),(90,0,0)),ell((.047*k,.022*k,.047*k),'#5ff0dd',16,10,bone='head',glow=True).tr(T(0,-.47,.61))]+[lathe([(.02*k,0),(.03*k,.01*k),(.03*k,.05*k),(.02*k,.06*k)],12,'#3d4246',bone='head',mat='metal').tr(T(x*.045,-.45,.545),(100,0,x*24)) for x in(-1,1)]
        P+=[tube([T(x*.04,-.5,.53),T(x*.13,-.48,.4),T(x*.12,-.3,.3),T(x*.1,-.1,.2)],[.017*k]*4,'#2a2d31',9,bone='head',mat='leather') for x in(-1,1)]+[tube([T(-.13+.02*q,-.42+.012*q,.44-.05*q),T(0,-.435,.42-.05*q),T(.13-.02*q,-.42+.012*q,.44-.05*q)],[.01*k]*3,'#3b2a1e',6,bone='head',mat='leather') for q in range(3)]
        for i in range(16):
            a=i/16*6.283;P.append(tube([T(.11*math.cos(a),-.31+.08*math.sin(a),.2+.12*Q.random()),T(.17*math.cos(a),-.3+.13*math.sin(a),.14),T(.24*math.cos(a+.2),-.24+.2*math.sin(a+.2),.1)],[.012*k,.02*k,.006*k],'#3fc4b8' if i%3==0 else '#26343a',7,bone='head' ,glow=i%3==0,mat='chitin'))
    R.skin(P,'body')
    def walk(sp):
        def f(t):
            q={'body':(0,0,2*S(t),0,0,.02*k*S(2*t))}
            for i in range(8):
                p=(i%2)*.5+(0 if i<4 else .5);x=1 if i<4 else -1;q['leg%dU'%i]=(0,-x*22*max(0,S(t,p+.25)),x*sp*S(t,p));q['leg%dL'%i]=(0,-x*10*max(0,S(t,p+.25)),0)
            return q
        return f
    R.anim('idle',2.2,lambda t:{'body':(0,0,0,0,0,.025*k*S(t)),'head':(4*S(t,.3),0,8*S(t))});R.anim('walk',.8,walk(18));R.anim('run',.45,walk(27))
    def K(n,L_,ks):R.anim(n,L_,lambda t:lerpk(t,ks))
    up={'leg0U':(-60,0,20),'leg4U':(-60,0,-20),'leg1U':(-20,0,0),'leg5U':(-20,0,0)}
    K('attack1',.7,[(0,{}),(.38,{**up,'body':(-16,0,0,0,.12*k,.08*k)}),(.52,{'body':(10,0,0,0,-.25*k,-.08*k),'leg0U':(18,0,-20),'leg4U':(18,0,20),'head':(14,0,0)}),(1,{})])
    K('slam',1.3,[(0,{}),(.42,{**up,'body':(-30,0,0,0,.1*k,.34*k)}),(.54,{'body':(8,0,0,0,-.05*k,-.22*k)}),(.72,{'body':(6,0,0,0,0,-.2*k)}),(1,{})])
    K('cast',1.2,[(0,{}),(.45,{'body':(-10,0,0,0,0,.15*k),'head':(-20,0,0)}),(.8,{'body':(-8,0,0,0,0,.13*k),'head':(-14,0,8)}),(1,{})])
    K('hurt',.36,[(0,{}),(.3,{'body':(0,8,10,0,.08*k,-.08*k)}),(1,{})])
    K('death',1.1,[(0,{}),(.4,{'body':(6,14,20,0,0,-.2*k)}),(1,{'body':(4,10,30,0,0,-.36*k),**{'leg%dU'%i:(0,(-1 if i<4 else 1)*42,0) for i in range(8)},**{'leg%dL'%i:(0,(1 if i<4 else -1)*70,0) for i in range(8)}})])
    export(name,True)
# ---------- парящие ----------
def floater(name,kind):
    reset();B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,0,1.1),(0,0,1.5)),'ring':('body',(0,0,1.1),(0,0,1.6))}
    for i in range(6):
        a=i/6*6.283;d=np.array([math.cos(a),math.sin(a),0]);B['t%dU'%i]=('body',tuple(np.array([0,0,1.0])+d*.12),tuple(np.array([0,0,.75])+d*.2));B['t%dL'%i]=('t%dU'%i,B['t%dU'%i][2],tuple(np.array([0,0,.4])+d*.16))
    R=Rig(B);P=[]
    Q=np.random.default_rng(6)
    if kind=='wisp':
        P+=[ell(.085,'#f4ffd8',14,10,bone='body',glow=True).tr((0,-.03,1.17)),ell((.02,.02,.02),'#d8ffb0',7,5,bone='body',glow=True).tr((.12,-.16,1.3))]
        # клетка из корней, бородатый мох
        for i in range(9):
            a=i/9*6.283;c,sn=math.cos(a),math.sin(a);P.append(tube([(.03*c,.03*sn,1.52),(.15*c,.15*sn+.01,1.42),(.23*c+.02*sn,.22*sn,1.2),(.17*c,.17*sn,.98),(.07*c,.07*sn,.86)],[.012,.026,.024,.022,.012],['#4a3a28','#4d5b45','#3f3122'][i%3],7,bone='body',mat='bark'))
        P+=[tube([(.03*c,.0,1.5),(.1*c,.05,1.66),(.24*c,.02,1.74),(.3*c,-.06,1.9)],[.026,.02,.013,.002],'#4a3a28',7,bone='body',mat='bark') for c in(-1,1)]+[tube([(.17*c,.03,1.7),(.2*c,.1,1.83)],[.012,.002],'#4a3a28',5,bone='body',mat='bark') for c in(-1,1)]
        pt=[];nn=[];fl=[]
        for i in range(260):
            a=Q.uniform(0,6.283);z=Q.uniform(-.25,.95);r=math.sqrt(1-min(.99,z*z));pt.append((.23*r*math.cos(a),.23*r*math.sin(a)+.02,1.2+.3*z));nn.append((r*math.cos(a),r*math.sin(a),z));fl.append((.2*math.cos(a),.2*math.sin(a)+.1,-1))
        keep=[i for i in range(260) if not(pt[i][1]<-.08 and abs(pt[i][0])<.12)]
        P.append(tufts([pt[i] for i in keep],[nn[i] for i in keep],[fl[i] for i in keep],.34,.026,'#3d4a35','#8fa36a','body',Q,mat='moss',curl=.3,jit=.4))
        for i in range(6):
            for n,L_ in(('U',.3),('L',.42)):
                _,a,b=B['t%d%s'%(i,n)];P.append(tube([a,b],[.024,.02] if n=='U' else [.02,.003],'#4a3a28',7,bone='t%d%s'%(i,n),mat='bark'));pt=[np.array(a)+(np.array(b)-a)*t for t in Q.uniform(0,1,9)];P.append(tufts(pt,[[Q.normal(),Q.normal(),0] for _ in pt],[(0,0,-1)]*9,.2,.016,'#4d5b45','#9ab070','t%d%s'%(i,n),Q,mat='moss',curl=.25))
            P.append(ell(.014,'#d8ffb0',6,5,bone='t%dL'%i,glow=True).tr(B['t%dL'%i][2]))
    else:
        cr=lambda r,L_:[(r*.55,-L_*.32),(r,-L_*.05),(r*.92,L_*.4),(.002,L_)]
        P+=[rock(.2,'#26343a',2,.35,(1,1,1.5),3,bone='body',mat='ice').tr((0,.02,1.2)),ell(.075,'#e6fffb',12,9,bone='body',glow=True).tr((0,-.17,1.24))]
        for i in range(26):
            d=Q.normal(size=3);d/=np.linalg.norm(d)
            if d[1]<-.55:continue
            q=Vector((0,0,1)).rotation_difference(Vector(d)).to_euler();P.append(lathe(cr(Q.uniform(.03,.06),Q.uniform(.12,.4)),6,['#2c8f8a','#6ff0e0','#1f5c66'][i%3],bone='body',glow=i%4==1,smooth=False,mat='ice').tr((0,0,0),[math.degrees(a) for a in q]).tr(np.array([0,.02,1.2])+d*.17*np.array([1,1,1.4])))
        for i in range(14):
            a=i/14*6.283;L_=.22+.2*Q.random();P.append(lathe(cr(.045,L_),6,['#6ff0e0','#2c8f8a'][i%2],bone='ring',glow=i%2==0,smooth=False,mat='ice').tr((.42*math.cos(a),.42*math.sin(a),1.05+.12*(i%3)),(Q.uniform(-20,20),14*math.cos(a),0)))
        P+=[lathe(cr(.032,.34),6,'#6ff0e0' if i%2 else '#1f5c66',bone='t%dU'%i,glow=i%2==1,smooth=False,mat='ice').tr(np.array(B['t%dU'%i][1])-[0,0,.05],(180,0,0)) for i in range(6)]
    R.skin(P,'body')
    def base(t,am=1.):
        q={'body':(3*S(t),3*S(t,.25),0,0,0,.09*S(t)),'ring':(0,0,60*t)}
        for i in range(6):q['t%dU'%i]=(10*am*S(t,i/6),10*am*S(t,i/6+.25),0);q['t%dL'%i]=(16*am*S(t,i/6-.12),0,0)
        return q
    R.anim('idle',2.4,lambda t:base(t));R.anim('walk',1.6,lambda t:add(base(t),{'body':(14,0,0)}));R.anim('run',1.,lambda t:add(base(t,1.6),{'body':(24,0,0)}))
    f=lambda a:lambda t:add(base(t),lerpk(t,a))
    R.anim('attack1',.8,f([(0,{}),(.4,{'body':(-26,0,0,0,.2,.1)}),(.55,{'body':(24,0,0,0,-.35,0)}),(1,{})]));R.anim('cast',1.2,f([(0,{}),(.45,{'body':(-10,0,0,0,0,.25),'ring':(0,0,160)}),(.62,{'body':(14,0,0,0,0,.1),'ring':(0,0,300)}),(1,{'ring':(0,0,360)})]));R.anim('slam',1.3,f([(0,{}),(.42,{'body':(0,0,0,0,0,.5)}),(.54,{'body':(0,0,0,0,0,-.5)}),(1,{})]))
    R.anim('hurt',.36,f([(0,{}),(.3,{'body':(-20,10,0,0,.15,0)}),(1,{})]));R.anim('death',1.,f([(0,{}),(1,{'body':(60,30,0,0,0,-1.0)})]));export(name,True)
def boss6():
    reset();B={'root':(None,(0,0,0),(0,0,.5)),'body':('root',(0,0,3.2),(0,0,4.6)),'head':('body',(0,-.9,3.4),(0,-1.6,3.4)),'ring':('body',(0,0,3.3),(0,0,4.3)),'ring2':('body',(0,0,3.3),(0,.8,3.3))}
    for i in range(6):
        a=(i+.5)/6*6.283;d=np.array([math.cos(a),math.sin(a),0]);p=[np.array([0,0,2.8])+d*.9,np.array([0,0,3.6])+d*2.2,np.array([0,0,1.6])+d*3.1,np.array([0,0,.1])+d*3.0]
        for j,n in enumerate('UML'):B['t%d%s'%(i,n)]=('body' if j==0 else 't%d%s'%(i,'UML'[j-1]),tuple(p[j]),tuple(p[j+1]))
    R=Rig(B);Q=np.random.default_rng(9);D=math.degrees
    bd=fuse([ell((1.2,1.15,1.35),'#171a26',26,18,bone='body',mat='chitin').tr((0,.05,3.2)),ell((.85,.8,.9),'#171a26',20,14,bone='body',mat='chitin').tr((0,.35,4.1)),ell((.75,.55,.95),'#1f2333',20,14,bone='head',mat='chitin').tr((0,-.8,3.4))],.06,.55,2).noise(.1,1.6);P=[bd]
    P+=furcover(bd,lambda p:p[1]>-.75 or p[2]>4.1,1500,.62,.085,'#0e1018','#3a4260',lambda p:[p[0]*.35,p[1]*.35+.1,-1],2,curl=.35,mat='fur')
    # костяная маска с резьбой
    mk=ell((.62,.2,.86),'#e6dec8',30,22,bone='head',mat='bone')
    for v in range(len(mk.v)):
        x,y,z=mk.v[v];ax=abs(x)
        if y<0:
            e=math.exp(-((ax-.24)/.13)**2-((z-.2)/.12)**2);mk.v[v][1]+=.16*e;mk.v[v][1]-=.09*math.exp(-(x/.07)**2-((z+.02)/.28)**2);mk.v[v][1]-=.05*math.exp(-((ax-.3)/.2)**2-((z-.38)/.06)**2);mk.v[v][1]+=.07*math.exp(-(x/.2)**2-((z+.48)/.05)**2);mk.c[v]*=1-.75*e
        mk.v[v][0]*=1-.28*max(0,-z)
    P.append(mk.tr((0,-1.38,3.42)))
    P+=[ell((.07,.05,.05),'#9fd8ff',12,8,bone='head',glow=True).tr((x*.24,-1.44,3.62)) for x in(-1,1)]
    P+=[tube([(x*.1,-1.6,4.1),(x*.3,-1.58,3.95),(x*.48,-1.46,3.6),(x*.42,-1.47,3.2)],[.016,.022,.02,.006],'#9fd8ff',7,bone='head',glow=True) for x in(-1,1)]+[tube([(0,-1.585,4.2),(0,-1.62,3.9)],[.012,.018],'#9fd8ff',7,bone='head',glow=True)]
    for x in(-1,1):
        P+=[tube([(x*.35,-1.1,4.1),(x*.7,-1.05,4.6),(x*.85,-1.2,5.2),(x*.6,-1.35,5.75)],[.14,.12,.08,.008],'#cdbf9f',12,bone='head',mat='bone'),tube([(x*.7,-1.05,4.6),(x*1.15,-1.1,4.95),(x*1.3,-1.3,5.4)],[.08,.05,.006],'#cdbf9f',10,bone='head',mat='bone'),tube([(x*.84,-1.18,5.1),(x*1.05,-1.3,5.6)],[.05,.005],'#cdbf9f',9,bone='head',mat='bone')]
        P+=[tube([(x*(.12+.1*q),-1.36,2.75+.03*q),(x*(.13+.1*q),-1.5,2.45),(x*(.1+.09*q),-1.42,2.15+.07*q)],[.035,.025,.004],'#2a2f42',7,bone='head',mat='chitin') for q in range(5)]
    # железное кольцо-антенна
    P+=[lathe([(1.96,-.05),(2.04,-.05),(2.04,.05),(1.96,.05),(1.96,-.05)],48,'#3b3f52',cap=False,bone='ring',mat='metal').tr((0,0,3.3+.2*z)) for z in(-1,1)]
    for i in range(22):
        a=i/22*6.283;p=(2.0*math.cos(a),2.0*math.sin(a),3.3);P+=[box((.1,.08,.56),'#5f6468',.025,bone='ring',mat='rusty' if i%4==0 else 'metal').tr(p,(0,0,D(a))),box((.03,.1,.26),'#9fd8ff',.008,bone='ring',glow=True).tr(p,(0,0,D(a)))]
        if i%2:P.append(tube([(2.0*math.cos(a),2.0*math.sin(a),3.58),(2.05*math.cos(a),2.05*math.sin(a),4.0+.2*(i%3))],[.018,.006],'#5f6468',6,bone='ring',mat='metal'))
    P+=[tube([(2.7*math.cos(i/40*6.283),0,3.3+2.7*math.sin(i/40*6.283)) for i in range(41)],[.045]*41,'#4a3423',7,bone='ring2',mat='bark')]
    for i in range(16):
        a=i/16*6.283;P.append(bell(.32,'#b5803f' if i%3 else '#5f7a5a',bone='ring2').tr((2.7*math.cos(a),0,3.0+2.7*math.sin(a))))
    for i in range(6):
        aa=(i+.5)/6*6.283
        for n,r1,r2 in(('U',.3,.24),('M',.24,.17),('L',.17,.06)):
            bn='t%d%s'%(i,n);_,a,b=B[bn];a=np.array(a);b=np.array(b);P.append(limb(a,b,r1,r2,'#1a1d29',14,bone=bn,mat='chitin'));d=b-a;L_=np.linalg.norm(d);d/=L_;up=np.cross(d,[-math.sin(aa),math.cos(aa),0]);up*=np.sign(up[2]+1e-6 if n!='L' else up@[math.cos(aa),math.sin(aa),0]+1e-6)
            for q in range(5):
                t=.1+.18*q;r=r1+(r2-r1)*t;p=a+d*L_*t+up*r*.55;P.append(cone(r*.75,r*(1.5-.12*q),'#2a2f42' if q%2 else '#38405a',7,bone=bn,smooth=False,mat='chitin').tr((0,0,0),[D(x) for x in Vector((0,0,1)).rotation_difference(Vector(up*.75+d*.8)).to_euler()]).tr(p))
            P+=[tube([a+up*-r1*.7+d*L_*.1,(a+b)/2-up*(r1+r2)*.46,a-up*r2*.7+d*L_*.92],[.03,.035,.02],'#9fd8ff',7,bone=bn,glow=True)] if n!='L' else []
        e=np.array(B['t%dL'%i][2])
        for j in range(5):
            q=aa-1.1+j*.55;P.append(tube([e+[0,0,.05],e+[.24*math.cos(q),.24*math.sin(q),.12],e+[.46*math.cos(q),.46*math.sin(q),.02],e+[.58*math.cos(q),.58*math.sin(q),-.1]],[.07,.06,.045,.006],'#cdbf9f' if j%2 else '#8f8d86',9,bone='t%dL'%i,mat='bone'))
    R.skin(P,'body')
    def base(t,am=1):
        q={'body':(3*S(t),2*S(t,.25),0,0,0,.18*S(t)),'ring':(0,0,60*t),'ring2':(0,22.5*t,0),'head':(4*S(t,.2),0,8*S(t))}
        for i in range(6):
            a=(i+.5)/6*6.283;w=S(t,i/6)*am;ax=(-math.sin(a),math.cos(a))
            q['t%dU'%i]=(7*w*ax[0],7*w*ax[1],4*w);q['t%dM'%i]=(9*w*ax[0],9*w*ax[1],0)
        return q
    R.anim('idle',4.,lambda t:base(t));R.anim('walk',2.,lambda t:add(base(t,1.6),{'body':(8,0,0)}));R.anim('run',1.4,lambda t:add(base(t,2.),{'body':(12,0,0)}))
    def arm(i,u,m):
        a=(i+.5)/6*6.283;ax=(-math.sin(a),math.cos(a));return {'t%dU'%i:(u*ax[0],u*ax[1],0),'t%dM'%i:(m*ax[0],m*ax[1],0)}
    allu=lambda u,m:add(*[arm(i,u,m) for i in range(6)]);fr=lambda u,m:add(arm(4,u,m),arm(3,u,m),arm(5,u*.4,m*.4))
    f=lambda ks:lambda t:add(base(t),lerpk(t,ks))
    R.anim('attack1',1.1,f([(0,{}),(.42,add(fr(-55,-30),{'body':(-10,0,0)})),(.55,add(fr(22,-14),{'body':(14,0,0,0,-.5,-.3)})),(1,{})]));R.anim('slam',1.5,f([(0,{}),(.42,add(allu(-52,-26),{'body':(0,0,0,0,0,.9)})),(.54,add(allu(16,10),{'body':(0,0,0,0,0,-.9)})),(.72,add(allu(14,8),{'body':(0,0,0,0,0,-.8)})),(1,{})]))
    R.anim('cast',1.6,f([(0,{}),(.45,add(allu(-26,-40),{'head':(-22,0,0),'ring':(0,0,120)})),(.8,add(allu(-20,-36),{'head':(-18,0,0),'ring':(0,0,240)})),(1,{'ring':(0,0,300)})]));R.anim('hurt',.4,f([(0,{}),(.3,{'body':(-8,4,0,0,.2,0)}),(1,{})]));R.anim('death',3.,f([(0,{}),(.4,add(allu(-40,-40),{'body':(-16,0,0,0,0,.6)})),(1,add(allu(-30,40),{'body':(24,20,0,0,0,-2.6)}))]));export('boss6',True)
def bird():
    reset();P=[ell((.05,.14,.05),'#2b2f36',8,6).tr((0,0,0)),Part([(0.03,-.06,.02),(.36,-.02,.03),(.33,.1,.03),(.03,.09,.02),(-.03,-.06,.02),(-.36,-.02,.03),(-.33,.1,.03),(-.03,.09,.02)],[(0,1,2,3),(7,6,5,4)],'#3a3f48'),Part([(0,.1,.01),(.06,.24,.01),(-.06,.24,.01)],[(0,1,2)],'#2b2f36')];to_mesh(P,'bird',False);export('bird')
