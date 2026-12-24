# Предметы, оружие и ловушки, третья версия: чистый металл, читаемый силуэт, у каждого материала свой вид
from mk import *
BRZ='#d2933c';IRN='#8c98a6';STR='#cfe4fa';FLT='#4d535f';STN='#9a9c98';WOOD='#7d5a3a';DARK='#4a3423';CYAN='#22c4f0';LEA='#5b3b25';CORD='#d8c591';GOLD='#e0b04a'
P_='polish'
def U(a,b):return rng.uniform(a,b)
def cr(P,n=4):
    """сглаженная ломаная"""
    P=[np.array(p,float) for p in P];o=[]
    for i in range(len(P)-1):
        a=P[max(i-1,0)];b=P[i];c=P[i+1];d=P[min(i+2,len(P)-1)]
        for k in range(n):
            t=k/n;o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o+[P[-1]]
def plate(pts,t,bev,c,edge=None,mat=P_,axis=0,ex=None):
    """пластина по контуру (y,z): середина толстая, кромка сходит на нет. ex: у каких точек кромка тупая"""
    p=np.array(pts,float);n=len(p);A=.5*np.sum(p[:,0]*np.roll(p[:,1],-1)-np.roll(p[:,0],-1)*p[:,1]);p=p if A>0 else p[::-1]
    d1=p-np.roll(p,1,0);d2=np.roll(p,-1,0)-p;d1/=np.linalg.norm(d1,axis=1)[:,None]+1e-9;d2/=np.linalg.norm(d2,axis=1)[:,None]+1e-9;nn=np.c_[-(d1+d2)[:,1],(d1+d2)[:,0]];nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-9
    q=p+nn*np.minimum(bev,1)[...,None] if not np.isscalar(bev) else p+nn*bev
    v=[(t,*a) for a in q]+[(0,*a) for a in p]+[(-t,*a) for a in q];f=[tuple(range(n)),tuple(range(2*n,3*n))[::-1]]
    for i in range(n):j=(i+1)%n;f+=[(i,n+i,n+j,j),(n+i,2*n+i,2*n+j,n+j)]
    P=Part(v,f,c,smooth=False,mat=mat,jit=.02)
    if edge:P.c[n:2*n]=lin(edge)
    if axis==1:P.v=P.v[:,[1,0,2]]*[1,-1,1]
    return P
def wrap(z0,z1,r,c=LEA,c2='#8a6240',mat='leather'):
    o=[tube([(0,0,z0),(0,0,z1)],[r,r],c,10,mat=mat)];n=max(3,int((z1-z0)/.021))
    return o+[tube([(r*1.03*math.cos(a),r*1.03*math.sin(a),z0+(i+.5)*(z1-z0)/n+.008*math.sin(a)) for a in np.linspace(0,6.283,9)],[.0062]*9,c2,4,mat=mat) for i in range(n)]
def cord(z,r,n=4,c=CORD,rr=.006,x=0,y=0):return [tube([(x+r*math.cos(a),y+r*math.sin(a),z+.0017*rr/.006*a) for a in np.linspace(0,6.283*n,9*n)],[rr]*(9*n),c,5,mat='cloth')]
def ring(r,z,h,c,mat=P_,seg=14,x=0,y=0):return lathe([(r*.96,z),(r*1.1,z+h*.2),(r*1.1,z+h*.8),(r*.96,z+h)],seg,c,mat=mat).tr((x,y,0))
def pole(z0,z1,r,c=WOOD,b=.004):return tube([(0,0,z0),(b,0,z0*.5+z1*.5),(-b,0,z0*.2+z1*.8),(0,0,z1)],[r*1.08,r*.94,r*.96,r*1.05],c,10,mat='bark')
def gem(r,c=CYAN,seg=6,**k):return ell(r,c,seg,4,smooth=False,mat='gem',**k)
def crystal(r,h,c=CYAN,seg=6):return lathe([(r*.7,0),(r,h*.18),(r*.86,h*.72),(.003,h)],seg,c,smooth=False,mat='gem')
# ---------- клинки ----------
def bl_(prof,z0,L,t,c,edge,fl=0.,curve=0.,fc=None,n=16):
    """prof(k)->полуширина; fl ширина дола; плоские грани, светлая кромка"""
    v=[];f=[];Z=np.linspace(0,1,n);C=[]
    for k in Z:
        w=max(.0015,prof(k));z=z0+L*k;y=curve*k*k;tt=t*(1-.5*k);g=min(w*.4,fl) if k<.78 else 0;h=tt*.45 if fl and k<.78 else tt
        v+=[(0,y-w,z),(tt*.75,y-w*.62,z),(tt,y-g,z),(h,y,z),(tt,y+g,z),(tt*.75,y+w*.62,z),(0,y+w,z),(-tt*.75,y+w*.62,z),(-tt,y+g,z),(-h,y,z),(-tt,y-g,z),(-tt*.75,y-w*.62,z)]
    for i in range(n-1):
        for j in range(12):f.append((i*12+j,i*12+(j+1)%12,(i+1)*12+(j+1)%12,(i+1)*12+j))
    P=Part(v,f,c,smooth=False,mat=P_,jit=.015);e=lin(edge)
    for i in range(n):P.c[i*12]=e;P.c[i*12+6]=e;P.c[i*12+3]*=.55 if fl and Z[i]<.78 else 1;P.c[i*12+9]*=.55 if fl and Z[i]<.78 else 1
    return P
def pt(k,a=.86,p=1.3):return 1 if k<a else max(0,1-((k-a)/(1-a))**p)
leaf=lambda w:(lambda k:w*(.72+.5*math.sin(math.pi*min(1,k*1.18))**1.6)*pt(k,.8,1.15))
strt=lambda w:(lambda k:w*(1-.22*k)*pt(k,.88,1.25))
def gems(z0,L,n,c=CYAN,r=.012,y=0):return [gem((r*1.35,r*1.0,r*1.9),c).tr((0,y,z0+L*(i+.5)/n)) for i in range(n)]
MET=dict(bronze=(BRZ,'#ffe0a0'),iron=(IRN,'#e8eef5'),star=(STR,'#ffffff'),flint=(FLT,'#b9c2cf'),stone=(STN,'#d2d4ce'),bone=('#e2d6b4','#fbf5e2'))
def flint(pts,t,c=FLT,edge='#aab4c4',seed=0,mat='gloss'):
    """оббитый камень: рваная кромка, сколы"""
    q=np.random.default_rng(seed);p=np.array(cr(list(pts)+[pts[0]],3)[:-1]);p=p+q.normal(size=p.shape)*.0045;P=plate(p,t,.022,c,edge,mat);n=len(p);P.v[:n,0]*=q.uniform(.6,1.3,n);P.v[2*n:,0]*=q.uniform(.6,1.3,n);P.c*=q.uniform(.78,1.22,(len(P.c),1));return P
def sword(m):
    c,e=MET[m]
    if m=='bronze':
        return wrap(-.1,.06,.017,'#4a2c1c','#8a5a36')+[bl_(leaf(.046),.09,.66,.013,c,e),plate([(-.085,.075),(-.075,.1),(-.03,.115),(0,.122),(.03,.115),(.075,.1),(.085,.075),(.03,.06),(-.03,.06)],.02,.008,'#e2a94c'),ell((.024,.034,.03),'#e2a94c',12,8,mat=P_).tr((0,0,-.125)),ell(.008,'#7a2f22',8,6,mat='gloss').tr((.024,0,-.125))]+[tube([(s*.0135,0,.12),(s*.0135,0,.6)],[.004,.002],'#f2c877',5,mat=P_) for s in(1,-1)]
    if m=='iron':
        o=wrap(-.1,.06,.017,'#2c211b','#5b4634')+[bl_(strt(.041),.09,.86,.012,c,e,.013),box((.034,.24,.03),'#5a636d',.01,mat=P_).tr((0,0,.082)),box((.03,.1,.028),'#5a636d',.01,mat=P_).tr((0,0,-.115))]
        return o+[ell((.02,.02,.026),'#5a636d',10,7,mat=P_).tr((0,y,-.138+abs(y)*.25)) for y in(-.034,0,.034)]+[box((.036,.006,.032),GOLD,.001,mat=P_).tr((0,y,.082)) for y in(-.09,-.045,.045,.09)]
    if m=='star':
        o=wrap(-.12,.06,.017,'#20303f','#5f9ec0')+[bl_(strt(.044),.1,.98,.012,c,e,.012)]+gems(.18,.6,6)
        o+=[tube(cr([(0,-.15,.14),(0,-.1,.085),(0,0,.08),(0,.1,.085),(0,.15,.14)],4),[.007]+[.013]*15+[.007],GOLD,8,mat=P_),gem((.026,.026,.032)).tr((0,0,.085)),ring(.022,-.14,.03,GOLD),crystal(.02,.05).tr((0,0,-.135),(180,0,0))]
        return o
    if m=='bone':
        z=[(-.03,.08),(-.045,.2),(-.03,.24),(-.052,.33),(-.034,.37),(-.052,.47),(-.034,.51),(-.046,.6),(-.02,.7),(.01,.78),(.03,.66),(.036,.5),(.034,.3),(.03,.08)]
        return wrap(-.1,.06,.019,LEA,CORD)+[plate(z,.014,.012,'#e2d6b4','#fffbe8','bone'),ell((.03,.03,.026),'#e2d6b4',9,7,mat='bone').tr((0,-.014,-.12)),ell((.03,.03,.026),'#e2d6b4',9,7,mat='bone').tr((0,.014,-.12))]+cord(.055,.034,5)+[tube([(.0,.02,.05),(.03,.05,.0),(.03,.06,-.08)],[.004,.004,.012],'#8a3b2e',5,mat='cloth')]
def dagger(m):
    c,e=MET[m]
    if m=='flint':return wrap(-.11,.05,.018)+[flint([(-.03,.05),(-.036,.16),(-.024,.27),(0,.35),(.02,.25),(.03,.14),(.024,.05)],.015,seed=3)]+cord(.035,.028,4)
    o=wrap(-.1,.05,.0155,'#2c211b' if m!='bronze' else '#4a2c1c','#6b4b34' if m!='star' else '#5f9ec0')
    if m=='bronze':return o+[bl_(leaf(.034),.075,.31,.011,c,e),plate([(-.05,.06),(-.045,.085),(0,.095),(.045,.085),(.05,.06),(0,.05)],.018,.006,'#e2a94c'),ell((.02,.026,.02),'#e2a94c',10,7,mat=P_).tr((0,0,-.115))]
    if m=='iron':return o+[plate([(-.026,.07),(-.03,.25),(-.012,.36),(.006,.42),(.014,.32),(.02,.22),(.02,.07)],.009,.013,c,e),box((.03,.085,.022),'#5a636d',.007,mat=P_).tr((0,0,.062)),box((.026,.05,.026),'#5a636d',.008,mat=P_).tr((0,0,-.115))]
    return o+[bl_(strt(.03),.075,.38,.01,c,e,.008)]+gems(.12,.2,3,r=.009)+[tube([(0,-.06,.09),(0,-.03,.062),(0,.03,.062),(0,.06,.09)],[.006,.011,.011,.006],GOLD,7,mat=P_),gem(.019).tr((0,0,-.12))]
def axehead(m,s=1.,z=.63,dbl=False):
    """голова топора: y<0 лезвие"""
    c,e=MET[m];K=lambda P:[(y*s,z+(q-.63)*s) for y,q in P]
    if m=='stone':o=[rock(.1*s,'#8f928e',3,.3,(.42,1.35,.75),5,mat='stone').tr((0,-.06*s,z)),plate(K([(-.11,.55),(-.2,.56),(-.225,.63),(-.2,.71),(-.11,.71)]),.022,.03*s,'#a3a6a1','#d8dad4','stone')]+[tube([(sx*.03,.035,z-.055),(-sx*.03,-.045*s,z+.055)],[.007,.007],CORD,5,mat='cloth') for sx in(-1,1)];return o+cord(z-.07,.029,3)+cord(z+.055,.029,2)
    if m=='flint':return [flint(K([(-.03,.6),(-.12,.555),(-.215,.54),(-.235,.63),(-.215,.72),(-.12,.7),(-.03,.67),(.07,.665),(.085,.635),(.07,.6)]),.024,seed=5)]+cord(z-.075,.029,4)+cord(z+.05,.029,3)+[tube([(sx*.032,.03,z-.05),(-sx*.032,-.04,z+.05)],[.0065,.0065],CORD,5,mat='cloth') for sx in(-1,1)]
    if m=='bronze':h=K(cr([(-.03,.595),(-.11,.57),(-.18,.5),(-.225,.55),(-.245,.635),(-.225,.72),(-.18,.77),(-.11,.695),(-.03,.67)],3))
    elif m=='iron':h=K(cr([(-.03,.6),(-.1,.575),(-.14,.47),(-.21,.4),(-.25,.5),(-.262,.61),(-.245,.7),(-.215,.745),(-.12,.7),(-.03,.685)],3))
    else:h=K(cr([(-.03,.6),(-.1,.58),(-.17,.47),(-.245,.42),(-.27,.52),(-.28,.635),(-.27,.75),(-.245,.85),(-.17,.79),(-.1,.69),(-.03,.67)],3))
    ty=.02 if m!='star' else .018;o=[plate(h,ty,.03*s,c,e)]
    if dbl:q=plate(h,ty,.03*s,c,e);q.v[:,:2]*=-1;o.append(q)
    else:o.append(box((.045,.06*s,.075*s),c,.012,mat=P_).tr((0,.045*s,z)))
    o.append(lathe([(.031,-.062*s),(.037,-.05*s),(.034,0),(.037,.05*s),(.031,.062*s)],14,c,mat=P_).tr((0,0,z)))
    if m=='bronze':o+=[tube([(sx*.021*1,-.1*s,z-.03*s),(sx*.021,-.13*s,z+.005),(sx*.021,-.1*s,z+.04*s)],[.004]*3,'#8a5a1f',5,mat=P_) for sx in(-1,1)]
    if m=='star':o+=[gem((.026,.02,.03)).tr((0,-.115*s,z)),gem((.024,.012,.018)).tr((0,-.17*s,z+.05*s)),gem((.024,.012,.018)).tr((0,-.17*s,z-.045*s))]
    return o
def axe(m,s=1.):
    wd={'star':DARK,'iron':'#6a4a30'}.get(m,WOOD);return [pole(-.2,.74,.021,wd)]+wrap(-.17,.06,.0235)+axehead(m,s)+[ring(.024,-.215,.025,MET[m][0] if m not in('stone','flint') else LEA,P_ if m not in('stone','flint') else 'leather')]
def gaxe(m):
    wd={'star':DARK,'iron':'#5a3d28'}.get(m,WOOD);o=[pole(-.34,1.02,.0245,wd)]+wrap(-.26,.02,.027)+wrap(.16,.34,.027);c=MET[m][0]
    o+=axehead(m,1.42 if m!='stone' else 1.75,.86,m=='star')
    if m=='iron':o+=[plate([(.03,.83),(.11,.845),(.19,.86),(.11,.875),(.03,.9)],.02,.012,c,'#e8eef5'),cone(.022,.14,c,6,smooth=False,mat=P_).tr((0,0,1.0)),ring(.028,.6,.03,c),ring(.028,.68,.03,c)]
    if m=='bronze':o+=[box((.05,.1,.11),c,.02,mat=P_).tr((0,.075,.86)),ring(.028,.68,.025,c),ring(.028,1.0,.035,c)]
    if m=='star':o+=[crystal(.026,.13).tr((0,0,1.0)),ring(.029,.62,.03,GOLD),ring(.029,.98,.035,GOLD)]
    if m!='stone':o.append(ring(.028,-.36,.03,c))
    return o
def gsw(m):
    c,e=MET[m];o=wrap(-.2,.26,.0195,'#3b2418' if m!='star' else '#20303f','#80583a' if m!='star' else '#5f9ec0')
    if m=='bronze':return o+[bl_(leaf(.064),.31,.98,.017,c,e),plate(cr([(-.15,.25),(-.14,.29),(-.05,.31),(0,.325),(.05,.31),(.14,.29),(.15,.25),(.05,.262),(0,.255),(-.05,.262),(-.15,.25)],2)[:-1],.022,.008,'#e2a94c'),ell((.03,.042,.036),'#e2a94c',12,8,mat=P_).tr((0,0,-.225))]+[tube([(s*.0175,0,.36),(s*.0175,0,1.1)],[.005,.002],'#f2c877',5,mat=P_) for s in(1,-1)]
    if m=='iron':return o+[bl_(strt(.058),.3,1.12,.016,c,e,.016),box((.04,.36,.036),'#5a636d',.012,mat=P_).tr((0,0,.29)),bl_(lambda k:.05-.02*k,.3,.14,.02,'#5a636d','#8c98a6',n=4),lathe([(.0,-.035),(.03,-.03),(.036,0),(.03,.03),(0,.035)],12,'#5a636d',mat=P_).tr((0,0,-.225),(0,90,0))]+[ell(.022,'#5a636d',9,7,mat=P_).tr((0,y,.29)) for y in(-.18,.18)]
    return o+[bl_(strt(.06),.3,1.2,.016,c,e,.015)]+gems(.42,.76,7,r=.015)+[tube(cr([(0,-.2,.36),(0,-.12,.285),(0,0,.275),(0,.12,.285),(0,.2,.36)],4),[.008]+[.017]*15+[.008],GOLD,9,mat=P_),gem((.034,.034,.042)).tr((0,0,.285)),ring(.026,-.225,.03,GOLD),crystal(.026,.075).tr((0,0,-.215),(180,0,0))]
def hatchet(m):
    wd={'star':DARK,'iron':'#6a4a30'}.get(m,WOOD);return [pole(-.14,.5,.0185,wd)]+wrap(-.12,.06,.0205)+axehead(m,.78,.42)
def pick(m):
    c,e=MET.get(m,('#e6d9b4','#fbf5e2'));mt=P_ if m!='horn' else 'bone';A=[(0,-.4,.52),(0,-.3,.645),(0,-.16,.72),(0,0,.745),(0,.14,.72),(0,.27,.665),(0,.33,.62)] if m!='horn' else [(0,-.4,.6),(0,-.3,.7),(0,-.15,.74),(0,0,.735),(0,.1,.72),(0,.19,.7)]
    o=[pole(-.2,.78,.021,WOOD if m!='star' else DARK)]+wrap(-.17,.06,.0235)+[tube(cr(A,3),list(np.interp(np.linspace(0,1,3*len(A)-2),np.linspace(0,1,7),[.004,.021,.031,.038,.031,.025,.02])),c,6 if m!='horn' else 9,smooth=m=='horn',mat=mt)]
    if m=='horn':return o+cord(.66,.03,4)+cord(.765,.03,3)+[tube([(sx*.036,-.05,.69),(-sx*.03,.05,.79)],[.0065]*2,CORD,5,mat='cloth') for sx in(-1,1)]
    o+=[plate([(.31,.66),(.4,.6),(.375,.52),(.27,.6)],.012,.012,c,e),lathe([(.034,-.055),(.046,-.04),(.046,.04),(.034,.055)],12,{'bronze':'#a8701f','iron':'#5a636d','star':GOLD}[m],mat=P_).tr((0,0,.735))];return o+([gem((.05,.02,.024)).tr((0,0,.737))] if m=='star' else [])
def spear(m,L=1.):
    c,e=MET[m];o=[pole(-.75,.93,.0175,WOOD)]+wrap(-.14,.14,.0205)
    if m=='flint':return o+[flint([(-.02,.9),(-.05,.99),(-.045,1.08),(0,1.24),(.042,1.08),(.048,.99),(.02,.9)],.018,seed=8)]+cord(.86,.024,5)+[tube([(0,.02,.85),(.02,.05,.74),(.01,.06,.66)],[.004,.004,.011],'#a8452f',5,mat='cloth')]
    if m=='bronze':return o+[bl_(leaf(.052),.95,.32,.014,c,e),lathe([(.02,.84),(.026,.87),(.021,.96)],12,c,mat=P_),ring(.022,.8,.02,c),cone(.018,.09,c,7,mat=P_).tr((0,0,-.75),(180,0,0))]
    return o+[bl_(strt(.05),.98,.42,.013,c,e,.01),plate([(-.03,.95),(-.1,1.0),(-.11,1.05),(-.06,1.02),(0,1.0),(.06,1.02),(.11,1.05),(.1,1.0),(.03,.95)],.012,.008,c,e),lathe([(.02,.8),(.027,.84),(.022,1.)],12,'#5a636d',mat=P_),cone(.02,.11,c,7,mat=P_).tr((0,0,-.75),(180,0,0))]+cord(.72,.021,8,'#a8452f')
def mace(m):
    c=MET[m][0];o=[pole(-.2,.62,.0215,'#6a4a30')]+wrap(-.17,.06,.024)+[ring(.025,-.215,.025,c)]
    if m=='bronze':return o+[lathe([(.028,.52),(.036,.55),(.036,.57),(.05,.6),(.05,.8),(.036,.83),(.0,.86)],14,c,mat=P_)]+[plate([(.04,.6),(.1,.635),(.122,.7),(.1,.765),(.04,.8)],.011,.009,c,'#ffe0a0').tr(rot=(0,0,a)) for a in range(0,360,45)]
    return o+[lathe([(.028,.5),(.036,.53),(.034,.6)],14,'#5a636d',mat=P_),ell(.084,c,16,11,mat=P_).tr((0,0,.7))]+[cone(.021,.075,'#c8d2dc',6,smooth=False,mat=P_).tr(np.array([math.cos(a)*math.cos(b),math.sin(a)*math.cos(b),math.sin(b)])*.072+[0,0,.7],(0,90-math.degrees(b),math.degrees(a))) for b,n in((.0,8),(.8,5),(-.7,5)) for a in np.arange(n)*6.283/n]+[cone(.021,.08,'#c8d2dc',6,smooth=False,mat=P_).tr((0,0,.775))]
def maul():return [pole(-.32,.82,.024)]+wrap(-.26,.02,.0265)+wrap(.14,.3,.0265)+[rock(.17,'#8f928e',3,.22,(.72,1.25,.72),9,mat='stone').tr((0,0,.78)),rock(.05,'#5f7440',2,.3,(.9,1.2,.5),4,mat='moss').tr((.03,.08,.87))]+[tube([(s*.125,-.06+k,.68),(s*.03,.0+k*.3,.915),(-s*.125,.06+k,.88)],[.01]*3,LEA,6,mat='leather') for s in(-1,1) for k in(-.02,.02)]+cord(.62,.031,6)
def jav(m):
    c,e=MET[m];o=[tube([(0,0,-.55),(0,0,0),(0,0,.52)],[.009,.0135,.011],'#8a6640',8,mat='bark')]+wrap(-.06,.06,.015)+[plate([(.006,-.52),(.04,-.5),(.04,-.36),(.006,-.3)],.002,.003,['#d8d0ba','#a8452f','#d8d0ba'][i],None,'cloth').tr(rot=(0,0,120*i)) for i in range(3)]
    return o+([flint([(-.014,.48),(-.032,.55),(0,.72),(.032,.55),(.014,.48)],.012,seed=11)]+cord(.46,.015,5) if m=='flint' else [bl_(leaf(.028) if m=='bronze' else strt(.026),.53,.24,.009,c,e),lathe([(.012,.46),(.017,.49),(.013,.55)],10,c,mat=P_)]+([plate([(-.018,.53),(-.05,.47),(-.03,.55)],.008,.004,c,e),plate([(.018,.53),(.05,.47),(.03,.55)],.008,.004,c,e)] if m=='iron' else []))
def tkn(m):
    c,e=MET[m];o=[]
    for i,(a,x) in enumerate(((-13,-.03),(0,0),(13,.03))):
        k=[flint([(-.02,.04),(-.03,.13),(0,.27),(.028,.13),(.02,.04)],.01,seed=20+i)]+wrap(-.1,.05,.013) if m=='flint' else [plate([(-.017,-.02),(-.03,.08),(-.012,.2),(0,.27),(.012,.2),(.03,.08),(.017,-.02)],.007,.009,c,e),ring(.018,-.15,.02,'#5a636d')]+wrap(-.13,.0,.011,'#2c211b','#a8452f')
        o+=[q.tr((x,x*1.2,0),(a,0,0)) for q in k]
    return o[len(o)//3:2*len(o)//3] if False else o
def xbow(m):
    c,e=MET[m];d='#6a4a30' if m!='star' else DARK;gs=c if m!='star' else GOLD;o=[]
    st=plate(cr([(-.05,-.3),(.045,-.33),(.055,-.2),(.02,-.1),(.03,.0),(.03,.6),(-.02,.62),(-.035,.2),(-.02,.04),(-.03,-.1),(-.05,-.3)],2)[:-1],.026,.01,d,None,'planks');o.append(st)
    o+=[box((.014,.012,.66),'#2c211b',.003,mat='leather').tr((0,.03,.24)),tube([(0,-.03,.02),(0,-.085,.035),(0,-.09,.0),(0,-.06,-.03)],[.007]*4,gs,6,mat=P_),ring(.012,-.0,.03,gs).tr((0,0,0),(0,90,0)).tr((0,.035,.08))]
    A=cr([(-.36,.0,.36),(-.27,.0,.5),(-.12,0,.585),(0,0,.6),(.12,0,.585),(.27,0,.5),(.36,0,.36)],4);R=np.interp(np.linspace(0,1,len(A)),[0,.5,1],[.009,.021,.009]);o.append(tube([a+[0,.012,0] for a in A],list(R),c if m!='bronze' else '#7d5a3a',8,mat=P_ if m!='bronze' else 'bark'))
    o+=[tube([(-.355,.028,.365),(0,.036,.09),(.355,.028,.365)],[.0045]*3,'#efe6cc',5,mat='cloth'),box((.07,.055,.05),gs,.01,mat=P_).tr((0,.008,.59)),tube([(-.035,-.02,.62),(-.04,-.02,.72),(.04,-.02,.72),(.035,-.02,.62)],[.008]*4,gs,6,mat=P_)]
    o+=[ell(.017,gs,8,6,mat=P_).tr((x*.36,.012,.36)) for x in(-1,1)]+cord(.52,.036,4)+[cyl(.0075,.42,7,'#c9a878',mat='bark').tr((0,.043,.1)),cone(.014,.07,e,5,smooth=False,mat=P_).tr((0,.043,.52))]+[box((.002,.024,.07),'#a8452f',0,mat='cloth').tr((0,.052,.15))]
    if m=='iron':o+=[box((.056,.05,.03),c,.006,mat=P_).tr((0,.0,z)) for z in(.3,.42)]+[tube([(sx*.032,.02,.28),(sx*.034,.02,.5)],[.006]*2,c,6,mat=P_) for sx in(-1,1)]
    if m=='star':o+=[gem((.03,.02,.04)).tr((0,-.012,.34)),crystal(.012,.05).tr((0,.045,.0)),gem(.016).tr((-.36,.012,.36)),gem(.016).tr((.36,.012,.36))]
    return o
def bow(m,c='#8a6238',c2=None):
    w=dict(wood=(.62,.022),core=(.7,.024),star=(.74,.022),long=(.86,.021))[m];H=w[0];r=w[1];rec=.16 if m!='wood' else .06
    P=cr([(0,.14+(.0 if m=='wood' else -.045),-H-.03),(0,.09+(rec-.06)*.6,-H*.93),(0,-.005,-H*.66),(0,-.085,-H*.27),(0,-.07,0),(0,-.085,H*.27),(0,-.005,H*.66),(0,.09+(rec-.06)*.6,H*.93),(0,.14+(.0 if m=='wood' else -.045),H+.03)],4);n=len(P);mt='bark' if m!='star' else P_
    T=(P[4][1]+.004);o=[tube(P,list(np.interp(np.linspace(0,1,n),[0,.06,.35,.5,.65,.94,1],[.006,.011,r*.92,r,r*.92,.011,.006])),c,9,mat=mt),tube([(0,P[2][1]+.01,-H*.97),(0,P[2][1]+.01,H*.97)],[.0036]*2,'#efe6cc',5,mat='cloth')]
    o+=[q.tr((0,-.075,0)) for q in wrap(-.08,.08,r*1.12,'#4a2c1c' if m!='star' else '#20303f','#8a5a36' if m!='star' else '#5f9ec0')]
    if m=='wood':o+=cord(.3,.02,5,y=-.075)+cord(-.32,.02,5,y=-.075)
    if m=='core':o+=[tube([p+np.array([0,-.012,0]) for p in P[5:-5]],[.011]*(n-10),'#d29a5a',6,mat='bone')]+[ring(r*1.05,z,.02,BRZ,y=-.08) for z in(-.12,.1)]+[ell(.014,BRZ,8,6,mat=P_).tr(P[i]) for i in(1,n-2)]
    if m=='star':o+=[gem((.016,.016,.03)).tr(P[i]) for i in(6,10,n-11,n-7)]+[ring(r*1.05,z,.02,GOLD,y=-.08) for z in(-.12,.1)]+[crystal(.014,.06).tr(P[-2]),crystal(.014,.06).tr(P[1],(180,0,0))]
    if m=='long':o+=[tube([p+np.array([0,-.012,0]) for p in P[4:-4]],[.009]*(n-8),'#e9e0c4',6,mat='bone')]+cord(.25,.021,7,'#a8452f',y=-.08)+cord(-.28,.021,7,'#a8452f',y=-.08)+[plate([(-.004,0),(.03,.05),(.022,.2),(0,.25),(-.02,.18),(-.014,.05)],.003,.004,'#3a4048','#e6dec8','cloth').tr((.01*i,P[-6][1]-.02,P[-6][2]-.02),(150+14*i,0,0)) for i in(0,1,2)]
    return o
def arrow1(m,L=.7):
    c,e={'wood':('#9a7044','#c99a68'),'long':('#3c4450','#c8d2dc')}.get(m) or MET[m];o=[tube([(0,0,0),(0,0,L)],[.0085]*2,'#b98f5f',7,mat='bark')];mt=P_ if m not in('wood','flint') else('bark' if m=='wood' else 'gloss')
    H=[cone(.017,.1,c,6,smooth=False,mat='bark').tr((0,0,L-.02))] if m=='wood' else [plate([(-.012,L-.02),(-.034,L-.03),(0,L+.12),(.034,L-.03),(.012,L-.02)],.01,.009,c,e,mt)]
    if m=='star':H=[crystal(.024,.15).tr((0,0,L-.03)),ring(.012,L-.04,.02,GOLD)]
    f={'wood':'#cfc4a6','flint':'#aab2ba','bronze':'#c8843a','iron':'#a8452f','star':'#7fd8ff','long':'#4a3a2c'}[m];l=.13 if m!='long' else .2
    return o+H+cord(L-.06,.0105,3)+[plate([(.004,.02),(.036,.0),(.036,l-.03),(.004,l+.02)],.0018,.003,f,'#f4eedc' if m=='long' else None,'cloth').tr(rot=(0,0,120*i)) for i in range(3)]
def arrow(m):return [q.tr((0,x*.9,0),(-a,0,0)) for a,x in((-9,-.09),(0,0),(9,.09)) for q in arrow1(m,.7 if m!='long' else .8)]
def shield(m):
    R=.42;o=[];n=7;c={'wood':'#8a6238','bronze':'#7d4a28','iron':'#33444f'}[m];mt,e={'wood':('#6e5c48','#a5a49c'),'bronze':MET['bronze'],'iron':MET['iron']}[m];pm=P_ if m!='wood' else 'leather'
    for i in range(n):
        x=-R+(i+.5)*2*R/n;hh=math.sqrt(max(.01,R*R-(abs(x)+R/n*.6)**2));cc=c
        if m=='iron':cc='#8a2f2a' if i%2 else '#d8cfb8'
        if m=='bronze':cc='#2f5a5c' if i in(1,2,4,5) else '#d29a4a'
        o.append(box((2*R/n-.005,.022+.004*(i%2),hh*2),cc,.004,mat='planks').tr((x,-.018*(1-(x/R)**2),0)))
    o.append(tube([(R*math.cos(a),0,R*math.sin(a)) for a in np.linspace(0,6.283,37)],[.023]*37,mt,8,mat=pm));B=mt if m!='wood' else '#8f979e'
    o.append(lathe([(.14,0),(.135,.014),(.1,.022),(.09,.055),(.055,.088),(0,.1)],20,B,mat=P_).tr((0,-.03,0),(90,0,0)))
    o+=[ell(.012,e,8,6,mat=P_).tr((.118*math.cos(a),-.048,.118*math.sin(a))) for a in np.arange(8)*.785]+[ell(.014,B,8,6,mat=P_).tr((R*math.cos(a),-.022,R*math.sin(a))) for a in np.arange(12)*.5236+.26]
    if m=='bronze':o+=[tube([(r_*math.cos(a),-.032,r_*math.sin(a)) for a in np.linspace(0,6.283,33)],[.009]*33,mt,6,mat=P_) for r_ in(.27,)]
    if m=='iron':o+=[tube(cr([(.13*math.cos(a),-.036,.13*math.sin(a)),(.26*math.cos(a+.16),-.034,.26*math.sin(a+.16)),(.41*math.cos(a),-.022,.41*math.sin(a))],4),[.014]*9,mt,6,mat=P_) for a in np.arange(4)*1.571+.785]
    return o+[box((.03,.012,R*1.5),'#4a3423',.004,mat='planks').tr((x,.012,0)) for x in(-.2,.2)]
# ---------- именные ----------
def fang():return wrap(-.1,.05,.0155,'#2a2d33','#8f959e')+[plate(cr([(-.02,.06),(-.036,.14),(-.03,.24),(.01,.34),(.06,.4),(.03,.28),(.022,.18),(.02,.06)],3),.011,.012,'#d8dee6','#ffffff'),ell((.028,.036,.03),'#6b7078',10,8,mat=P_).tr((0,0,.065)),tube([(0,-.03,.07),(0,-.06,.1),(0,-.055,.13)],[.012,.008,.002],'#efe6cc',6,mat='bone')]+[ell(.007,'#ff5a3c',6,5,mat='gem').tr((x*.022,-.022,.075)) for x in(-1,1)]+[tube([(0,.0,-.11),(.01,.02,-.16),(.0,.03,-.22)],[.016,.02,.004],'#9aa0a8',7,mat='fur')]
def moon():
    A=[(-.02+.0,.09)];o=[pole(-.18,.3,.0195,'#2f3440')]+wrap(-.15,.1,.0215,'#20303f','#7f93b0')
    c=(-.02,.52);out=[(c[0]-.26*math.cos(a),c[1]+.26*math.sin(a)) for a in np.linspace(-1.25,2.35,20)];inn=[(c[0]+.045-.215*math.cos(a),c[1]+.02+.215*math.sin(a)) for a in np.linspace(2.2,-1.1,18)]
    return o+[plate(out+inn,.012,.012,'#b9c8e8','#ffffff'),ring(.023,.27,.04,'#d8dee6'),gem((.03,.026,.03),'#a8c8ff').tr((0,0,.32)),ring(.022,-.2,.025,'#d8dee6')]
def butcher():
    c='#79808a';o=[pole(-.34,.84,.026,'#3a2a20')]+wrap(-.27,.02,.028,'#3a1f1a','#8a3b2e')+wrap(.16,.34,.028,'#3a1f1a','#8a3b2e')
    h=[(-.02,.52),(-.3,.5),(-.33,.56),(-.34,.8),(-.33,1.02),(-.05,1.06),(.05,1.0),(.05,.6)]
    o+=[plate(h,.017,.034,c,'#e6ebf0'),lathe([(.036,.5),(.042,.52),(.042,1.0),(.036,1.02)],12,'#4a4f57',mat=P_),lathe([(.0,-.02),(.03,-.02),(.03,.02),(0,.02)],12,'#26282c',mat='plain').tr((0,-.25,.96),(0,90,0))]
    return o+[plate([(-.3,.62),(-.335,.6),(-.335,.7),(-.28,.68)],.0185,.004,'#7a2a22','#8a3228','rusty')]+[ell(.014,'#c8d2dc',8,6,mat=P_).tr((x*.02,-.05,z)) for x in(-1,1) for z in(.6,.78,.96)]+[tube([(0,.03,-.35),(.02,.05,-.42),(.0,.06,-.5)],[.006,.006,.006],'#6a7078',5,mat=P_)]
def thorn():
    o=[tube(cr([(0,0,-.75),(.012,.008,-.3),(-.01,0,.1),(.01,-.006,.5),(0,0,.95)],3),[.018]*13,'#4a3a30',9,mat='bark')]+wrap(-.14,.14,.022,'#2a3a24','#6f8a4a')
    o+=[bl_(leaf(.034),.95,.46,.014,'#5a6a58','#c9e0a8')]+[tube(cr([(0,0,.93+.02*i),(0,s*.05,1.0+.07*i),(0,s*.1,.96+.06*i)],3),[.011,.01,.009,.007,.005,.003,.002],'#5a6a58',6,mat=P_) for s in(-1,1) for i in range(3)]
    for i in range(9):a=i*2.4;z=.22+.08*i;o.append(cone(.009,.05,'#7a6a4a',5,mat='bone').tr((.015*math.cos(a),.015*math.sin(a),z),(0,70,math.degrees(a))))
    return o+[tube([(.022*math.cos(t),.022*math.sin(t),.3+.035*t) for t in np.linspace(0,17,50)],[.0055]*50,'#7a2f3a',5,mat='bark')]
# ---------- предметы ----------
def logq(a,b,r,c='#5f4630',e='#d9a868'):
    a=np.array(a,float);b=np.array(b,float);d=(b-a)/np.linalg.norm(b-a);o=[tube([a,a*.5+b*.5,b],[r,r*1.02,r*.97],c,12,mat='bark')]
    for p,s in((a,-1),(b,1)):o+=[tube([p,p+d*s*.004],[r*.9]*2,e,14,mat='plain'),tube([p,p+d*s*.0065],[r*.62]*2,'#b9803f',14,mat='plain'),tube([p,p+d*s*.009],[r*.5]*2,e,14,mat='plain'),tube([p,p+d*s*.011],[r*.16]*2,'#9a6430',10,mat='plain')]
    return o
def split(p,rot,L=.6,r=.12):
    v=[(-L/2,0,0),(-L/2,-r,r*.9),(-L/2,-r*.5,r*1.35),(-L/2,r*.5,r*1.35),(-L/2,r,r*.9)];v+=[(L/2,y,z) for _,y,z in v];P=Part(v,[(0,1,2,3,4),(9,8,7,6,5),(0,5,6,1),(1,6,7,2),(2,7,8,3),(3,8,9,4),(4,9,5,0)],'#e0b27a',smooth=False,mat='planks-');
    for i in(1,2,3,4,6,7,8,9):P.c[i]=lin('#6a4e34')
    P.c[0]=P.c[5]=lin('#f0c890');return P.tr(p,rot)
def wood():return logq((-.32,-.1,.09),(.3,-.12,.09),.088)+logq((-.28,.1,.095),(.34,.08,.095),.092,'#6d5138')+[split((.0,-.02,.36),(180,0,8),.58,.105)]
def core():
    o=[]
    for (x,y,z),r in(((0,-.1,.075),3),((0,.085,.075),-4),((0,-.01,.215),7)):o+=[box((.66,.145,.135),'#b5642c',.014,mat='planks-').tr((x,y,z),(0,0,r))]+[box((.012,.125,.115),'#f0a850',.004,mat='planks').tr((x+s*.33*math.cos(math.radians(r)),y+s*.33*math.sin(math.radians(r)),z),(0,0,r)) for s in(-1,1)]
    return o+[ell((.03,.022,.045),'#ffb030',10,8,mat='gem').tr(p) for p in((.12,-.175,.09),(-.18,-.085,.27),(.2,-.08,.25))]+[tube([(-.12,-.19,.0),(-.12,-.19,.15),(-.12,-.09,.3),(-.12,.07,.3),(-.12,.17,.15),(-.12,.17,.0)],[.012]*6,CORD,6,mat='cloth')]
def stone():return [rock(.17,'#a3a5a0',3,.2,(1.15,1,.8),3,mat='stone').tr((-.07,0,.12)),rock(.125,'#8a8d8a',3,.2,(1,1.1,.8),4,mat='stone').tr((.18,.05,.09)),rock(.09,'#b8b5a8',3,.2,(1.1,1,.75),8,mat='stone').tr((.06,-.17,.06))]
def flints():return [flint([(-.09,-.16),(-.12,0),(-.04,.2),(.04,.24),(.1,.06),(.07,-.14)],.05,'#2c313b','#8f9cb0',31).tr((0,-.03,.1),(0,80,20)),flint([(-.06,-.1),(-.07,.05),(.0,.15),(.06,.04),(.05,-.1)],.035,'#3a4252','#9fb0c4',32).tr((.15,.13,.06),(0,96,-60)),flint([(-.03,-.06),(-.04,.03),(.0,.1),(.04,.0),(.02,-.06)],.02,'#2c313b','#8f9cb0',33).tr((-.17,.14,.04),(0,84,50)),rock(.05,'#d8d2c0',2,.2,(1.2,.9,.5),6,mat='stone').tr((.02,-.14,.13))]
def fiber():
    o=[]
    for i in range(26):
        a=U(0,6.28);r=U(.0,.075);y,z=r*math.cos(a),r*math.sin(a)*.9+.09;c=['#c8c070','#a8b058','#dcd28a','#8f9a48'][i%4];s=U(.8,1.2);o.append(tube(cr([(-.34*s,y*2.4+U(-.03,.03),z*1.5-.02),(-.16,y*1.3,z),(0,y*.6,.09+(z-.09)*.6),(.16,y*1.3,z),(.33*s,y*2.4+U(-.03,.03),z*1.5-.02)],3),[.004]+[.0085]*11+[.004],c,5,mat='cloth'))
    return o+[tube([(.0+.008*a-.03,.062*math.cos(a),.09+.055*math.sin(a)) for a in np.linspace(0,25,40)],[.011]*40,'#a87a48',6,mat='cloth')]
def resin():return [ell((.12,.1,.1),'#e07808',10,8,mat='gem').tr((-.03,0,.1)),ell((.075,.07,.075),'#f09a18',9,7,mat='gem').tr((.13,.06,.065)),ell((.05,.05,.045),'#e07f14',8,6,mat='gem').tr((.08,-.12,.04)),plate([(-.2,-.12),(-.24,.05),(-.1,.16),(.1,.17),(.22,.08),(.2,-.12),(.02,-.19)],.012,.02,'#5f4630',None,'bark').tr(rot=(0,90,90)).tr((0,0,.012))]
def skin(c,c2,ed,fur=False,tail=False,stripe=None):
    P=[(0,.34),(.05,.33),(.075,.27),(.15,.25),(.25,.3),(.28,.24),(.19,.16),(.17,0),(.19,-.14),(.29,-.25),(.24,-.3),(.13,-.24),(.05,-.27),(.02,-.3)];P=P+[(-x,y) for x,y in P[::-1]];P=cr([P[-1]]+P,3)[1:]
    q=plate(P,.014,.03,c,ed,'fur' if fur else 'leather');q.v=np.c_[q.v[:,1],q.v[:,2],q.v[:,0]*1.0]
    z=.05+.05*np.cos(q.v[:,0]*6)-.02*np.cos(q.v[:,1]*9);q.v[:,2]+=z
    if stripe:d=np.exp(-(q.v[:,0]/.05)**2)[:,None];q.c=q.c*(1-d*.75)+lin(stripe)*d*.75
    o=[q]
    if fur:
        for i in range(90):
            k=int(U(0,len(P)));p=P[k];h=.05+.05*math.cos(p[0]*6)-.02*math.cos(p[1]*9);a=math.atan2(p[1],p[0]);o.append(leafq((p[0]*.96,p[1]*.96,h),a+U(-.4,.4),U(.05,.085),.014,c,c2,-.1))
        for i in range(150):
            x,y=U(-.17,.17),U(-.25,.26);h=.064+.05*math.cos(x*6)-.02*math.cos(y*9);o.append(leafq((x,y,h),-1.57+U(-.5,.5),U(.05,.08),.012,c if abs(x)>.05 or not stripe else stripe,c2 if abs(x)>.05 or not stripe else c,.18))
    if tail:o.append(tube(cr([(0,-.27,.07),(.02,-.4,.06),(.08,-.5,.04),(.13,-.56,.03)],3),[.03,.035,.045,.05,.052,.05,.045,.034,.02,.006][:10],c,8,mat='fur'))
    return o
def leafq(*a):
    import props;return props.leafq(*a)
def cloth():return [tube([(-.27,0,.11),(.27,0,.11)],[.11,.11],'#e0a82c',18,mat='cloth'),plate([(-.27,-.02),(.27,-.02),(.27,.27),(-.27,.27)],.006,.01,'#e0a82c',None,'cloth',).tr(rot=(0,90,0)).tr((0,-.03,.012),(0,0,90))]+[tube([(s*.272,.055*math.cos(a)*(1-a/22),.11+.09*math.sin(a)*(1-a/22)) for a in np.linspace(0,16,40)],[.006]*40,'#8a6414',5,mat='cloth') for s in(-1,1)]+[tube([(x,.113*math.cos(a),.11+.113*math.sin(a)) for a in np.linspace(0,6.283,21)],[.012]*21,'#26262a',5,mat='cloth') for x in(-.16,.16)]
def bone():return [q for (x,y,z,r,s) in((0,0,.05,25,1.),(.02,.02,.13,-35,.85)) for q in [p.tr((x,y,z),(0,0,r),s) for p in [tube([(-.24,0,0),(-.1,0,.005),(.1,0,.005),(.24,0,0)],[.036,.026,.026,.036],'#ece2c6',10,mat='bone')]+[ell((.045,.04,.04),'#f4ecd4',10,8,mat='bone').tr((x_*.255,y_,0)) for x_ in(-1,1) for y_ in(-.035,.035)]]]
def feather(c,c2,L=.5,w=.06,band=None):
    A=cr([(0,0,.02),(.012,L*.35,.05),(0,L*.75,.045),(-.05,L*1.05,.015)],8);n=len(A);o=[tube([(0,-L*.28,.0)]+A,[.008]+list(np.linspace(.0075,.002,n)),'#efe6cc',6,mat='bone')]
    for s in(-1,1):
        for i in range(2,n):
            k=i/(n-1);p=A[i];l=w*math.sin(math.pi*min(1,.12+k*.93))**.6*(1 if s>0 else .8)+.006;cc=c if not band or int(k*6)%2 else band;v=[p+[0,-.012,.001],p+[s*l,.012+l*.5,-.012],p+[s*l*.96,.034+l*.5,-.01],p+[0,.016,.002]];q=Part(v,[(0,1,2,3)],cc,smooth=False,mat='cloth',jit=.08);q.c[1:3]=lin(c2 if k>.8 or not band else cc);o.append(q)
    return o
def coal():return [rock(.15,'#2c2c33',2,.4,(1.1,1,.85),3,mat='gloss').tr((-.06,0,.11)),rock(.11,'#24242a',2,.4,(1,1,.9),6,mat='gloss').tr((.15,.07,.08)),rock(.085,'#33333b',2,.4,(1,1.1,.9),9,mat='gloss').tr((.05,-.16,.06))]
def ore(c,mt=P_,glow=False,base='#6a6c70'):
    o=[rock(.17,base,3,.25,(1.15,1,.85),3,mat='stone').tr((-.05,0,.12)),rock(.11,base,3,.25,(1,1.1,.85),5,mat='stone').tr((.19,.06,.08))]
    for i in range(10):
        a=i*2.4;e=.15+.12*i;p=np.array([math.cos(a)*math.cos(e)*1.12,math.sin(a)*math.cos(e),math.sin(e)*.85])*.155+[-.05,0,.12];o.append((crystal(.03,.1,c).tr(p-[0,0,.01],(0,math.degrees(1.57-e),math.degrees(a))) if glow else rock(U(.035,.06),c,2,.3,(1.1,1,.9),i,mat=mt).tr(p)))
    return o+[rock(.045,c,2,.3,(1,1,1),30+i,mat=mt if not glow else 'gem').tr((.19+.09*math.cos(i*2.1),.06+.09*math.sin(i*2.1),.11)) for i in range(3)]
def ingot(c,hi,st=None):
    def one():
        v=[(-.2,-.085,0),(.2,-.085,0),(.2,.085,0),(-.2,.085,0),(-.17,-.055,.082),(.17,-.055,.082),(.17,.055,.082),(-.17,.055,.082),(-.16,-.044,.09),(.16,-.044,.09),(.16,.044,.09),(-.16,.044,.09)];P=Part(v,[(3,2,1,0),(8,9,10,11)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)]+[(4+i,4+(i+1)%4,8+(i+1)%4,8+i) for i in range(4)],c,smooth=False,mat=P_,jit=.02);P.c[4:8]=lin(hi)
        return [P,box((.15,.045,.004),c,.001,mat=P_).tr((0,0,.092)),box((.13,.012,.006),hi,.001,mat=P_).tr((0,0,.092))]+([gem((.03,.022,.012)).tr((0,0,.094))] if st else [])
    o=[]
    for x,y,z,r in((0,-.1,0,3),(0,.1,0,-4),(0,0,.093,36)):o+=[q.tr((x,y,z),(0,0,r)) for q in one()]
    return o
def crystals(c=CYAN):return [crystal(.065,.42,c).tr((0,0,.0),(4,-3,10)),crystal(.05,.3,'#4ae0e0').tr((.08,.02,0),(-4,24,0)),crystal(.045,.27,c).tr((-.08,.0,0),(5,-26,30)),crystal(.04,.2,'#4ae0e0').tr((.02,-.08,0),(30,4,0)),crystal(.035,.17,c).tr((-.03,.08,0),(-28,-6,0)),rock(.13,'#5a5f68',2,.3,(1.1,1,.4),3,mat='stone')]
def gear(R,h,c,n=9):
    v=[];
    for i in range(n*4):a=i/(n*4)*6.283;r=R if i%4 in(1,2) else R*.76;v.append((r*math.cos(a),r*math.sin(a)))
    return [plate(v,h,.008,c,None,'polish')]
def scrap():return [q.tr((0,0,.035),(0,90,0)) for q in gear(.15,.025,'#8a939a')]+[lathe([(.03,-.03),(.05,-.03),(.05,.03),(.03,.03)],12,'#4a4f55',cap=False,mat=P_).tr((0,0,.045)),plate([(-.12,-.09),(.1,-.1),(.13,.03),(.04,.1),(-.11,.08)],.01,.008,'#a5583a',None,'rusty').tr(rot=(0,90,30)).tr((.17,.07,.09),(14,-10,0)),cyl(.022,.2,8,'#9aa3aa',mat=P_).tr((-.2,.1,.03),(0,80,-30)),lathe([(.04,0),(.04,.03)],6,'#9aa3aa',smooth=False,mat=P_).tr((-.2,.1,.03),(0,80,-30)),tube(cr([(-.05,-.1,.04),(.05,-.18,.09),(.16,-.13,.05),(.24,-.17,.03)],3),[.011]*10,'#c8703a',6,mat=P_)]
def battery():return [cyl(.09,.27,16,'#4a525a',mat=P_),lathe([(.093,.055),(.096,.06),(.096,.19),(.093,.195)],16,CYAN,cap=False,mat='gem'),ring(.09,.2,.03,GOLD,x=0),ring(.09,.02,.03,GOLD),cyl(.035,.04,10,'#d8dde2',mat=P_).tr((0,0,.27)),box((.02,.01,.07),'#26282c',.002,mat='plain').tr((0,-.099,.125)),box((.05,.01,.02),'#26282c',.002,mat='plain').tr((0,-.099,.125))]
def chain():
    o=[]
    for i in range(5):
        a=np.linspace(0,6.283,17);L=[((.085*np.cos(t)),.05*np.sin(t)) for t in a];o.append(tube([(-.24+.12*i+x,(y if i%2 else 0),(.06 if i%2 else .06+y)) for x,y in L],[.018]*17,'#8a929c' if i%2 else '#737b85',8,mat=P_))
    return [q.tr((0,.0,.02),(0,0,-20)) for q in o]
def icecore():return [crystal(.07,.34,'#6fc4ff').tr((0,0,.05)),crystal(.07,.2,'#6fc4ff').tr((0,0,.09),(180,0,0))]+[crystal(.03,.17,'#4aa8f0').tr((0,0,.17),(0,62,a)) for a in range(0,360,60)]+[rock(.16,'#cfe8f4',3,.25,(1,1,.4),5,mat='ice').tr((0,0,.02))]
def berry(c,c2,g=False):
    P=[(0,0,.07),(.12,.03,.065),(.05,.12,.065),(-.1,.08,.06),(.03,.04,.165),(.0,-.12,.06)];o=[ell(.066,c,14,10,mat='gem' if g else 'gloss').tr(p) for p in P]+[ell(.014,c2,6,5,mat='plain').tr(np.array(p)+[0,-.02,.062]) for p in P]
    o+=[tube(cr([(.02,.03,.2),(-.03,.09,.28),(-.12,.13,.33)],3),[.008]*7,'#5a4330',5,mat='bark')];return o+[leafq((-.05+.03*i,.1,.27),2.2+i*1.1,.17,.045,'#4f8a3a' if not g else '#6fa0a8','#8fc060' if not g else '#e0f0f4',.25-.2*i) for i in range(3)]
def mush(c,sp,g=False):
    o=[]
    for (x,y),h,r,t in(((-.05,0),.23,.14,-6),((.13,.05),.15,.1,14),((.04,-.13),.1,.07,8)):
        q=[lathe([(.032*r/.14*1.3,0),(.024*r/.14*1.3,h*.5),(.03*r/.14*1.3,h)],12,'#efe4cc',mat='skin'),lathe([(r*.25,h),(r*.93,h-.01),(r,h+.01),(r*.9,h+r*.32),(r*.55,h+r*.6),(0,h+r*.7)],18,c,mat='gem' if g else 'gloss'),lathe([(r*.25,h+.004),(r*.9,h-.013)],18,'#d8c8a0',cap=False,mat='skin')]
        for i in range(9):a=i*2.4;e=.35+.13*i;q.append(ell((r*.14,r*.14,r*.05),sp,8,5,mat='plain' if not g else 'gem').tr((r*.9*math.cos(a)*math.cos(e),r*.9*math.sin(a)*math.cos(e),h+r*.7*math.sin(e)+.004),(0,math.degrees(1.57-e)*.8,math.degrees(a))))
        o+=[p.tr((x,y,0),(0,t,0)) for p in q]
    return o+[leafq((U(-.1,.1),U(-.1,.1),.0),i*1.3,.12,.02,'#4f7a3a','#8fb35a',.7) for i in range(6)]
def fowl(c,c2,cooked=False):
    m='gloss' if cooked else 'skin';o=[ell((.17,.12,.105),c,18,12,mat=m).tr((0,0,.12)).noise(.012,8),ell((.1,.1,.09),c2,14,10,mat=m).tr((-.09,0,.15))]
    for s in(-1,1):o+=[ell((.085,.045,.055),c,12,9,mat=m).tr((.12,s*.09,.115),(0,-22,s*-16)),tube([(.18,s*.105,.14),(.25,s*.115,.17)],[.02,.014],c2,9,mat=m),tube([(.245,s*.115,.168),(.31,s*.12,.195)],[.012,.012],'#f4ecd4',8,mat='bone'),ell(.019,'#f4ecd4',8,6,mat='bone').tr((.318,s*.106,.2)),ell(.019,'#f4ecd4',8,6,mat='bone').tr((.316,s*.134,.198)),ell((.075,.028,.045),c2,10,8,mat=m).tr((-.05,s*.118,.13),(0,20,s*12))]
    if cooked:o+=[lathe([(.0,0),(.26,.0),(.3,.02),(.29,.03),(.0,.022)],22,'#8a5f38',mat='planks').tr((.03,0,0))]+[leafq((.2*math.cos(a),.19*math.sin(a),.03),a+.6,.12,.035,'#4f8a3a','#9fd060',.2) for a in np.arange(7)*.9]+[ell(.032,'#d23a3a',9,7,mat='gloss').tr((-.18,-.13,.05)),ell(.032,'#d23a3a',9,7,mat='gloss').tr((-.12,-.18,.05))]+[tube([(-.08+.06*i,-.07,.2),(-.05+.06*i,0,.225),(-.08+.06*i,.07,.2)],[.004,.007,.004],'#6a3414',5) for i in range(4)]
    else:o+=[tube(cr([(-.16,0,.15),(-.24,0,.17),(-.29,0,.12)],3),[.035,.032,.03,.028,.026,.024,.02],c2,9,mat=m)]
    return o
def sausage():return [tube(cr([(-.24+.0,y,.05+z),(-.08,y+.06,.055+z),(.1,y+.05,.055+z),(.23,y-.04,.05+z)],4),[.01,.034,.043,.045]+[.046]*5+[.045,.043,.034,.01],c,12,mat='gloss') for y,z,c in((-.07,0,'#a8402c'),(.05,0,'#96361f'),(-.02,.085,'#b54a32'))]+[tube([(-.26,0,.05),(-.25,.05,.09)],[.007]*2,CORD,5,mat='cloth')]
def pie():
    o=[lathe([(.15,0),(.2,.05),(.215,.06),(.2,.07)],22,'#a8a49c',mat=P_),lathe([(.19,.06),(.0,.075)],22,'#8a2a3a',cap=False,mat='gloss')]+[tube([(.2*math.cos(a),.2*math.sin(a),.075+.012*(i%2)) for i,a in enumerate(np.linspace(0,6.283,33))],[.024]*33,'#e0a050',8,mat='skin')]
    for i in(-2,-1,0,1,2):
        l=math.sqrt(max(.001,.19**2-(i*.068)**2));o+=[box((.032,2*l,.014),'#e8ae60',.004,mat='skin').tr((i*.068,0,.092)),box((2*l,.032,.014),'#dca050',.004,mat='skin').tr((0,i*.068,.1))]
    return o
def jar(c):return [lathe([(.0,0),(.09,.0),(.1,.02),(.1,.17),(.08,.2),(0,.2)],20,c,mat='gem'),lathe([(.08,.2),(.085,.235)],18,'#d8e6e8',mat='ice'),lathe([(.13,.2),(.1,.235),(.09,.26),(0,.27)],20,'#d8d0ba',cap=False,mat='cloth')]+[box((.1,.006,.07),'#f0e6c8',.002,mat='cloth').tr((0,-.101,.1)),ell((.02,.006,.02),'#a8203a',9,7,mat='gloss').tr((0,-.105,.1))]+cord(.212,.088,2,'#a8452f',.007)+[q for i in range(3) for q in [box((.018,.003,.001),'#a8452f',0)]][:0]
def can():return [cyl(.1,.22,20,'#b9c2c8',mat=P_),lathe([(.103,.035),(.105,.04),(.105,.18),(.103,.185)],20,'#b5432f',cap=False,mat='gloss'),ring(.1,.0,.016,'#d8dee2'),ring(.1,.205,.016,'#d8dee2'),box((.09,.01,.055),'#f0e6c8',.002,mat='plain').tr((0,-.102,.11)),ell((.03,.008,.018),'#6a3a1c',9,6,mat='plain').tr((0,-.108,.11)),lathe([(.0,0),(.086,0)],20,'#98a2a8',cap=False,mat=P_).tr((0,0,.222)),tube([(.0,-.02,.226),(.03,-.05,.23),(.0,-.08,.23),(-.03,-.05,.23),(0,-.02,.226)],[.005]*5,'#e8eef2',6,mat=P_)]
def bandage():return [cyl(.1,.15,20,'#f0ead8',mat='cloth').tr((-.03,0,0)),plate([(-.0,.0),(.0+.24,.0),(.24,.15),(.0,.15)],.004,.004,'#f0ead8',None,'cloth',1).tr((0,-.1,0)).tr(rot=(0,0,0))]+[tube([(-.03+(.02+.0055*a)*math.cos(a),(.02+.0055*a)*math.sin(a),.153) for a in np.linspace(0,14,50)],[.0035]*50,'#b0a688',4,mat='cloth'),box((.022,.006,.075),'#c8322c',.002,mat='plain').tr((-.03,-.101,.075)),box((.075,.006,.022),'#c8322c',.002,mat='plain').tr((-.03,-.101,.075))]
def bomb():return [ell(.125,'#4a535c',18,13,mat=P_).tr((0,0,.125)),lathe([(.127,.1),(.132,.108),(.132,.142),(.127,.15)],18,CYAN,cap=False,mat='gem'),cyl(.04,.05,12,GOLD,mat=P_).tr((0,0,.235)),tube(cr([(0,0,.28),(.03,0,.33),(.09,.02,.35)],3),[.008]*7,CORD,6,mat='cloth'),ell(.022,'#ffb040',8,6,mat='gem').tr((.095,.02,.352))]+[ell(.014,'#c8d2dc',7,5,mat=P_).tr((.115*math.cos(a),.115*math.sin(a),.19)) for a in np.arange(8)*.785]
def scroll():return [tube([(-.24,0,.07),(.24,0,.07)],[.062]*2,'#ead9a8',18,mat='cloth'),plate([(-.2,-.16),(.2,-.16),(.2,.0),(-.2,.0)],.003,.004,'#f2e4b8',None,'cloth',).tr(rot=(0,90,0)).tr((0,-.06,.012),(0,0,90))]+[tube([(x-.012*s,0,.07),(x+.03*s,0,.07)],[.03,.036],'#8a5a30',10,mat='planks') for x,s in((-.25,-1),(.25,1))]+[lathe([(.064,-.02),(.066,.02)],18,'#b53a2e',cap=False,mat='cloth').tr((.03,0,.07),(0,90,0)),ell((.032,.014,.032),'#c8322c',12,8,mat='gloss').tr((.03,-.066,.08))]
def cape(c,c2,clasp,m='fur'):
    v=[];f=[];n=22;K=9
    for j in range(K):
        t=j/(K-1);w=.13+.17*t**.8;d=.06+.07*t
        for i in range(n):a=-.55+(i/(n-1))*(math.pi*2-.0+1.1-2.2)+.55;a=i/(n-1)*(6.283-1.5)+.75-1.571;fold_=1+.09*t*math.sin(a*9);v.append((w*math.cos(a)*fold_,d*math.sin(a)*fold_*1.2,.44-.44*t))
    f=[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(K-1) for i in range(n-1)];P=Part(v,f,c,mat=m);P.grad(c2,.15,.0);o=[P]
    if m=='fur':
        for i in range(150):a=U(0,6.28);r=U(.09,.15);o.append(leafq((r*math.cos(a)*1.1,r*.62*math.sin(a),.44+U(-.03,.03)),a,U(.07,.11),.02,'#8c8f96','#d8dade',U(-.3,.4)))
        for i in range(70):
            a=U(0,6.28-1.5)+.75-1.57;o.append(leafq((.29*math.cos(a),.15*math.sin(a),.03),a,U(.05,.09),.018,c,c2,-1.1))
    else:o+=[tube([(.13*math.cos(a),.075*math.sin(a),.445) for a in np.linspace(-.8,3.94,20)],[.018]*20,'#e6eaee',7,mat='cloth')]+[tube([(.16*math.cos(a),.1*math.sin(a),.36),(.21*math.cos(a+.1),.13*math.sin(a+.1),.2),(.28*math.cos(a),.15*math.sin(a),.02)],[.003]*3,'#ffffff',4,mat='cloth') for a in np.linspace(-.5,3.6,9)]
    return o+[lathe([(0,-.01),(.034,-.01),(.028,.012),(0,.018)],14,clasp,mat=P_).tr((0,-.13,.4),(90,0,0)),tube([(-.1,-.09,.43),(0,-.125,.4),(.1,-.09,.43)],[.007]*3,clasp,6,mat=P_)]
def plumehat():
    o=[lathe([(.15,.0),(.158,.01),(.158,.055),(.15,.065)],22,'#7a4a2c',cap=False,mat='leather'),lathe([(.16,.022),(.163,.032),(.16,.042)],22,'#e0c27a',cap=False,mat='cloth')]
    for i,a in enumerate((-46,-23,0,23,46)):o+=[q.tr((0,0,0),(90,0,0)).tr((0,-.0,.12),(0,a,0)).tr((.1*math.sin(math.radians(a)),-.12+.02*abs(i-2),.0)) for q in feather('#5a4030','#2a1f1a',.3+.05*(2-abs(i-2)),.05,'#e6dcc4')]
    return o+[gem((.022,.012,.03),'#ff7a3a').tr((0,-.165,.032))]
def lantern():return [box((.15,.15,.03),'#5a636d',.008,mat=P_).tr((0,0,.1)),ell((.05,.05,.075),'#c8f060',12,9,mat='gem').tr((0,0,.21)),lathe([(.095,0),(.06,.04),(.025,.06),(.02,.08)],10,'#5a636d',mat=P_).tr((0,0,.32)),tube([(-.03,0,.4),(-.03,0,.44),(.03,0,.44),(.03,0,.4)],[.007]*4,'#8c98a6',6,mat=P_),lathe([(.062,.115),(.064,.12),(.064,.31),(.062,.32)],12,'#cfe8d8',cap=False,mat='ice').tr((0,0,0),(0,0,0),(.6,.6,1))]+[box((.014,.014,.21),'#8c98a6',.003,mat=P_).tr((x*.065,y*.065,.215)) for x in(-1,1) for y in(-1,1)]+[cyl(.02,.2,10,LEA,mat='leather').tr((0,0,-.1))]
def torch():return [pole(-.14,.42,.022,'#6a4a30')]+wrap(-.1,.05,.0245)+[tube([(.04*math.cos(a),.04*math.sin(a),.34+.007*a) for a in np.linspace(0,18.8,40)],[.016]*40,'#4a3a2c',6,mat='cloth'),ell((.05,.05,.07),'#2a211b',10,8,mat='cloth').tr((0,0,.44))]+[tube(cr([(x*.3,y*.3,.44),(x,y,.44+h*.45),(x*.35,y*.35,.44+h)],4),[r*.6,r*.95,r,r*.95,r*.8,r*.6,r*.4,r*.2,.003],c,8,mat='gem') for x,y,h,r,c in((0,0,.32,.055,'#ffd860'),(.035,.02,.25,.045,'#ff9a2a'),(-.035,-.015,.23,.045,'#ff7a1a'),(.0,-.04,.2,.04,'#ffb030'),(-.01,.045,.2,.04,'#ff7a1a'))]
def hammer():return [pole(-.18,.46,.02)]+wrap(-.15,.05,.0225)+[box((.085,.13,.095),'#7f8a94',.014,mat=P_).tr((0,-.055,.45)),box((.095,.03,.105),'#aab4be',.012,mat=P_).tr((0,-.13,.45)),plate([(0,.41),(.05,.42),(.14,.47),(.15,.49),(.05,.485),(0,.49)],.02,.006,'#7f8a94','#d8dee4')]+[ring(.024,.38,.02,'#5a636d')]
def rod():return [tube([(0,0,-.3),(0,.01,.5),(0,.05,1.2),(0,.14,1.75)],[.02,.015,.01,.005],'#b98a50',8,mat='bark')]+wrap(-.28,-.02,.022)+[lathe([(.02,0),(.06,.004),(.06,.012),(.035,.016),(.035,.044),(.06,.048),(.06,.056),(.02,.06)],16,BRZ,mat=P_).tr((-.03,-.07,.05),(0,90,0)),tube([(.03,-.07,.05),(.06,-.07,.05),(.06,-.07,.0)],[.006]*3,'#8c98a6',6,mat=P_)]+[ring(.016-.003*i,.4+.45*i,.02,BRZ,y=.012*(i+1)**1.8*.4) for i in range(3)]+[tube([(0,.14,1.75),(0,.42,1.2),(0,.44,.85)],[.0028]*3,'#f4eedc',4,mat='cloth'),ell((.026,.026,.034),'#d23a2e',10,8,mat='gloss').tr((0,.44,.82)),ell((.0255,.0255,.02),'#f4eedc',10,6,mat='gloss').tr((0,.44,.84))]
def club():return [tube(cr([(0,0,-.18),(.004,0,.1),(-.004,0,.4),(0,0,.62),(0,0,.76),(0,0,.81)],3),list(np.interp(np.linspace(0,1,16),[0,.3,.65,.88,1],[.022,.024,.046,.066,.03])),'#7d5a3a',11,mat='bark')]+wrap(-.16,.04,.0255)+[ell((.022,.02,.026),'#5a4028',8,6,mat='bark').tr((.055*math.cos(a),.055*math.sin(a),z)) for a,z in((.4,.55),(2.6,.66),(4.3,.6),(5.6,.72),(1.6,.72))]+cord(.48,.05,3)
def flame(s=1.,seed=1):
    q=np.random.default_rng(seed);o=[]
    for i,(n,r0,h,w,c) in enumerate(((5,.13,.46,.085,'#ff5a12'),(5,.075,.62,.07,'#ff8f22'),(3,.03,.5,.05,'#ffd060'))):
        for j in range(n):
            a=j/n*6.283+i*.7+q.uniform(-.3,.3);x,y=r0*math.cos(a),r0*math.sin(a);H_=h*q.uniform(.75,1.2);t=q.uniform(-.09,.09);u=q.uniform(-.09,.09);P=cr([(x,y,0),(x*1.15+t,y*1.15+u,H_*.35),(x*.75-t*.8,y*.75-u*.8,H_*.7),(x*.45+t*1.3,y*.45+u*1.3,H_)],4);k=np.linspace(0,1,len(P));R_=w*np.clip(np.sin(math.pi*np.clip(k*.86+.14,0,1))**.8,.03,1)*(1-.25*k);p=tube([np.array(z)*s for z in P],list(R_*s),c,7,glow=True);p.c=np.clip(p.c*.62*(.75+.5*(1-np.repeat(k,7)[:len(p.c)][:,None])),0,1);o.append(p)
    return [p.tr((0,0,.06*s)) for p in o]
# ---------- оборона ----------
POST='#5a4330';WD=['#7a5c3e','#6d5137','#866747','#735539']
def gate():return [q for x in(-1,1) for q in [lathe([(.13,-1.4),(.13,2.35),(.06,2.6),(.0,2.75)],9,'#6b4f35',mat='bark').tr((x*.92,0,0)),ring(.135,1.95,.07,'#4b4038','metal',12,x*.92),ring(.135,.25,.07,'#4b4038','metal',12,x*.92)]]+[tube([(-1.02,0,2.28),(1.02,0,2.28)],[.075,.075],POST,9,mat='bark')]
def gatedoor():
    # петля в нуле, полотно уходит в +x на 1.6 м
    o=[lathe([(.085,0),(.085,1.75),(.06,1.95),(0,2.12+.06*(i%2))],8,WD[i%4],mat='bark').tr((.12+.195*i,U(-.02,.02),.06),(0,0,i*33)) for i in range(8)];return o+[box((1.5,.07,.13),POST,.02,mat='planks-').tr((.8,-.11,z)) for z in(.45,1.55)]+[box((1.75,.06,.12),POST,.02,mat='planks-').tr((.8,-.11,1.),(0,38,0))]+[box((.5,.025,.07),'#5a636d',.006,mat='metal').tr((.25,-.16,z)) for z in(.45,1.55)]+[ell(.022,'#8c98a6',7,5,mat='metal').tr((.08+.13*i,-.175,z)) for i in range(4) for z in(.45,1.55)]+[tube([(1.36+.06*math.cos(a),-.17,1.06+.06*math.sin(a)) for a in np.linspace(0,6.283,13)],[.014]*13,'#5a636d',6,mat='metal')]
def snare():
    A=cr([(-.24,0,-.1),(-.23,0,.35),(-.14,.0,.72),(.05,0,.84),(.2,0,.7)],4)
    o=[tube(A,list(np.linspace(.024,.009,len(A))),'#8a6640',8,mat='bark'),tube([(.2,0,.7),(.21,0,.45),(.2,0,.3)],[.006]*3,CORD,5,mat='cloth'),tube([(.2+.0*a,.12*math.sin(a),.18-.12*math.cos(a-3.14)) for a in np.linspace(0,6.283,21)],[.007]*21,CORD,5,mat='cloth')]
    return o+[lathe([(.016,-.1),(.014,.24),(.0,.27)],7,'#6b4f35',mat='bark').tr((.2,s*.17,0)) for s in(-1,1)]+[tube([(.2,-.17,.2),(.2,.17,.2)],[.01]*2,'#8a6640',6,mat='bark')]+[leafq((U(-.1,.35),U(-.25,.25),.0),U(0,6),.2,.02,'#5f7a3a','#9ab35a',.8) for i in range(16)]
def trap(shut):
    o=[lathe([(.0,.02),(.3,.02),(.3,.04),(0,.04)],18,'#4a4038',mat='rusty',cap=False).tr(sc=(.16,1,1)),lathe([(.0,.05),(.09,.05),(.085,.062),(0,.066)],14,'#6a7078',mat='metal'),tube(cr([(.0,.3,.03),(.15,.5,.02),(.05,.7,.02),(.2,.85,.02)],4),[.014]*13,'#5a5f66',6,mat='metal'),cyl(.018,.3,7,'#6b4f35',mat='bark').tr((.2,.85,-.1))]
    for s in(-1,1):
        T=np.linspace(0,math.pi,17);h=78 if shut else 10
        q=[tube([(s*.3*math.sin(a),.3*math.cos(a),0) for a in T],[.017]*17,'#7a828c',7,mat='metal')]+[cone(.017,.085,'#aab2bc',5,smooth=False,mat='metal').tr((s*.3*math.sin(a),.3*math.cos(a),0),(0,(-60 if not shut else -80)*s+0,0)) for a in np.linspace(.25,math.pi-.25,9)]
        o+=[p.tr((0,0,.045),(0,-s*h,0)) for p in q]
    return o+[box((.05,.05,.05),'#5a5f66',.01,mat='metal').tr((0,s*.31,.04)) for s in(-1,1)]
def logtrap():
    o=[lathe([(0,.012),(.72,.012),(.92,.03),(1.02,.0)],22,'#2a211a',cap=False,mat='bark')]+[rock(U(.08,.15),'#5a4a38',2,.3,(1.2,1,.5),i,mat='mossy').tr((1.*math.cos(i*.449),1.*math.sin(i*.449),.0)) for i in range(14)]
    for i in range(13):a=i*2.4;r=.2*math.sqrt(i);o.append(lathe([(.045,-.3),(.038,.3),(.0,.52+U(0,.1))],7,['#c9a878','#b98f5f','#a87f50'][i%3],mat='bark').tr((r*math.cos(a),r*math.sin(a),0),(U(-9,9),U(-9,9),0)))
    for i in range(9):a=U(0,3.14);x,y=U(-.4,.4),U(-.4,.4);o.append(tube([(x-.85*math.cos(a),y-.85*math.sin(a),.09),(x,y,.12),(x+.85*math.cos(a),y+.85*math.sin(a),.07)],[.014,.016,.007],'#5a4430',5,mat='bark'))
    return o+[leafq((U(-.8,.8),U(-.8,.8),.11+U(0,.05)),U(0,6),.2,.07,['#6f8a3f','#8a7a35','#a8783a'][i%3],'#b5a050',U(-.1,.3)) for i in range(46)]
def alarm():
    o=[q for x in(-1,1) for q in [lathe([(.04,-.4),(.035,.75),(.0,.85)],8,'#6b4f35',mat='bark').tr((x*.95,0,0),(0,x*5,0))]+[p.tr((x*.98,0,0)) for p in cord(.62,.045,4)]]
    L=cr([(-.98,0,.65),(-.5,0,.53),(0,0,.49),(.5,0,.53),(.98,0,.65)],6);o.append(tube(L,[.007]*len(L),CORD,5,mat='cloth'))
    for i,p in enumerate(L[2:-2:2]):
        o.append(tube([p,p-[0,0,.06]],[.004]*2,CORD,4,mat='cloth'));o+=([tube([p-[0,0,.05],p-[0,0,.2]],[.016,.012],'#ece2c6',7,mat='bone'),ell(.02,'#ece2c6',7,5,mat='bone').tr(p-[0,.012,.205])] if i%3 else [lathe([(.035,-.17),(.03,-.1),(.012,-.06)],10,'#a5583a',cap=False,mat='rusty').tr(p)])
    return o
IT2=dict(i_wood=wood,i_core=core,i_stone=stone,i_flint=flints,i_fiber=fiber,i_resin=resin,i_hide=lambda:skin('#a8713f','#d8a870','#e0b888'),i_pelt=lambda:skin('#8a8f98','#d0d4da','#5a5f68',True,True,'#3f444c'),i_fur=lambda:skin('#eef2f6','#ffffff','#b8c8d4',True,False,'#b0c4d4'),i_cloth=cloth,
 i_bone=bone,i_feather=lambda:[q for a,x,c in((24,-.07,'#8f9aa8'),(-20,.09,'#e4e6e8')) for q in [p.tr((x,-.05,.0),(0,0,a)) for p in feather(c,'#3f4854',.44,.055)]],i_plume=lambda:feather('#5a4030','#2a1f1a',.62,.085,'#ece2ca'),i_berry=lambda:berry('#d8243c','#4a1420'),i_frostberry=lambda:berry('#2f8fe8','#e8f6ff',True),i_mushroom=lambda:mush('#c8402a','#f8f0e0'),i_mushroom_blue=lambda:mush('#1f78e8','#c8f0ff',True),
 i_coal=coal,i_copper_ore=lambda:ore('#e07a3c'),i_tin_ore=lambda:ore('#e8ecf2',base='#55585f'),i_iron_ore=lambda:ore('#b5452a','gloss',base='#5a5048'),i_star_ore=lambda:ore('#4aa8ff',glow=True,base='#4a5068'),
 i_copper=lambda:ingot('#b04a1c','#ff9a62'),i_tin=lambda:ingot('#a9b2bd','#eef3f8'),i_bronze=lambda:ingot('#b07418','#ffcf70'),i_iron=lambda:ingot('#4a5563','#a8b4c2'),i_star=lambda:ingot('#5f9ad8','#c8e8ff',True),i_crystal=crystals,i_scrap=scrap,i_battery=battery,i_chain=chain,i_icecore=icecore,
 i_gland=lambda:[ell((.13,.1,.09),'#7fae3a',14,10,mat='gloss').tr((0,0,.09)).noise(.02,9),ell((.07,.065,.075),'#c9f050',12,9,mat='gem').tr((.1,.02,.13)),tube(cr([(-.1,0,.1),(-.2,.03,.15),(-.24,.1,.08)],3),[.022,.02,.018,.016,.013,.01,.006],'#5f8a30',7,mat='skin')]+[ell(.018,'#5f8a30',7,5,mat='gloss').tr((.1*math.cos(i*2.1)-.03,.08*math.sin(i*2.1),.14)) for i in range(5)],
 i_glow=lambda:[ell((.105,.105,.115),'#a8e040',16,11,mat='gem').tr((0,0,.14))]+[leafq((.05*math.cos(a),.05*math.sin(a),.03),a,.2,.05,'#3f5a38','#7f9a58',.55) for a in np.arange(7)*.9]+[ell(.018,'#f4ffd0',7,5,mat='gem').tr((.17*math.cos(a),.17*math.sin(a),.2+.05*math.sin(3*a))) for a in(0.4,2.2,4.1)],
 i_fowl=lambda:fowl('#e8b8a0','#f0cbb4'),i_fowl_c=lambda:fowl('#b5642a','#c97a38',True),i_sausage=sausage,i_pie=pie,i_jam=lambda:jar('#c8203c'),i_can=can,i_bandage=bandage,i_bomb=bomb,i_scroll=scroll,
 t_cape=lambda:cape('#6a6f78','#3f444c','#d8dee6'),t_silk=lambda:cape('#c8d2dc','#eef4f8','#b8c8d8','cloth'),t_plume=plumehat,
 w_club=club,w_pick_horn=lambda:pick('horn'),w_hammer=hammer,w_torch=torch,w_lantern=lantern,w_rod=rod,w_sword_bone=lambda:sword('bone'),w_mace_stone=maul,w_mace_bronze=lambda:mace('bronze'),w_mace_iron=lambda:mace('iron'),
 w_bow_wood=lambda:bow('wood'),w_bow_core=lambda:bow('core','#6a4028'),w_bow_star=lambda:bow('star',STR),u_long=lambda:bow('long','#3f2f26'),u_fang=fang,u_moon=moon,u_butcher=butcher,u_thorn=thorn,
 w_arrow_long=lambda:arrow('long'),w_arrow_wood=lambda:arrow('wood'),i_arrow_fly=lambda:[q.tr((0,.4,0),(90,0,0)) for q in arrow1('iron',.8)],
 fx_fire=flame,b_gate=gate,b_gatedoor=gatedoor,b_snare=snare,b_trap=lambda:trap(False),b_trap2=lambda:trap(True),b_logtrap=logtrap,b_alarm=alarm)
for m_ in('stone','flint','bronze','iron','star'):
    IT2['w_axe_'+m_]=(lambda m:lambda:axe(m,{'stone':1.,'flint':.95,'bronze':1.,'iron':1.05,'star':1.05}[m]))(m_)
    if m_!='flint':IT2['w_gax_'+m_]=(lambda m:lambda:gaxe(m))(m_)
    if m_!='stone':IT2['w_dual_'+m_]=(lambda m:lambda:hatchet(m))(m_);IT2['w_arrow_'+m_]=(lambda m:lambda:arrow(m))(m_);IT2['w_dag_'+m_]=(lambda m:lambda:dagger(m))(m_)
    if m_ in('bronze','iron','star'):
        for k_,f_ in(('w_gsw_',gsw),('w_pick_',pick),('w_sword_',sword),('w_xbow_',xbow)):IT2[k_+m_]=(lambda f,m:lambda:f(m))(f_,m_)
    if m_ in('flint','bronze','iron'):IT2['w_spear_'+m_]=(lambda m:lambda:spear(m))(m_);IT2['w_jav_'+m_]=(lambda m:lambda:jav(m))(m_)
    if m_ in('flint','iron'):IT2['w_tkn_'+m_]=(lambda m:lambda:tkn(m))(m_)
for m_ in('wood','bronze','iron'):IT2['w_shield_'+m_]=(lambda m:lambda:shield(m))(m_)
