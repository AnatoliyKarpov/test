# 1.7: мелкие растения объёмом. Каждый лист: сложен по жилке, выгнут, у половинок свои нормали
import sys;ARG=sys.argv[1:];sys.argv=[sys.argv[0]]
import props as PR,flora6 as FL,ruins as RU
from mk import *
import mk
U=PR.U;nz=lambda v:np.array(v,float)/(np.linalg.norm(v)+1e-9);Z=np.array([0,0,1.])
def leaf3(p,a,L,w,c,c2,tilt=.2,rows=(0,.30,.68,1.),fold=.38,droop=.55,mat='leaf',up=None,wid=None,soft=.35):
    """лист: жилка внизу, края приподняты, к концу опускается. up: направление роста, если не по земле"""
    d=np.array([math.cos(a),math.sin(a),0.]) if up is None else nz(up);s=np.cross(d,Z);s=nz(s) if np.linalg.norm(s)>.05 else np.array([1.,0,0]);n0=nz(np.cross(s,d));p=np.array(p,float);tw=U(-.35,.35);s2=nz(s*math.cos(tw)+n0*math.sin(tw));n2=nz(np.cross(s2,d));f_=wid or (lambda t:math.sin(math.pi*min(.98,t**.8*.92+.06))**.8)
    mid_=[p+d*L*t+n0*L*(tilt*1.5*t-droop*(tilt+.25)*t*t) for t in rows];v=[];f=[];nn=[];cc=[];c=lin(c);c2=lin(c2);g=U(.86,1.12)
    for sg in(-1,1):
        o=len(v)
        for i,t in enumerate(rows):
            ww=w*f_(t) if 0<t<1 else w*.10*(1-t);tn=nz(mid_[min(i+1,len(rows)-1)]-mid_[max(i-1,0)]);sd=nz(s2*sg+n2*fold);n=nz(np.cross(tn,sd)*(-sg if np.cross(tn,sd)@n2*-sg>0 else sg));n=n if n@n2>0 else -n;n=nz(n*(1-soft)+(n2+s2*sg*.55)*soft)
            v+=[mid_[i],mid_[i]+sd*ww];nn+=[n,nz(n+s2*sg*.25)];k=np.clip(t*.8+.1,0,1);b=(c*(1-k)+c2*k)*g;cc+=[b*(.60+.25*t),b*(1.02+.10*t)]
        for i in range(len(rows)-1):
            q=(o+2*i,o+2*i+1,o+2*i+3,o+2*i+2);f.append(q if sg>0 else q[::-1])
    P=Part(v,f,'#fff',n=np.array(nn),mat=mat);P.c=np.clip(np.array(cc),0,1);return P
def blade3(p,h,lean,a,w,c,c2,mat='leaf',rows=(0,.35,.70,1.),k=1.8):
    """травинка желобком, верх её загибается"""
    d=np.array([math.cos(a),math.sin(a),0.]);s=np.array([-d[1],d[0],0.]);p=np.array(p,float);M=[p+d*lean*h*t**k+Z*h*(t-.22*lean*t*t) for t in rows];v=[];f=[];nn=[];cc=[];c=lin(c);c2=lin(c2);g=U(.82,1.15)
    for sg in(-1,1):
        o=len(v)
        for i,t in enumerate(rows):
            tn=nz(M[min(i+1,len(rows)-1)]-M[max(i-1,0)]);n2=nz(np.cross(s,tn));n2=n2 if n2[2]>=-.05 else -n2;ww=w*(1-t**2.2)*(.75+.5*min(t,.4));sd=nz(s*sg+n2*.45);n=nz(n2-s*sg*.60);b=(c*(1-t)+c2*t)*g*(.42+.62*min(1,t*1.6));v+=[M[i],M[i]+sd*ww];nn+=[n,nz(n-s*sg*.2)];cc+=[b*.86,b*1.06]
        for i in range(len(rows)-1):
            if i==len(rows)-2:f.append((o+2*i,o+2*i+1,o+2*i+2) if sg>0 else (o+2*i+1,o+2*i,o+2*i+2))
            else:q=(o+2*i,o+2*i+1,o+2*i+3,o+2*i+2);f.append(q if sg>0 else q[::-1])
    P=Part(v,f,'#fff',n=np.array(nn),mat=mat);P.c=np.clip(np.array(cc),0,1);return P
def grass3(c1,c2,n=9,h=.42,sp=.28,w=.03,lean=(.15,.75)):
    o=[]
    for i in range(n):a=U(0,6.28);r=sp*math.sqrt(U(0,1));x,y=r*math.cos(a),r*math.sin(a);o.append(blade3((x,y,0),h*U(.6,1.2),U(*lean),a+U(-1.1,1.1),w*U(.38,.58),c1,c2))
    return o
def frond3(n,L,w,c1,c2,up=.6,seg=9,curl=.7,w0=None):
    """вайи папоротника: стержень и ряды листочков"""
    o=[]
    for i in range(n):
        a=i/n*6.283+U(-.25,.25);d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);l=L*U(.75,1.15);tw=U(-.25,.25);P=lambda t:d*l*t*.86+s*l*tw*t*t*.4+Z*l*(up*t*1.55-curl*t*t*1.05);o.append(tube([P(0),P(.35),P(.7),P(1.)],[w*.10,w*.075,w*.05,w*.02],'#5f6d34',4))
        for j in range(seg):
            t=.16+.80*j/(seg-1);p=P(t);tn=nz(P(min(1,t+.06))-P(t-.06));ll=w*2.3*math.sin(math.pi*min(.97,t*.80+.16))*U(.9,1.1)
            for sg in(-1,1):o.append(leaf3(p,0,ll,ll*.20,c1,c2,-.10,(0,.4,1.),.5,.6,up=s*sg*.95+tn*.50+Z*.10))
        o.append(leaf3(P(.95),0,w*.9,w*.18,c1,c2,0.,(0,.4,1.),.4,.4,up=nz(P(1.)-P(.9))))
    return o
B={}
def vp(f):B[f.__name__]=f;return f
@vp
def fern():return frond3(9,.78,.115,'#35562a','#86a94c')
@vp
def herb():
    o=[leaf3((0,0,.01),i*2.4,U(.22,.40),U(.045,.065),'#44703a','#a0c46c',U(.7,1.5)) for i in range(11)]
    for i in range(6):
        a=i*2.1;b=.09+.02*(i%2);h=.36+.045*i;q=np.array([b*math.cos(a),b*math.sin(a),h]);o.append(tube([(0,0,0),q*[.4,.4,.6],q],[.008,.006,.004],'#5f8a40',5))
        for j in range(9):r=.034*math.sqrt(j/9);o.append(ell((.013,.013,.011),['#f6f2e6','#ece4d0','#fffaf0'][j%3],6,4).tr(q+[r*math.cos(j*2.4),r*math.sin(j*2.4),.012-r*.25]))
    return o
@vp
def reed():
    o=[]
    for i in range(13):
        x,y=U(-.3,.3),U(-.3,.3);h=U(1.0,1.85);b=U(-.18,.18);b2=U(-.12,.12);o.append(tube([(x,y,-.05),(x+b*.25,y+b2*.25,h*.5),(x+b*.6,y+b2*.6,h*.8),(x+b,y+b2,h)],[.016,.013,.010,.007],'#8f8f50',6))
        for j in range(3):o.append(blade3((x+b*.1,y+b2*.1,h*(.12+.18*j)),U(.5,.85),U(.45,.95),U(0,6.28),.017,'#6b7d3a','#a9b264'))
        if i%2==0:o+=[lathe([(.0,0),(.026,.012),(.033,.05),(.033,.17),(.025,.215),(.004,.225)],9,'#5f4026',mat='cloth').tr((x+b*.9,y+b2*.9,h-.17)),cyl(.004,.10,4,'#b59a55').tr((x+b,y+b2,h+.03))]
    return o
@vp
def sc_broad():return [leaf3((.03*math.cos(i*2.4),.03*math.sin(i*2.4),.0),i*2.4,U(.22,.40),U(.062,.095),'#3a5f28','#8fb050',U(.5,1.15),(0,.22,.5,.8,1.)) for i in range(11)]
def heart(t):return math.sin(math.pi*min(.985,t**.62*.80+.17))**.65
@vp
def sc_clover():
    o=[]
    for i in range(17):
        r=.34*math.sqrt(U(0,1));a=U(0,6.28);x,y,h=r*math.cos(a),r*math.sin(a),U(.05,.13);lx,ly=U(-.03,.03),U(-.03,.03);o.append(tube([(x,y,0),(x+lx,y+ly,h)],[.0045,.003],'#5a8442',4));t0=U(0,6)
        for j in range(3):o.append(leaf3((x+lx,y+ly,h),t0+j*2.094,.062,.032,'#376a2c','#86b85c',.35,(0,.55,1.),.30,.7,wid=heart))
    for i in range(4):
        r=.26*math.sqrt(U(0,1));a=U(0,6.28);q=np.array([r*math.cos(a),r*math.sin(a),U(.13,.19)]);o.append(tube([q*[1,1,0],q],[.005,.004],'#5a8442',4))
        for j in range(13):e=math.asin(1-1.75*j/12);g=j*2.4;v=np.array([math.cos(g)*math.cos(e),math.sin(g)*math.cos(e),math.sin(e)]);o.append(dot(.0075,['#f2eaf2','#e0b4d4','#d9a0cc'][(i+j//5)%3],3,1.9).tr((0,0,0),(math.degrees(math.acos(v[2])),0,math.degrees(math.atan2(v[1],v[0]))+90)).tr(q+v*.010))
    return o
@vp
def sc_lily():
    o=[]
    for i in range(4):
        x,y,r=[(-.3,.25),(.38,.1),(-.1,-.4),(.25,.5)][i][0]+U(-.1,.1),[(-.3,.25),(.38,.1),(-.1,-.4),(.25,.5)][i][1]+U(-.1,.1),U(.17,.30);n=20;a0=U(0,6.28);v=[(x,y,.016)];c=[lin('#7a9a4a')]
        for R_,z,cl in((.45,.014,'#5a8a40'),(.86,.016,'#6b9c4c'),(1.,.034,'#8fae5a')):
            for k in range(n+1):a=a0+.22+k/n*5.84;v.append((x+r*R_*math.cos(a),y+r*R_*math.sin(a),z+.006*math.sin(a*5)*R_));c.append(lin(cl)*(.88 if k%3 else 1.1))
        m=n+1;f=[(0,1+k,2+k) for k in range(n)]+[(1+j*m+k,1+(j+1)*m+k,2+(j+1)*m+k,2+j*m+k) for j in(0,1) for k in range(n)];P=Part(v,f,'#fff',mat='leaf');P.c=np.array(c);o.append(P)
        if i in(0,2):
            for ring,(L,t,cc) in enumerate(((.13,.15,'#f0c8dc'),(.115,.45,'#f4d8e4'),(.085,.9,'#f8ecf0'))):
                for j in range(9-ring):o.append(leaf3((x+.05,y,.03),j*6.283/(9-ring)+ring*.35,L,.030,cc,'#ffffff',t,(0,.35,.75,1.),.45,-.2))
            for j in range(12):o.append(cone(.004,.035,'#f0c040',4).tr((x+.05+.012*math.cos(j*2.4),y+.012*math.sin(j*2.4),.05),(U(-25,25),U(-25,25),0)))
    return o
@vp
def sc_heath():
    o=[]
    for i in range(14):
        a=i*2.4;b=U(.06,.25);h=U(.17,.34);p=np.array([b*math.cos(a),b*math.sin(a),h]);o.append(tube([(0,0,0),p*[.45,.45,.6],p],[.009,.006,.003],'#5a4330',4))
        for j in range(12):
            t=.40+.60*j/11;q=p*[t**1.3,t**1.3,t**.8];fl=j>4;g=j*2.4+i
            if fl:o.append(dot(.0105,['#a8559f','#c07abc','#94498c','#cf94cf'][(i+j)%4],3,1.2).tr(q+np.array([math.cos(g),math.sin(g),.3])*.011))
            else:o.append(leaf3(q,g,.034,.006,'#4f6034','#7f9048',.9,(0,.5,1.)))
    return o
# цветы полей: лепестки чашечкой, стебли круглые
def petal3(p,a,l,w,up,c,droop=0.):
    d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);p=np.array(p,float);m=p+d*l*.55+[0,0,up*.7];e=p+d*l+[0,0,up-droop];r=w*.45;c=lin(c);v=[p,m-[0,0,r*.5],e];N=[];q=[]
    V=[p,m-s*w+[0,0,r*.55],e,m-[0,0,r*.45],  p,m-[0,0,r*.45],e,m+s*w+[0,0,r*.55]];n0=nz(Z-d*(up/max(l,.01))*.8);nL=nz(n0+s*.55);nR=nz(n0-s*.55)
    P=Part(V,[(0,3,2,1),(4,7,6,5)],'#fff',n=np.array([nL]*4+[nR]*4),mat='leaf');g=U(.9,1.1);P.c=np.clip(np.array([c*.55,c*1.08,c*1.12,c*.80]+[c*.55,c*.80,c*1.12,c*1.08])*g,0,1);return P
def leaf_f(x,y,z,a,l,w,c='#58793a'):return blade3((x,y,z),l*.9,.95,a,w*.55,c,'#8fb05a',rows=(0,.5,1.))
def dot(r,c,seg=4,h=1.,**k):   # крошечный шарик: 8 граней
    v=[(0,0,-r*h)]+[(r*math.cos(a),r*math.sin(a),0) for a in np.arange(seg)/seg*6.283]+[(0,0,r*h)];return Part(v,[(0,1+(j+1)%seg,1+j) for j in range(seg)]+[(seg+1,1+j,1+(j+1)%seg) for j in range(seg)],c,**k)
FL.ell=lambda r,c,s=6,ri=3,**k:(lambda R_:dot(R_[0],c,5,R_[2]/R_[0]))(np.array([r]*3 if np.isscalar(r) else r,float))
FL.petal=petal3;FL.leaf=leaf_f
def big_flower(col,ctr,n,L,w,cup,m=5,h=(.26,.46)):
    o=[]
    for i in range(m):
        r=.32*math.sqrt(U(0,1));a=U(0,6.28);x,y=r*math.cos(a),r*math.sin(a);H=U(*h);lx,ly=U(-.06,.06),U(-.06,.06);t=np.array([x+lx,y+ly,H]);o.append(tube([(x,y,0),(x+lx*.4,y+ly*.4,H*.55),t],[.008,.0065,.005],'#5f8a40',5));a0=U(0,6)
        for j in range(n):o.append(leaf3(t,a0+j/n*6.283,L*U(.92,1.08),w,col[0],col[1],cup,(0,.40,.80,1.),.35,.9 if cup>.3 else .4,wid=heart))
        o.append(ell((L*.22,L*.22,L*.17),ctr,8,5).tr(t+[0,0,L*.05]));o+=[blade3((x,y,.01),U(.14,.24),.8,U(0,6.28),.012,'#4f7a38','#8fb05a') for _ in range(3)]
    return o
@vp
def flower1():return big_flower(('#cfc4e0','#f4f0fa'),'#e8b93a',7,.062,.018,.35)
@vp
def flower2():return big_flower(('#5a4eb0','#8f84de'),'#f0e6a0',5,.058,.026,.8)
@vp
def flower3():return big_flower(('#b03a30','#e86a58'),'#3a2a20',5,.066,.034,.9)
@vp
def g_blade():   # объёмные травинки поверх мягкой основы
    o=[]
    for i in range(7):a=U(0,6.28);r=.30*math.sqrt(U(0,1));o.append(blade3((r*math.cos(a),r*math.sin(a),0),U(.34,.66),U(.25,.95),a+U(-1.2,1.2),U(.0085,.0125),'#f2f2f2',['#ffffff','#fff2c8','#f0ffe8'][i%3],rows=(0,.5,1.)))
    return o
@vp
def g_blade2():
    o=[]
    for i in range(7):a=U(0,6.28);r=.26*math.sqrt(U(0,1));o.append(blade3((r*math.cos(a),r*math.sin(a),0),U(.18,.38),U(.35,1.05),a+U(-1.,1.),U(.008,.012),'#f2f2f2',['#ffffff','#fff2c8','#f0ffe8'][i%3],rows=(0,.5,1.)))
    return o
PR.leafq=lambda p,a,L,w,c,c2,tilt=.2:leaf3(p,a,L,w,c,c2,tilt,(0,.38,.76,1.));PR.grass=grass3;PR.fronds=lambda n,L,w,c1,c2,up=.6,seg=4,curl=.7:[blade3((U(-.04,.04),U(-.04,.04),0),L*U(.75,1.1)*(.7+.5*up),U(.5,1.),i/n*6.283+U(-.2,.2),w*.62,c1,c2,rows=(0,.25,.5,.78,1.)) for i in range(n)]
for m_ in(FL,RU):
    for k in('fronds','leafq','grass'):
        if hasattr(m_,k):setattr(m_,k,getattr(PR,k))
for n in('sc_leaf','sc_dry','sc_frost'):B[n]=PR.M[n]
B.update(FL.B)
for n in('wheat','heather'):
    if n in getattr(RU,'M',{}):B[n]=RU.M[n]
    elif hasattr(RU,n):B[n]=getattr(RU,n)
if __name__=='__main__':
    for n in(ARG or B):
        reset();mk.rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=B[n]();to_mesh(P,n,not n.startswith(('g_','fl_')),10,.35);export(n);print('##',n,sum(len(p.v) for p in P),flush=True)
