# 1.6: несколько видов каждого предмета, чтобы мир не повторялся. Имя вида: <предмет>_v2, _v3…
import sys;sys.argv=[sys.argv[0]]+sys.argv[1:];ARG=sys.argv[1:];sys.argv=[sys.argv[0]]
import props as PR
from props import *
from mk import *
B={}
def vp(f):B[f.__name__]=f;return f
BK='#5a4636'
# ---- жилы ----
def at(P,d):
    """точка поверхности камня в направлении d"""
    c=(P.v.min(0)+P.v.max(0))/2;u=P.v-c;l=np.linalg.norm(u,axis=1)+1e-9;d=np.array(d,float)/np.linalg.norm(d);i=((u@d)/l).argmax();return P.v[i],u[i]/l[i]
def seam(P,c,q,a0,el,turn,n=9,size=.15,glow=False,spiky=False,lim=.0):
    """жила: лента самородков, что тянется по камню"""
    o=[]
    for i in range(n):
        t=i/(n-1);a=a0+turn*t;e=el[0]+(el[1]-el[0])*t+.13*math.sin(t*9+a0);d=np.array([math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)]);p,nr=at(P,d)
        if p[2]<lim:continue
        s=size*(.55+.75*math.sin(math.pi*(.12+.8*t)))*q.uniform(.8,1.2)
        if spiky:
            for k in range(2):
                dd=nr+q.normal(size=3)*.33;dd/=np.linalg.norm(dd);h=s*q.uniform(2.,3.8);o.append(tube([p-dd*.06,p+dd*h*.7,p+dd*h],[s*.42,s*.36,.004],c,6,glow=glow,smooth=False))
        else:o.append(rock(s,c,2 if s>.1 else 1,.34,(1.15,1,.72),int(q.integers(1e4)),glow=glow).tr(p-nr*s*.32))
    return o
def ore(kind,base,c,seed,glow=False,spiky=False,dark=None):
    q=np.random.default_rng(seed*31+kind);k=dict(glow=glow,spiky=spiky);o=[];dk=dark or base
    if kind==1:   # валун с двумя жилами наискось
        R=rock(.98,base,3,.38,(1.12,1,.92),seed);o=[R,rock(.42,dk,2,.35,(1.1,1,.8),seed+5).tr((.82,-.5,-.02))]
        o+=seam(R,c,q,q.uniform(0,6),(.15,1.1),2.6,11,.17,**k)+seam(R,c,q,q.uniform(0,6),(.9,.1),-1.9,8,.12,**k)
    elif kind==2: # три стоячие плиты
        for i,(x,y,h,w,ry,rx) in enumerate(((-.05,.12,1.75,.58,6,-9),(.55,-.10,1.25,.46,-14,7),(-.58,-.14,1.0,.44,16,5))):
            R=rock(1.,[base,dk,base][i],3,.26,(w,.36,h*.62),seed+i*3).tr((0,0,h*.36),(rx,ry,25*(i-1))).tr((x,y,0));o.append(R);o+=seam(R,c,q,-1.57+.5*(i-1),(-.35,1.0),1.1*(1 if i%2 else -1),8-i,.13-.015*i,lim=.05,**k)
        o.append(rock(.30,dk,2,.35,(1.2,1,.7),seed+9).tr((.12,-.62,0)))
    elif kind==3: # россыпь низких камней
        for i,(x,y,r) in enumerate(((0,0,.68),(.72,.34,.44),(-.66,.36,.48),(.42,-.62,.40),(-.46,-.56,.34),(.05,.78,.30))):
            R=rock(r,[base,dk][i%2],3 if i<3 else 2,.36,(1.15,1,.78),seed+i*7).tr((x,y,r*.12));o.append(R)
            if i<5:o+=seam(R,c,q,q.uniform(0,6),(.35,1.35),2.2,6 if i==0 else 4,.13 if i==0 else .10,lim=.05,**k)
    else:         # расколотый валун, жила в разломе
        for s in(-1,1):
            R=rock(.92,[base,dk][s>0],3,.32,(.60,1.02,1.0),seed+(s+1)*4).tr((.46*s,0,.04),(0,13*s,0));R.v[:,0]=np.where(R.v[:,0]*s<.13,.13*s+(R.v[:,0]-.13*s)*.12,R.v[:,0]);o.append(R)
        for i in range(12):
            t=i/11;a=math.pi*(.06+.88*t);y=.78*math.cos(a);z=.66*math.sin(a);s=.15*(.75+.5*math.sin(math.pi*t))*q.uniform(.85,1.15)
            if spiky:h=s*q.uniform(2.6,4.4);d=np.array([q.uniform(-.25,.25),y*.8,z+.35]);d/=np.linalg.norm(d);o.append(tube([(0,y*.8,z*.7),np.array([0,y*.8,z*.7])+d*h*.72,np.array([0,y*.8,z*.7])+d*h],[s*.55,s*.46,.004],c,6,glow=glow,smooth=False))
            else:o.append(rock(s,c,2,.34,(.85,1.2,1),int(q.integers(1e4)),glow=glow).tr((q.uniform(-.03,.03),y,z)))
    return o
OR=dict(copper=('#6d6f6e','#b8683a',11,{}),tin=('#565a5c','#c9ccd4',12,{}),iron=('#4a4234','#8a3b22',13,dict(dark='#3d382f')),crystal=('#2e3a3e','#3fa79d',14,dict(glow=True,spiky=True)),star=('#4a5a6a','#7f9fc0',15,dict(glow=True)))
for _n,(b_,c_,s_,k_) in OR.items():
    for v_ in(1,2,3,4):B['ore_%s%s'%(_n,'' if v_==1 else '_v%d'%v_)]=(lambda v,b,c,s,k:lambda:ore(v,b,c,s+v*17,**k))(v_,b_,c_,s_,k_)
# ---- мох, грибы ----
def mossy(ax,r0,x0,x1,a=(-1.1,1.1),q=None,c1='#4d6433',c2='#87a04c',nu=26,nv=13,h=.05,cut=.0):
    """мох лежит по коре тонкой подушкой с рваным краем. ax(x)->центр ствола, r0(x)->радиус; угол от верха"""
    q=q or rng;ph=q.uniform(0,20,3);V=[];C=[];F=[];k1,k2=lin(c1),lin(c2)
    for i in range(nu):
        for j in range(nv):
            u=i/(nu-1);w=j/(nv-1);x=x0+(x1-x0)*u;an=a[0]+(a[1]-a[0])*w;n=noise.noise(Vector((x*2.1+ph[0],an*1.4+ph[1],0)))+.5*noise.noise(Vector((x*5.5+ph[1],an*3.6,ph[2])));e=min(1,4*u*(1-u)*1.6)*min(1,4*w*(1-w)*1.5);g=np.clip(e*(.75+1.1*n)-cut-.18,-.4,1)
            b=noise.noise(Vector((x*17+ph[2],an*8,3)));r=r0(x)+(-.03 if g<0 else .008+h*math.sqrt(max(0,g))*(1+.35*b));c=np.array(ax(x));V.append(c+np.array([0,math.sin(an)*r,math.cos(an)*r]));t=np.clip(.35+.5*g+.35*b,0,1);C.append(k1*(1-t)+k2*t)
    for i in range(nu-1):
        for j in range(nv-1):F.append((i*nv+j,i*nv+j+1,(i+1)*nv+j+1,(i+1)*nv+j))
    P=Part(V,F,'#fff',mat='bark');P.c=np.array(C);return P
def capm(s,c,tilt=(0,0,0),stem='#d9cfb8',h=None):
    """гриб: ножка и шляпка с загнутым краем"""
    h=h or s*1.5;b=.35*s;return [tube([(0,0,-.03),(b*.3,0,h*.5),(0,0,h)],[.24*s,.17*s,.15*s],stem,7),lathe([(.0,.0),(.62*s,-.04*s),(1.*s,-.10*s),(1.04*s,.02*s),(.86*s,.30*s),(.48*s,.52*s),(0,.58*s)],13,c).tr((0,0,h),tilt)]
def shelf(p,out,s,c,edge):
    """трутовик: полукруглая полочка растёт из коры наружу"""
    out=np.array(out,float);out/=np.linalg.norm(out);up=np.array([0,0,1.]);sd=np.cross(up,out);V=[];C=[];n=11;c0,c1=lin(c),lin(edge)
    for j,(rr,z) in enumerate(((.05,.34),(.5,.30),(.85,.17),(1.,.02),(.8,-.09),(.05,-.12))):
        for i in range(n):
            a=math.pi*i/(n-1);r=rr*s*(1+.07*math.sin(5*a+s*40));V.append(np.array(p)+sd*math.cos(a)*r+out*(math.sin(a)*r*.95-.03)+up*z*s);C.append(c1 if j in(2,3) else c0)
    F=[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(5) for i in range(n-1)];P=Part(V,F,'#fff',mat='gloss');P.c=np.array(C);return P
def shelves(ax,r0,x,side,n,q,c='#a86a34',edge='#e8c890'):
    """семейка трутовиков: крупные ниже, мелкие выше, вразброс, а не в ряд"""
    o=[]
    for i in range(n):
        xx=x+q.normal()*.20;an=side*(1.05+q.uniform(-.55,.45));r=r0(xx);cc=np.array(ax(xx));d=np.array([q.uniform(-.25,.25),math.sin(an),math.cos(an)*.25]);o.append(shelf(cc+np.array([0,math.sin(an)*r*.97,math.cos(an)*r*.97]),d,q.uniform(.05,.13)*(1.25-.5*(math.cos(an)>.6)),c,edge))
    return o
def troop(ax,r0,x,q,n,c,s=(.035,.075)):
    """кучка грибов сверху ствола"""
    o=[]
    for i in range(n):
        xx=x+q.normal()*.13;an=q.normal()*.32;r=r0(xx);cc=np.array(ax(xx));z=q.uniform(*s);o+=[g.tr(cc+np.array([0,math.sin(an)*r,math.cos(an)*r])) for g in capm(z,c,(math.degrees(-an)*.5+q.uniform(-14,14),q.uniform(-14,14),0))]
    return o
def trunklog(P,R,c,seg=14,bark='bark',ends=('#a98a5c','#8a6f4a')):
    """бревно вдоль x: неровная кора, торцы с кольцами, ось и радиус как функции"""
    X=[p[0] for p in P];ax=lambda x:(x,float(np.interp(x,X,[p[1] for p in P])),float(np.interp(x,X,[p[2] for p in P])));r0=lambda x:float(np.interp(x,X,R));xs=np.linspace(X[0],X[-1],17);T=tube([ax(x) for x in xs],[r0(x) for x in xs],c,seg,mat=bark);T.noise(.03,4.)
    o=[T]
    for x,s,e in((X[0],-1,ends[0]),(X[-1],1,ends[1])):
        a=ax(x);r=r0(x);o+=[ell((.03,r*.93,r*.93),e,16,6,mat='planks').tr((a[0]+.005*s,a[1],a[2])),ell((.034,r*.55,r*.55),'#7d6240',14,6,mat='planks').tr((a[0]+.006*s,a[1],a[2]))]
    return o,ax,r0
def snag(ax,r0,x,side,L,c,q,r=.07):
    """обломанный сук"""
    a=np.array(ax(x));d=np.array([q.uniform(-.3,.3),side,q.uniform(.35,.9)]);d/=np.linalg.norm(d);p=a+d*r0(x)*.8;e=p+d*L;m=(p+e)/2+[q.uniform(-.05,.05),0,.05];o=[tube([p,m,e],[r,r*.72,r*.42],c,7,mat='bark'),ell((r*.4,r*.4,r*.16),'#b5925f',7,4,mat='planks').tr(e)]
    if L>.5:o.append(tube([m,m+np.array([d[1],-d[0],.6])*L*.45],[r*.45,.008],c,5,mat='bark'))
    return o
def litter(q,n,x,w=.55):
    return [Part([(-.05,0,0),(0,-.022,.004),(.055,0,.012),(0,.022,.004)],[(0,1,2,3)],['#8a5a2c','#a06a30','#6d5a30'][i%3],n=np.array([[0,0,1.]]*4),mat='leaf').tr((0,0,.015),(0,0,q.uniform(0,360))).tr((q.uniform(*x),q.choice([-1,1])*q.uniform(.2,w),0)) for i in range(n)]
@vp
def log_fallen():
    q=np.random.default_rng(1);o,ax,r0=trunklog([(-2.2,0,.27),(-.7,.06,.30),(.9,-.02,.28),(2.3,.05,.23)],[.34,.31,.28,.22],BK)
    o+=snag(ax,r0,-1.15,1,.55,BK,q,.08)+snag(ax,r0,.35,-1,.34,BK,q)+snag(ax,r0,1.45,.7,.72,BK,q,.055)
    o+=[mossy(ax,r0,-2.15,-.1,(-1.0,1.5),q),mossy(ax,r0,.35,1.9,(-1.5,.5),q)]+shelves(ax,r0,-1.75,-1,7,q)+troop(ax,r0,.05,q,5,'#b5673a');return o+litter(q,14,(-2.2,2.3))
@vp
def log_fallen_v2():   # полый, в дупле папоротник
    q=np.random.default_rng(2);X=np.linspace(-1.9,2.0,14);R=[.42+.02*math.sin(x*3) for x in X];n=18;V=[];F=[];C=[]
    for k,s in((0,1.),(1,.76)):
        for i,x in enumerate(X):
            for j in range(n):
                a=j/n*6.283;e=(.14*q.uniform(-1,1) if i in(0,13) else 0);r=R[i]*s*(1+.045*math.sin(a*5+x*2));V.append((x+e,r*math.sin(a),.40+r*math.cos(a)));C.append(lin(BK)*(1 if k==0 else .45))
    N_=14*n
    for i in range(13):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n;F+=[(a,b,b+n,a+n),(N_+a,N_+a+n,N_+b+n,N_+b)]
    for i in(0,13):
        for j in range(n):a=i*n+j;b=i*n+(j+1)%n;F.append((a,N_+a,N_+b,b) if i==0 else (a,b,N_+b,N_+a))
    P=Part(V,F,BK,mat='bark');P.c=np.array(C);ax=lambda x:(x,0,.40);r0=lambda x:float(np.interp(x,X,R));o=[P,mossy(ax,r0,-1.8,1.2,(-1.7,1.2),q,h=.07)]+snag(ax,r0,.9,1,.45,BK,q,.09)
    for x,s in((-2.02,1.),(2.1,.8),(.4,.6)):o+=[f.tr((x*.98 if s<1 else x,.0 if s>.7 else .52,.0)) for f in fronds(6,.5*s,.075,'#35522a','#7c9d45')]
    return o+shelves(ax,r0,1.5,-1,5,q,'#8a5a3a','#d9b58a')+litter(q,16,(-2,2),.7)
@vp
def log_fallen_v3():   # переломилось при падении
    q=np.random.default_rng(3);o,ax,r0=trunklog([(-2.25,.18,.25),(-1.2,.10,.27),(-.12,.0,.30)],[.31,.29,.27],'#54483a');o2,ax2,r2=trunklog([(.12,-.06,.34),(1.2,.16,.24),(2.25,.46,.20)],[.27,.24,.17],'#54483a')
    for s,x in((1,-.12),(-1,.12)):   # щепа на изломе
        for i in range(9):a=i/9*6.283;r=q.uniform(.08,.24);o.append(tube([(x-.05*s,r*math.sin(a)*.9,.31+r*math.cos(a)*.9),(x+q.uniform(.10,.28)*s,r*math.sin(a)*.8,.31+r*math.cos(a)*.8)],[.045,.004],'#c09a62',4,mat='planks',smooth=False))
    o+=o2+snag(ax2,r2,1.3,-1,.6,'#54483a',q,.06)+snag(ax,r0,-1.7,1,.3,'#54483a',q,.08)+[mossy(ax,r0,-2.15,-.5,(-1.4,1.1),q),mossy(ax2,r2,.7,1.7,(-.6,1.6),q)]+shelves(ax,r0,-.75,1,6,q)+troop(ax2,r2,2.0,q,4,'#c9a24a',(.03,.055));return o+litter(q,18,(-2.2,2.2),.7)
@vp
def log_fallen_v4():   # вывороченное с корнем
    q=np.random.default_rng(4);o,ax,r0=trunklog([(-1.6,0,.42),(-.4,.03,.33),(1.0,.0,.27),(2.4,-.08,.21)],[.36,.31,.26,.18],BK);o.append(rock(.62,'#4a3a2a',3,.34,(.34,1.1,1.08),8,mat='bark').tr((-1.82,0,.52)))
    for i in range(13):
        a=i/13*6.283+q.uniform(-.15,.15);L=q.uniform(.55,1.05);d=np.array([q.uniform(-.35,.05),math.sin(a),math.cos(a)]);p=np.array([-1.82,0,.5])+d*[1,.45,.45];e=p+d*L*.72
        if e[2]<-.05:e[2]=-.05
        m=(p+e)/2+[-.08,q.uniform(-.1,.1),.06];o.append(tube([p,m,e+[q.uniform(-.2,0),0,0]],[.095,.055,.010],'#4f3d2c',6,mat='bark'))
    o+=snag(ax,r0,.6,1,.5,BK,q)+snag(ax,r0,1.5,-1,.62,BK,q,.055)+[mossy(ax,r0,-1.4,.9,(-1.2,1.3),q)]+shelves(ax,r0,.2,-1,6,q)+[f.tr((-1.75,.55,.0)) for f in fronds(7,.42,.07,'#35522a','#7c9d45')];return o+litter(q,12,(-1.4,2.3))
@vp
def log_fallen_v5():   # берёза с трутовиками
    q=np.random.default_rng(5);o,ax,r0=trunklog([(-2.3,.0,.20),(-.8,.10,.22),(.8,.06,.21),(2.35,-.10,.17)],[.225,.21,.19,.14],'#cfcabb',ends=('#c9a878','#b9986a'));o[0].speck('#2d2a27',.16)
    o+=snag(ax,r0,-.9,-1,.5,'#c4bfb0',q,.05)+snag(ax,r0,.9,1,.8,'#c4bfb0',q,.045)+snag(ax,r0,1.7,-1,.55,'#c4bfb0',q,.035)+[mossy(ax,r0,-2.2,-1.2,(-1.5,.7),q,h=.035),mossy(ax,r0,.2,1.0,(-.5,1.5),q,h=.035)]+shelves(ax,r0,-1.6,1,8,q,'#c9b48a','#efe4c6')+shelves(ax,r0,.4,-1,4,q,'#c9b48a','#efe4c6');return o+litter(q,16,(-2.2,2.3))
def stumpv(k):
    q=np.random.default_rng(20+k);c=[BK,'#4f4437','#6a5a48'][k-1];h=[.46,.78,.30][k-1];r=[.33,.26,.42][k-1];n=16;Z=np.linspace(-.12,h,7);V=[];F=[]
    for i,z in enumerate(Z):
        for j in range(n):
            a=j/n*6.283;fl=(1-(z+.12)/(h+.12))**2.2;top=(0 if i<6 else (.20*math.sin(a*1+k)+.10*math.sin(a*3+1) if k==2 else .012*math.sin(a*4)));V.append((r*(1+.75*fl*(1+.35*math.cos(5*a+k)))*(1+.05*math.sin(7*a))*math.cos(a),r*(1+.75*fl*(1+.35*math.cos(5*a+k)))*(1+.05*math.sin(7*a))*math.sin(a),z+top))
    for i in range(6):
        for j in range(n):F.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    o=[Part(V,F,c,mat='bark')]
    top=[np.array(V[6*n+j])*[.97,.97,1] for j in range(n)];cen=np.mean(top,0)-[0,0,.05 if k==2 else -.012];P=Part([*top,cen],[(j,(j+1)%n,n) for j in range(n)],'#b5925f',mat='planks');P.c[n]=lin('#7d6240');o.append(P)
    for i in range(5):
        a=(i+k*.3)/5*6.283+q.uniform(-.2,.2);d=np.array([math.cos(a),math.sin(a),0]);L=q.uniform(.75,1.15);s=np.array([-d[1],d[0],0])*q.uniform(-.2,.2);o.append(tube([d*r*.75+[0,0,.13],d*r*1.5+[0,0,.05],d*L*.8+s*.6+[0,0,.0],d*L+s+[0,0,-.07]],[.12,.085,.05,.012],c,7,mat='bark'))
    ax=lambda x:(0,0,0);ang=q.uniform(0,6.28)
    for i in range([5,7,3][k-1]):a=ang+q.normal()*.5;z=q.uniform(.08,h*.75);o.append(shelf((r*1.03*math.cos(a),r*1.03*math.sin(a),z),(math.cos(a),math.sin(a),0),q.uniform(.05,.11),'#a86a34','#e8c890'))
    for i in range(3 if k!=2 else 6):a=ang+3+q.normal()*.6;R_=r*1.5+q.uniform(0,.2);o+=[g.tr((R_*math.cos(a),R_*math.sin(a),0)) for g in capm(q.uniform(.035,.07),'#b5673a',(q.uniform(-12,12),q.uniform(-12,12),0))]
    return o
@vp
def stump():return stumpv(1)
@vp
def stump_v2():return stumpv(2)
@vp
def stump_v3():return stumpv(3)
@vp
def mushroom():return sum([[g.tr((x,y,0)) for g in capm(s,'#b5552f',(t,-t,0))] for x,y,s,t in((0,0,.105,6),(.17,.05,.07,-10),(-.10,.14,.055,12),(.05,-.16,.075,-6),(-.17,-.06,.04,9))],[])
@vp
def mushroom_v2():return sum([[g.tr((x,y,0)) for g in capm(s,'#c98a3a',(t,-t,0),h=s*2.1)] for x,y,s,t in((0,0,.075,5),(.10,.08,.06,-12),(-.09,.06,.05,10),(.02,-.12,.065,-8),(-.12,-.07,.045,14),(.14,-.05,.04,-14),(.0,.15,.035,6))],[])
def glowcap(L,cap,lit):
    o=[]
    for x,y,s,t in L:
        g=capm(s,cap,(t,-t,0),'#b9c9c4',h=s*1.9);o+=[k.tr((x,y,0)) for k in g];o.append(lathe([(.96*s,-.012),(.5*s,.0),(.18*s,.02)],13,lit,glow=True).tr((0,0,s*1.9-.085*s),(t,-t,0)).tr((x,y,0)))
        for i in range(5):a=i*2.4+x*9;r=s*(.35+.1*(i%3));o.append(ell((.085*s,.085*s,.05*s),lit,6,4,glow=True).tr((r*math.cos(a),r*math.sin(a),s*(.50-.2*(r/s)**2))).tr((0,0,s*1.9),(t,-t,0)).tr((x,y,0)))
    return o
@vp
def mushroom_blue():return glowcap(((0,0,.13,5),(.2,.08,.09,-10),(-.15,.15,.075,12),(.06,-.2,.10,-6),(-.2,-.08,.05,9)),'#27506e','#3f8dc0')
@vp
def mushroom_blue_v2():return glowcap(((0,.02,.16,4),(-.22,.0,.085,12),(.12,.2,.07,-9),(.2,-.12,.06,-12)),'#2b4a72','#4a86c4')
@vp
def glowshroom():return glowcap(((0,0,.19,5),(.28,.1,.12,-10),(-.22,.2,.13,12),(.08,-.28,.14,-6),(-.28,-.12,.08,9),(.3,-.2,.07,-14)),'#2f7a6c','#4fae96')
@vp
def rock1_v2():return [rock(.66,'#77797a',3,.4,(1.35,.9,.62),21,'#5f7440'),rock(.3,'#7d7f7c',2,.35,(1,1.1,.8),22,'#5f7440').tr((.62,.38,-.02))]
@vp
def rock1_v3():return [rock(.62,'#828380',3,.34,(.9,1,1.18),31,'#64793f').tr((0,0,.08)),rock(.24,'#75787a',2,.35,(1.2,1,.7),32).tr((-.55,-.35,-.02))]
@vp
def rock2_v2():return [rock(1.1,'#72767a',3,.42,(1.25,.95,1.02),41,'#5f7440'),rock(.62,'#7d7f7c',3,.36,(1,1.15,.8),42,'#5f7440').tr((-.95,.62,-.02)),rock(.34,'#7a7c7a',2,.35,(1,1,.7),43).tr((.9,-.8,0))]
# ---- деревья второго облика ----
@vp
def tree_oak_v2():
    o,p=trunk(3.9,.38,'#54412f',-.26,9,.5)
    for i in range(9):
        a=i*2.4+1.1;z=1.9+.25*i;b=np.array([p[3][0],p[3][1],z]);d=np.array([math.cos(a),math.sin(a),.42])*(2.25-.13*i);o.append(tube([b,b+d*.5+[0,0,-.06],b+d],[.15,.10,.03],'#54412f',5));o.append(leaves(b+d*1.03,(1.2,1.2,.72),270,.2,'#324c1d','#7f9a38',340+i))
    o.append(leaves([p[-1][0],p[-1][1],4.6],(1.5,1.5,.85),330,.2,'#3b5822','#93ab43',349));return o
@vp
def tree_spruce_v2():return conifer(7.4,1.7,8,'#24402a','#476c44',None,.12)
@vp
def tree_fir_v2():return conifer(10.2,2.2,9,'#1c3425','#3d6140',None,.10)
@vp
def tree_snow_v2():return conifer(6.6,1.6,7,'#2b4347','#4c6a68','#e6eef2',.12)
@vp
def tree_pine_v2():return conifer(9.2,1.9,6,'#34502e','#678a4c',None,.50)
@vp
def tree_dead_v2():return bare(3.7,.24,'#766d60',8,12)
@vp
def tree_birch_v2():
    o,p=trunk(5.6,.14,'#d9d5c8',-.30,7,.3,True,'#2d2a27')
    for i in range(8):
        a=i*2.4+.8;z=5.6*(.42+.07*i);b=p[min(5,int(z/5.6*5))]*[1,1,0]+[0,0,z];d=np.array([math.cos(a),math.sin(a),.5])*(1.15-.08*i);o.append(tube([b,b+d*.6,b+d],[.045,.03,.01],'#c9c4b5',5));o.append(leaves(b+d*1.0,(.8,.8,.66),200,.16,'#5d7a2c','#b4c254',390+i,.25))
    o.append(leaves(p[-1]+[0,0,.1],(.7,.7,.8),200,.16,'#637f30','#bccb5a',399,.2));return o
if __name__=='__main__':
    REG=['tree_birch','tree_birch2','tree_oak','tree_spruce','tree_spruce2','tree_pine','tree_snow','tree_snow2','tree_dead','tree_burn','tree_burn2','tree_willow'];L=dict(B);[L.setdefault(n,PR.M[n]) for n in REG]
    for n in(ARG or L):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=L[n]();to_mesh(P,n,True,14 if len(P)>30 else 20,1.2);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)
