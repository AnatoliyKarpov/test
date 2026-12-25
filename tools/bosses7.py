# два новых стража 1.7: Трубач (жук-холм с рогом-трубой) и Неясыть (огромная сова). python3 bosses7.py [boss1|boss2]
import sys;sys.path.insert(0,__file__.rsplit('/',1)[0])
AR=sys.argv[1:];sys.argv=sys.argv[:1]
from birds import *
from scipy.spatial.transform import Rotation as Ro
V3=lambda *a:np.array(a,float)
def bez(P,n):
    """гладкая кривая через точки"""
    P=np.array(P,float);t=np.linspace(0,len(P)-1,n);o=[]
    for x in t:
        i=min(int(x),len(P)-2);u=x-i;a,b,c,d=P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)];o.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return np.array(o)
# ================= ТРУБАЧ =================
HIP={0:V3(.62,-1.02,1.18),1:V3(.86,-.10,1.12),2:V3(.80,.86,1.10)};KN={0:V3(1.42,-1.62,1.98),1:V3(1.92,-.12,2.02),2:V3(1.62,1.50,1.95)};FT={0:V3(1.72,-2.30,0),1:V3(2.42,-.14,0),2:V3(2.02,2.20,0)};BH=V3(0,.1,1.45)
def beetle():
    reset();rng.bit_generator.state=np.random.default_rng(5).bit_generator.state;q=np.random.default_rng(12)
    B=dict(root=(None,(0,0,0),(0,0,.1)),body=('root',tuple(BH),(0,-.5,1.45)),pron=('body',(0,-.72,1.55),(0,-1.4,1.55)),head=('pron',(0,-1.52,1.38),(0,-2.0,1.38)),horn=('head',(0,-1.95,1.52),(0,-2.6,1.8)))
    for s,x in(('L',1),('R',-1)):
        B['ely'+s]=('body',(x*.20,-.62,2.15),(x*.9,.6,2.2));B['wing'+s]=('body',(x*.40,-.40,2.02),(x*1.6,.2,2.1));B['mand'+s]=('head',(x*.20,-1.92,1.20),(x*.26,-2.3,1.12));B['ant'+s]=('head',(x*.30,-1.86,1.48),(x*.8,-2.2,1.8))
        for k in range(3):
            m=V3(x,1,1);B['u%d%s'%(k,s)]=('body',tuple(HIP[k]*m),tuple(KN[k]*m));B['l%d%s'%(k,s)]=('u%d%s'%(k,s),tuple(KN[k]*m),tuple(FT[k]*m))
    R=Rig(B);D1,D2,D3='#1f2a22','#33422f','#56603a';BR='#a87838';M=[];WG=[]
    # тело и брюшко кольцами
    M.append(ell((1.02,1.62,.78),'#2a241c',28,18,bone='body',mat='chitin').tr((0,.45,1.45)).noise(.02,4))
    for i in range(6):M.append(lathe([(.98-.10*i*(i/6),-.05),(1.03-.10*i*(i/6),.02),(.98-.10*i*(i/6),.09)],30,'#3a3226',cap=False,bone='body',mat='chitin').tr((0,0,0),(90,0,0),(1,.72,1)).tr((0,.30+.27*i,1.36+.01*i)))
    # надкрылья: две половины панциря, борозды, край с шипами
    for s,x in(('L',1),('R',-1)):
        V=[];F=[];C=[];nu,nv=34,20
        for i in range(nu):
            for j in range(nv):
                a=i/(nu-1);b=j/(nv-1);y=-.86+3.05*a;w=1.24*math.sin(math.pi*(a*.90+.07))**.55;h=.98*math.sin(math.pi*(a*.86+.12))**.62;an=b*1.72;rd=1+.022*math.cos(b*34)*(1-.3*a)+.018*noise.noise(Vector((a*5,b*5,x)));px=x*max(.012,w*math.sin(an)*rd);pz=1.42+h*math.cos(an)*rd;V.append((px,y+.10*b*b,pz));t=np.clip(.45+.55*math.cos(an)+.35*noise.noise(Vector((a*3,b*4,9))),0,1);C.append(lin(D1)*(1-t)+lin(D3)*t)
        for i in range(nu-1):
            for j in range(nv-1):
                k=i*nv+j;f=(k,k+1,k+nv+1,k+nv);F.append(f if x<0 else f[::-1])
        P=Part(V,F,D2,bone='ely'+s,mat='chitin');P.c=np.array(C);In=Part(np.array(V)*[.965,1,.985]+[0,0,-.03],[f[::-1] for f in F],'#4a2f1c',bone='ely'+s,mat='chitin');M+=[P,In]
        M.append(tube([np.array(V[i*nv+nv-1])+[x*.01,0,0] for i in range(nu)],[.045]*nu,BR,8,bone='ely'+s,mat='metal'));M.append(tube([np.array(V[i*nv])+[x*.02,0,.012] for i in range(nu)],[.028]*nu,D1,7,bone='ely'+s,mat='chitin'))
        for i in range(7):p=np.array(V[(4+4*i)*nv+nv-1]);M.append(tube([p,p+[x*.13,.05,-.02],p+[x*.20,.12,.03]],[.05,.032,.004],'#c2a778',7,bone='ely'+s,mat='bone'))
        # на спине живёт луг: мох, трава, цветы, камни с насечками
        A=np.array(V).reshape(nu,nv,3)
        pt=lambda a,b:A[min(nu-1,int(a*nu)),min(nv-1,int(b*nv))]
        for i in range(26):
            a,b=q.uniform(.10,.86),q.uniform(.02,.52)*(1-.3*abs(a_-.5) if (a_:=q.uniform(0,1)) else 1);p=pt(a,b);M.append(ell((q.uniform(.12,.26),q.uniform(.14,.30),q.uniform(.035,.075)),['#4d6433','#3f5528','#5f7a3a'][i%3],12,7,bone='ely'+s,mat='moss').tr(p+[0,0,-.005],(0,x*math.degrees(b*1.55),q.uniform(0,180))).noise(.03,6))
        G=Fs()
        for i in range(560):
            a,b=q.uniform(.06,.92),q.uniform(.0,.50)**1.0;p=pt(a,b);n=nz_(V3(x*math.sin(b*1.72),0,math.cos(b*1.72)*1.2));l=q.uniform(.14,.34)*(1 if noise.noise(Vector((p[0]*2,p[1]*2,3)))>-.15 else .5);d=nz_(n+q.normal(size=3)*.28+[0,.18,0]);c=lin(['#5f7a34','#7d9444','#4a642a','#98a04c'][i%4])*q.uniform(.8,1.15);G.add(feather(p-n*.02,d,nz_(q.normal(size=3)),l,.020,c*.55,c*1.15,.10,.05),{'ely'+s:1.})
        M.append(G.part('leaf'))
        for i in range(13):
            a,b=q.uniform(.14,.82),q.uniform(.02,.42);p=pt(a,b)+[0,0,.02];h=q.uniform(.18,.30);c=['#e8dcf0','#e8b83a','#c86a8a','#7a8ad8'][i%4];M+=[tube([p,p+[x*.02,.02,h]],[.008,.005],'#4f7a3a',5,bone='ely'+s,mat='leaf')]+[ell((.045,.022,.010),c,7,4,bone='ely'+s,mat='leaf').tr((.036,0,0)).tr((0,0,0),(0,-18,60*k)).tr(p+[x*.02,.02,h]) for k in range(6)]+[ell(.018,'#d8a03a',6,4,bone='ely'+s,mat='leaf').tr(p+[x*.02,.02,h+.008])]
        for (a,b,h) in((.30,.16,.52),(.55,.30,.40),(.74,.12,.34)):
            p=pt(a,b);M+=[rock(.20,'#7d7f7c',3,.22,(.75,.55,h/.26),int(h*100),bone='ely'+s,mat='stone').tr(p+[0,0,h*.32],(q.uniform(-8,8),x*(8+b*50),q.uniform(0,90)))];M+=[box((.012,.02,.10),'#ffcf7a',.002,bone='ely'+s,glow=True).tr(p+[x*.02+.05*(k-1),-.115,h*.45+.03*(k%2)],(0,25*(k-1),0)) for k in range(3)]
        # перепончатое крыло под панцирем
        W=[(x*.38,-.35,1.98)];nw=13
        for i in range(nw):u=i/(nw-1);an=-.35+1.9*u;W.append((x*(.38+2.35*math.cos(an)*(1-.12*u)),-.35+2.2*math.sin(an),1.98-.10*u))
        WG.append(w_:=Part(W,[(0,1+i,2+i) for i in range(nw-1)]+[(0,2+i,1+i) for i in range(nw-1)],'#c9a45a',bone='wing'+s,mat='leaf'));WG+=[tube([W[0],W[1+i]],[.018,.005],'#6b4a24',5,bone='wing'+s,mat='chitin') for i in range(0,nw,2)]
    # переднеспинка с гребнем
    M.append(ell((1.02,.74,.72),D2,28,18,bone='pron',mat='chitin').tr((0,-1.04,1.56),(8,0,0)).noise(.03,5));M.append(ell((.72,.30,.40),D1,20,12,bone='pron',mat='chitin').tr((0,-1.48,1.44)))
    for x in(-1,1):M+=[tube([(x*.52,-1.10,2.12),(x*.62,-1.30,2.50),(x*.54,-1.62,2.76)],[.15,.085,.008],'#8a7048',10,bone='pron',mat='bone'),tube([(x*.92,-1.02,1.66),(x*1.22,-1.18,1.80),(x*1.36,-1.40,1.78)],[.11,.06,.006],'#8a7048',9,bone='pron',mat='bone')]
    M+=[tube(bez([(-.90,-1.32,1.30),(-.55,-1.62,1.92),(0,-1.72,2.16),(.55,-1.62,1.92),(.90,-1.32,1.30)],22),[.055]*22,BR,8,bone='pron',mat='metal')]
    for i in range(9):a=-1.1+2.2*i/8;M.append(ell((.030,.030,.030),'#ffcf7a',8,6,bone='pron',glow=True).tr((.80*math.sin(a),-1.62+.16*abs(math.sin(a)),1.52+.52*math.cos(a))))
    # голова, глаза, жвалы, усы
    M.append(ell((.50,.50,.42),D1,24,16,bone='head',mat='chitin').tr((0,-1.80,1.38)).noise(.015,6));M.append(ell((.36,.22,.14),D2,16,10,bone='head',mat='chitin').tr((0,-2.18,1.22),(14,0,0)))
    for s,x in(('L',1),('R',-1)):
        M+=[ell((.13,.15,.16),'#0c0a08',16,12,bone='head',mat='gloss').tr((x*.42,-1.94,1.48)),ell((.035,.04,.045),'#ffb84a',8,6,bone='head',glow=True).tr((x*.52,-2.00,1.52)),lathe([(.15,0),(.185,.02),(.15,.05)],18,BR,cap=False,bone='head',mat='metal').tr((0,0,0),(0,x*72,0)).tr((x*.40,-1.92,1.48))]
        M+=[tube(bez([(x*.20,-2.08,1.18),(x*.40,-2.38,1.08),(x*.30,-2.70,1.02),(x*.10,-2.78,1.06)],10),[.10,.10,.095,.09,.08,.07,.055,.04,.025,.006],'#3a2a1c',9,bone='mand'+s,mat='chitin')]+[cone(.030,.09,'#c2a778',6,bone='mand'+s,mat='bone').tr((x*(.33-.03*k),-2.50-.09*k,1.05),(0,-x*80,0)) for k in range(3)]
        M+=[tube(bez([(x*.30,-1.98,1.52),(x*.62,-2.25,1.86),(x*.98,-2.20,2.02)],9),[.030]*9,D2,7,bone='ant'+s,mat='chitin')]+[ell((.10,.030,.045),BR,10,7,bone='ant'+s,mat='chitin').tr((x*(1.04+.045*k),-2.20+.02*k,2.05+.05*k),(0,-x*40,0)) for k in range(4)]
    # рог-труба: завиток и широкий раструб, внутри тлеет звук
    H=bez([(0,-1.98,1.60),(0,-2.46,1.62),(0,-2.92,1.92),(0,-2.92,2.42),(0,-2.55,2.60),(0,-2.36,2.30),(0,-2.62,2.02),(.06,-3.06,2.12),(.10,-3.46,2.52),(.10,-3.72,3.02)],58);n=len(H);r=[.16-.02*math.sin(i*.9)*(i<40)+(-.045 if 14<i<34 else 0)*1.0+max(0,(i-34)/23)**1.5*.24 for i in range(n)];M.append(tube([tuple(p) for p in H],r,'#c9ae7a',18,bone='horn',mat='bone'))
    ax=nz_(H[-1]-H[-3]);e=Vector((0,0,1)).rotation_difference(Vector(ax.tolist()));Rm=np.array(e.to_matrix());bl=lathe([(.38,-.10),(.43,.05),(.56,.20),(.80,.34),(.86,.37),(.82,.39),(.60,.27),(.44,.12),(.34,-.06)],36,'#d8bf8a',cap=False,bone='horn',mat='bone');bl.v=bl.v@Rm.T+H[-1];M.append(bl)
    for z,rr in((.36,.84),(.10,.46),(-.05,.41)):h_=lathe([(rr,-.022),(rr+.035,0),(rr,.022)],36,BR,cap=False,bone='horn',mat='metal');h_.v=h_.v@Rm.T+H[-1]+ax*z;M.append(h_)
    g_=lathe([(0,.02),(.34,.0),(.33,.02),(0,.06)],22,'#ffb84a',cap=False,bone='horn',glow=True);g_.v=g_.v@Rm.T+H[-1];M.append(g_)
    for i in range(6,50,5):p=H[i];d=nz_(H[i+1]-H[i-1]);e=Vector((0,0,1)).rotation_difference(Vector(d.tolist()));Rk=np.array(e.to_matrix());k=lathe([(r[i]+.004,-.016),(r[i]+.026,0),(r[i]+.004,.016)],20,BR,cap=False,bone='horn',mat='metal');k.v=k.v@Rk.T+p;M.append(k)
    # ноги: бедро, голень с шипами, лапа с крючьями
    for s,x in(('L',1),('R',-1)):
        m=V3(x,1,1)
        for k in range(3):
            h,kn,f=HIP[k]*m,KN[k]*m,FT[k]*m;u=nz_(kn-h);l=nz_(f-kn);M+=[ell(.26,D1,14,10,bone='u%d%s'%(k,s),mat='chitin').tr(h),tube(bez([h,h*.6+kn*.4+[0,0,.06],kn],9),[.19,.215,.225,.22,.205,.185,.165,.145,.13],D2,12,bone='u%d%s'%(k,s),mat='chitin'),ell(.155,BR,12,9,bone='l%d%s'%(k,s),mat='metal').tr(kn),tube(bez([kn,kn*.55+f*.45+[x*.05,0,.03],f+[0,0,.20]],9),[.135,.13,.135,.13,.12,.105,.09,.075,.06],D1,11,bone='l%d%s'%(k,s),mat='chitin')]
            for j in range(4):t=.18+.17*j;p=kn*(1-t)+f*t;o_=nz_(np.cross(l,[0,1,0])*x+[0,0,.2]);M.append(tube([p,p+o_*.10+l*.02,p+o_*.17+l*.09],[.045,.028,.003],'#c2a778',6,bone='l%d%s'%(k,s),mat='bone'))
            for a_ in(-24,24):d=np.array([x*math.cos(math.radians(a_)),math.sin(math.radians(a_))+(-.5 if k==0 else .45 if k==2 else 0),0]);d=nz_(d);M.append(tube([f+[0,0,.20],f+d*.12+[0,0,.10],f+d*.30+[0,0,.035],f+d*.38+[0,0,.0]],[.055,.045,.028,.004],'#3a2a1c',8,bone='l%d%s'%(k,s),mat='chitin'))
    R.skin(M,'body');R.skin(WG,'wings');T=animB(R,B);fin('boss1',R)
def legsolve(Bq,Bt,feet):
    """таз повёрнут на Bq (кватернион) и сдвинут на Bt; стопы стоят в точках feet -> повороты бедра и голени"""
    o={}
    for s,x in(('L',1),('R',-1)):
        m=V3(x,1,1)
        for k in range(3):
            h,kn,f=HIP[k]*m,KN[k]*m,FT[k]*m;t=Bq.inv().apply(feet[(k,s)]-BH-Bt)+BH;l1,l2=np.linalg.norm(kn-h),np.linalg.norm(f-kn);d=t-h;L=min(np.linalg.norm(d),(l1+l2)*.995);L=max(L,abs(l1-l2)+.05);d=nz_(d);ca=(l1*l1+L*L-l2*l2)/(2*l1*L);up=V3(x*.35,0,1.);p=nz_(up-d*(up@d));K=h+d*l1*ca+p*l1*math.sqrt(max(0,1-ca*ca));T=h+d*L
            def fr(a,b):a=nz_(a);b=nz_(b-a*(a@b));return np.stack([a,b,np.cross(a,b)],1)
            n0=np.cross(kn-h,f-kn);n1=np.cross(K-h,T-K);U=fr(K-h,n1)@fr(kn-h,n0).T;Lw=fr(T-K,n1)@fr(f-kn,n0).T;Dl=U.T@Lw
            o['u%d%s'%(k,s)]=tuple(Ro.from_matrix(U).as_euler('xyz',degrees=True));o['l%d%s'%(k,s)]=tuple(Ro.from_matrix(Dl).as_euler('xyz',degrees=True))
    return o
def animB(R,B):
    U=lambda t,k=1,p=0:math.sin(6.2832*(t*k+p));F0={(k,s):FT[k]*V3(x,1,1) for s,x in(('L',1),('R',-1)) for k in range(3)}
    sm=lambda u:(lambda u:u*u*(3-2*u))(max(0.,min(1.,u)))
    def pose(b=(0,0,0),d=(0,0,0),ft=None,**kw):
        q=Ro.from_euler('xyz',b,degrees=True);F={k:v.copy() for k,v in F0.items()}
        if ft:
            for k,v in ft.items():F[k]=F[k]+np.array(v,float)
        o=legsolve(q,V3(*d),F);o['body']=tuple(b)+tuple(d);o.update({k:v for k,v in kw.items()});return o
    ANT=lambda t,a=1:dict(antL=(6*a*U(t,2),0,9*a*U(t,1,.2)),antR=(6*a*U(t,2,.3),0,-9*a*U(t,1,.35)))
    def gait(T_,Ls,lift,bob,name,duty=.62,pit=0):
        def f(t):
            ft={}
            for s in'LR':
                for k in range(3):
                    p=(t+(.0 if (k+(s=='R'))%2==0 else .5))%1
                    if p<duty:y=-Ls/2+Ls*p/duty;z=0
                    else:u=(p-duty)/(1-duty);y=Ls/2-Ls*sm(u);z=lift*math.sin(math.pi*u)
                    ft[(k,s)]=(0,y,z)
            return pose((pit+1.6*U(t,2),2.4*U(t),2.2*U(t,1,.25)),(.05*U(t),0,bob*U(t,2,.1)),ft,head=(3*U(t,2,.2),0,-3*U(t,1,.25)),horn=(2.5*U(t,2,.4),0,0),elyL=(0,-.8*abs(U(t)),0),elyR=(0,.8*abs(U(t)),0),mandL=(0,0,4*U(t,2)),mandR=(0,0,-4*U(t,2)),**ANT(t))
        SPEED[('Rig',name)]=Ls/duty/T_;R.anim(name,T_,f)
    R.anim('idle',4.,lambda t:pose((.7*U(t),0,.6*U(t,1,.2)),(0,0,.035*U(t)),None,pron=(1.2*U(t,1,.1),0,0),head=(2*U(t,1,.15),0,3*U(t,1,.4)),horn=(1.5*U(t,1,.25),0,0),elyL=(0,-1.2*(1+U(t)),0),elyR=(0,1.2*(1+U(t)),0),mandL=(0,0,6*max(0,U(t,3))),mandR=(0,0,-6*max(0,U(t,3))),**ANT(t,1.4)))
    gait(1.7,1.05,.34,.03,'walk');gait(.62,1.45,.42,.06,'run',.52,3)
    def ks(L,KS,name):
        """ключи поз: плавно, без остановок на середине"""
        X=[k[0] for k in KS];from scipy.interpolate import PchipInterpolator as P_
        nm=sorted({b for k in KS for b in k[1] if b not in('b','d','ft')});g=lambda k,b,n:np.r_[np.array(k[1].get(b,()),float),np.zeros(n-len(k[1].get(b,())))]
        fb=P_(X,[g(k,'b',3) for k in KS]);fd=P_(X,[g(k,'d',3) for k in KS]);fo={b:P_(X,[g(k,b,3) for k in KS]) for b in nm};fk=sorted({f for k in KS for f in k[1].get('ft',{})});ff={f:P_(X,[np.array(k[1].get('ft',{}).get(f,(0,0,0)),float) for k in KS]) for f in fk}
        def f(t):
            # крупное тело тяжёлое: голова и рог чуть отстают и догоняют
            return pose(tuple(fb(t)),tuple(fd(t)),{k:tuple(v(t)) for k,v in ff.items()},**{b:tuple(v(max(0,min(1,t-(.03 if b=='horn' else .015 if b=='head' else 0)/L*1.6)))) for b,v in fo.items()})
        R.anim(name,L,f)
    F1,F2=(0,'L'),(0,'R')
    # рогом снизу вверх: пригнулся, повёл голову вбок, поддел и подбросил
    ks(1.3,[(0,{}),(.30,dict(b=(9,0,10),d=(.05,.34,-.30),pron=(6,0,8),head=(9,0,24),horn=(3,0,6))),(.40,dict(b=(11,0,6),d=(.02,.30,-.32),pron=(7,0,2),head=(12,0,8),horn=(4,0,0))),(.50,dict(b=(-9,0,-8),d=(0,-.55,.20),pron=(-14,0,-6),head=(-46,0,-16),horn=(-16,0,0),ft={F1:(0,-.5,.0),F2:(0,-.4,0)})),(.62,dict(b=(-11,0,-9),d=(0,-.50,.22),pron=(-15,0,-7),head=(-40,0,-18),horn=(4,0,0),ft={F1:(0,-.5,0),F2:(0,-.4,0)})),(.82,dict(b=(1,0,-2),d=(0,-.12,-.04),head=(4,0,-4),horn=(-3,0,0))),(1,{})],'attack1')
    # топот передними: левая, правая
    ks(1.7,[(0,{}),(.20,dict(b=(-15,-6,4),d=(-.10,.35,.26),head=(-10,0,6),ft={F1:(.0,-.10,1.35)})),(.29,dict(b=(-16,-7,4),d=(-.10,.35,.28),head=(-12,0,6),ft={F1:(0,-.15,1.45)})),(.36,dict(b=(5,5,-2),d=(.06,-.15,-.14),head=(8,0,-4),horn=(4,0,0),ft={F1:(.1,-.55,0)})),(.56,dict(b=(-15,6,-4),d=(.10,.35,.26),head=(-10,0,-6),ft={F2:(.0,-.10,1.35)})),(.64,dict(b=(-16,7,-4),d=(.10,.35,.28),head=(-12,0,-6),ft={F2:(0,-.15,1.45)})),(.71,dict(b=(6,-5,2),d=(-.06,-.15,-.16),head=(8,0,4),horn=(4,0,0),ft={F2:(-.1,-.55,0)})),(.85,dict(b=(1,-1,0),d=(0,-.05,-.03),head=(2,0,0))),(1,{})],'slam')
    # трубит: набрал воздуха, задрал рог, выдохнул вперёд
    br=dict(elyL=(0,-13,-4),elyR=(0,13,4))
    ks(2.3,[(0,{}),(.24,dict(b=(-10,0,0),d=(0,.32,.14),pron=(-9,0,0),head=(-24,0,0),horn=(-8,0,0),**br)),(.42,dict(b=(-13,0,0),d=(0,.38,.20),pron=(-11,0,0),head=(-30,0,0),horn=(-10,0,0),elyL=(0,-18,-6),elyR=(0,18,6))),(.50,dict(b=(6,0,0),d=(0,-.30,-.12),pron=(5,0,0),head=(12,0,0),horn=(5,0,0),mandL=(0,0,20),mandR=(0,0,-20))),(.78,dict(b=(5,0,0),d=(0,-.22,-.10),pron=(4,0,0),head=(11,0,0),horn=(4,0,0),mandL=(0,0,18),mandR=(0,0,-18))),(1,{})],'cast')
    # долгая нота: держит рог по кругу (кружит само тело)
    R.anim('note',1.2,lambda t:pose((4,2*U(t,2),0),(0,-.2,-.10+.03*U(t,2)),None,pron=(4,0,0),head=(11+2*U(t,4),0,0),horn=(5+2*U(t,4,.2),0,0),elyL=(0,-8-4*U(t,2),-3),elyR=(0,8+4*U(t,2),3),mandL=(0,0,18),mandR=(0,0,-18)))
    # прыжок: раскрыл панцирь, загудел крыльями, взмыл, рухнул брюхом
    w=lambda t,a=1:dict(wingL=(0,-62*a*U(t,1),10*U(t,1,.25)),wingR=(0,62*a*U(t,1),-10*U(t,1,.25)))
    OP=dict(elyL=(24,-58,-30),elyR=(24,58,30))
    TU={(k,s):(-x*.55,-.15*(k-1),.0) for s,x in(('L',1),('R',-1)) for k in range(3)}
    def lu(t):
        o=sm(t/.35);c=math.sin(math.pi*min(1,t/.55))*(t<.55);u=sm((t-.55)/.45);p=pose((4*c-9*u,0,0),(0,0,-.55*c+.5*u),{k:(v[0]*u,v[1]*u,.55*u) for k,v in TU.items()},head=(-8*u,0,0));p['elyL']=tuple(np.array(OP['elyL'])*o);p['elyR']=tuple(np.array(OP['elyR'])*o)
        if t>.25:p.update(w(t*22,sm((t-.25)/.2)))
        return p
    R.anim('leap',1.1,lu,keys=[i/33 for i in range(34)])
    R.anim('hover',.12,lambda t:(lambda p:(p.update(OP),p.update(w(t)),p)[2])(pose((-10,0,0),(0,0,.5),{k:(v[0],v[1]+.05*U(t),.55) for k,v in TU.items()},head=(-8,0,0))),keys=[i/4 for i in range(5)])
    def ld(t):
        k=1-sm(t/.10);c=math.sin(math.pi*min(1,(t)/.45))*(t<.45);o=1-sm((t-.30)/.45);p=pose((-6*k+7*c,0,0),(0,0,.4*k-.62*c),{q_:(v[0]*k,v[1]*k,.55*k) for q_,v in TU.items()},head=(9*c,0,0),horn=(4*c,0,0));p['elyL']=tuple(np.array(OP['elyL'])*o);p['elyR']=tuple(np.array(OP['elyR'])*o);return p
    R.anim('land',1.2,ld)
    # разворот с хвоста: вскинул зад и крутанулся
    ks(1.2,[(0,{}),(.28,dict(b=(12,0,-20),d=(0,.1,.05),head=(10,0,-12))),(.52,dict(b=(8,6,26),d=(0,0,.12),head=(4,0,30),horn=(0,0,16))),(.70,dict(b=(2,3,18),d=(0,0,0),head=(0,0,16))),(1,{})],'spin')
    ks(.45,[(0,{}),(.25,dict(b=(-6,5,7),d=(0,.18,-.10),head=(-12,0,10))),(1,{})],'hurt')
    # смерть: рог трубит последний раз, ноги подламываются, панцирь раскрывается
    def dead(t):
        a=sm(t/.22);b=sm((t-.30)/.28);c=sm((t-.62)/.3);ft={(k,s):(x*(.35*b),0,.05*b) for s,x in(('L',1),('R',-1)) for k in range(3)};p=pose((-12*a*(1-b)+6*b,4*b,0),(0,.1*b,.18*a*(1-b)-1.02*b+.05*math.sin(math.pi*sm((t-.58)/.15))),ft,head=(-26*a*(1-b)-6*b,0,16*c),horn=(-6*a*(1-b)-4*b,0,0),pron=(2*b,0,0),antL=(30*c,0,10*c),antR=(30*c,0,-10*c));p['elyL']=(8*c,-20*c,-9*c);p['elyR']=(8*c,14*c,6*c);return p
    R.anim('death',3.4,dead)
    # просыпается: холм вздрогнул, поднялся, стряхнул землю
    def sp(t):
        u=sm((t-.18)/.42);j=(1-u)*U(t,14)*(t>.06);k=sm((t-.62)/.18)*(1-sm((t-.80)/.2));ft={(k_,s):(-x*.75*(1-u),0,-.45*(1-u)) for s,x in(('L',1),('R',-1)) for k_ in range(3)};return pose((6*(1-u)+1.5*j-10*k,1.2*j,0),(0,0,-1.42*(1-u)+.02*j+.10*k),ft,head=(4*(1-u)-22*k,0,6*k*U(t,3)),horn=(2*(1-u)-8*k,0,0),elyL=(0,-12*k,0),elyR=(0,12*k,0))
    R.anim('spawn',4.,sp)
# ================= НЕЯСЫТЬ =================
def bowl(B,C,hd,hr,S):
    o=[];q=np.random.default_rng(4);f=Fs()
    # лицевой диск: перья кольцами вокруг глаз, тёмная кайма
    for x in(-1,1):
        c=hd+[x*hr*.43,-hr*.98,hr*.12];ax=nz_(V3(x*.42,-1.,.04))
        s=nz_(np.cross(ax,[0,0,1]));u=np.cross(s,ax)
        for ring,(r0,l,w,cc) in enumerate(((.62,.34,.17,'#2b2420'),(.44,.34,.15,'#a89a80'),(.27,.32,.13,'#cfc3a6'),(.14,.24,.10,'#7a6c58'))):
            n=[26,22,18,14][ring]
            for i in range(n):a=i/n*6.283+ring*.12;d=s*math.cos(a)+u*math.sin(a);k=q.uniform(.86,1.1);f.add(feather(c+d*hr*r0+ax*hr*(.02+.035*ring),nz_(d+ax*.18),ax,hr*l,hr*w,lin(cc)*.75*k,lin(cc)*1.08*k,.0,.12),{'head':1.})
        o+=[lathe([(hr*.20,0),(hr*.23,hr*.05),(hr*.20,hr*.09)],24,'#17120f',cap=False,bone='head',mat='gloss').tr((0,0,0),(90,0,x*23)).tr(c+ax*hr*.10),ell((hr*.215,hr*.12,hr*.215),'#120c08',20,14,bone='head',mat='gloss').tr((0,0,0),(0,0,x*23)).tr(c+ax*hr*.13),lathe([(hr*.165,0),(hr*.185,hr*.012),(hr*.165,hr*.022)],24,'#ff9a3a',cap=False,bone='head',glow=True).tr((0,0,0),(90,0,x*23)).tr(c+ax*hr*.215)]
        # «брови»-ветви вместо ушек
        b=hd+[x*hr*.42,-hr*.30,hr*.86]
        for k,(dx,dy,dz,L,r) in enumerate(((.55,.25,1.,1.25,.075),(.95,.35,.75,.85,.050),(.20,.45,1.05,.75,.045))):d=nz_(V3(x*dx,dy,dz));e=np.array([x*.18,.05,-.02]);P=[b,b+d*hr*L*.45+e*hr*.4,b+d*hr*L];o.append(tube(bez(P,8),[hr*r*(1-.85*i/7) for i in range(8)],'#4a3a2a',7,bone='head',mat='bark'));o+=[tube([P[1]+d*hr*L*.2*j,P[1]+d*hr*L*(.2*j+.14)+nz_(V3(x*(.6-j),.3,.5))*hr*.22],[hr*r*.4,hr*.006],'#4a3a2a',5,bone='head',mat='bark') for j in(0,1)]
    o.append(f.part())
    # клюв из камня и мох на плечах, верёвка с дощечками
    nb=np.array(B['neck'][1]);o+=[leaves(tuple(nb+[x*hr*.95,hr*.35,-hr*.05]),(hr*.42,hr*.55,hr*.24),90,hr*.15,'#3f5528','#7d9444',7+x,.2) for x in(-1,1)]
    for p in o[-2:]:p.bone='body'
    P=[nb+[1.08*hr*math.sin(a),-1.12*hr*math.cos(a)-hr*.05,-hr*.42-hr*.20*math.cos(a)] for a in np.linspace(-2.2,2.2,26)];o.append(tube(P,[hr*.030]*26,'#6b5a42',6,bone='body',mat='bark'))
    for i,k in enumerate((6,9,12,13,16,19)):
        p=np.array(P[k]);o+=[box((hr*.14,hr*.03,hr*.30),['#7a6142','#5d452d'][i%2],.006,bone='body',mat='planks').tr(p+[0,-hr*.03,-hr*.20],(0,q.uniform(-10,10),math.degrees(math.atan2(p[0],-p[1])))),box((hr*.02,hr*.012,hr*.14),'#ff9a3a',.002,bone='body',glow=True).tr((0,-hr*.022,0)).tr(p+[0,-hr*.03,-hr*.20],(0,q.uniform(-10,10),math.degrees(math.atan2(p[0],-p[1]))))]
    return o
def owlanims(R,add,lg,fl,U,S):
    sm=lambda u:(lambda u:u*u*(3-2*u))(max(0.,min(1.,u)))
    def op(k,A=0.,b=0.,sw=0.):   # крылья раскрыты на k, угол A вверх
        w={}
        for s,x in(('L',1),('R',-1)):w['w1'+s]=(-10*k,-x*(A)*k+x*(1-k)*62,x*(-10+sw)*k-x*(1-k)*40);w['w2'+s]=(-8*k,-x*(A*.45+b)*k+x*(1-k)*20,x*(6-sw*.4)*k-x*(1-k)*60)
        return w
    # когтями: подскок с раскрытыми крыльями, ноги вперёд
    def clw(t):
        u=sm(t/.30);v=sm((t-.36)/.12);r=sm((t-.66)/.34);k=u*(1-r);h=math.sin(math.pi*max(0,min(1,(t-.12)/.50)));return add(op(k,38*u-52*v*(1-r)+18*r,8),{'body':(-30*u*(1-r)+10*v*(1-r),0,0,0,-.10*S*h*.6,.13*S*h),'neck':(22*k,0,0),'head':(10*k,0,0),'tail':(24*k,0,0)},lg(-66*u*(1-r),-66*u*(1-r),50*v*(1-r)-30*u*(1-r),50*v*(1-r)-30*u*(1-r)))
    R.anim('attack1',1.2,clw)
    # веер перьев: сложила крылья крест-накрест и резко распахнула
    def fan(t):
        u=sm(t/.34);v=sm((t-.42)/.10);r=sm((t-.72)/.28);k=(.35*u+.65*v)*(1-r);return add(op(max(.02,k),-46*u*(1-v)+30*v*(1-r),-30*u*(1-v)+4),{'body':(16*u*(1-v)-14*v*(1-r),0,0,0,.02*S*u,-.02*S*u*(1-v)+.02*S*v*(1-r)),'neck':(20*u*(1-v)-10*v*(1-r),0,0),'head':(-16*u*(1-v)+8*v*(1-r),0,0),'tail':(-14*u+34*v*(1-r),0,0)})
    R.anim('cast',1.5,fan)
    # порыв: три мощных маха на месте
    R.anim('gust',.62,lambda t:add(op(1,46*math.sin(6.2832*t),14*math.sin(6.2832*t-.9),22*math.cos(6.2832*t)),{'body':(-24+4*U(t),0,0,0,0,.03*S+.022*S*U(t,1,.5)),'neck':(20,0,0),'head':(6,0,0),'tail':(26+8*U(t),0,0)},lg(8,8)))
    # крик: голова вперёд, перья дыбом
    def shr(t):
        u=sm(t/.30);r=sm((t-.80)/.20);j=U(t,18)*(.3<t<.8);return add(op(.55*u*(1-r)+.01,10,0,20),{'body':(-10*u*(1-r)+22*sm((t-.28)/.08)*(1-r),0,1.*j,0,-.03*S*u*(1-r),0),'neck':(26*u*(1-r),0,0),'head':(-34*u*(1-r)+2*j,3*j,0),'tail':(30*u*(1-r),0,0)})
    R.anim('slam',1.8,shr)
    R.anim('dive',.8,lambda t:add(op(1,16+2*U(t),-6,38),{'body':(20,0,0),'neck':(20,0,0),'head':(-26,0,0),'tail':(-6,0,0)},lg(-30,-30,-40,-40)))
    R.anim('turn',2.6,lambda t:{'head':(0,0,sm(t/.25)*150-sm((t-.38)/.30)*300+sm((t-.74)/.24)*150),'body':(1.*U(t,2),0,0)})
    def sp(t):u=sm((t-.10)/.45);return add(op(max(.01,math.sin(math.pi*sm((t-.35)/.65))*1.),28*math.sin(math.pi*t*3),6),{'body':(-10*math.sin(math.pi*t),0,0,0,0,-.02*S*(1-u)),'neck':(40*(1-u),0,0),'head':(30*(1-u),0,150*(1-u))},lg(-74*(1-u),-74*(1-u),96*(1-u),96*(1-u)))
    R.anim('spawn',3.2,sp)
def owlb():
    birdie('boss2',10.4,.25,.112,.50,.215,'#4a4038','#8d8068','#3a322c','#463b31','#2a231e','#3a3028','#2b2622','#8a7c60',nk=.066,lh=.095,bill=(.040,.021),tl=.15,fan=.55,hr=.90,ex=bowl,flap=.95,amp=44,hook=True,bar='#8d8068',edge='#7d6f58',spot=('#1f1a16',2.1,.75),nw=1.45,nf=2600,fs=.62,extra=owlanims,eye='#120c08')
if __name__=='__main__':
    for n in(AR or['boss1','boss2']):dict(boss1=beetle,boss2=owlb)[n]();print('OK',n,flush=True)
