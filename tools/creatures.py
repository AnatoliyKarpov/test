from rig import *
def H_(B,k=1.):return at(B,'head',(0,-.015*k,.02*k))
def ring(n,f):return [f(i/n*6.2832,i) for i in range(n)]
def flat(L):
    o=[]
    for x in L:o+=x if isinstance(x,list) else [x]
    return o
def torso(B,prof,c,bone='chest',sc=(1,.72,1),o=(0,0,0),seg=16,mat=None,nz=0,cap=False,base='spine'):
    p=lathe(prof,seg,c,cap=cap,bone=bone,mat=mat).tr(at(B,base,o,0),sc=sc);return p.noise(nz,9) if nz else p
def scales(cy,rx,ry,z0,z1,rows,n,w,h,c,bone,mat='metal',taper=lambda z:1.,skip=None,tilt=10):
    """чешуя/ламелляр: ряды пластин вокруг тела"""
    o=[]
    for r in range(rows):
        z=z0+(z1-z0)*r/max(1,rows-1)
        for i in range(n):
            a=(i+.5*(r%2))/n*6.2832;t=taper(z)
            if skip and skip(a,z):continue
            p=Part([(-w/2,0,h/2),(w/2,0,h/2),(w/2,0,-h*.25),(0,-.004,-h/2),(-w/2,0,-h*.25),(0,-.012,h*.1)],[(0,5,1),(1,5,2),(2,5,3),(3,5,4),(4,5,0)],c,bone=bone,mat=mat,smooth=False,jit=.14).tr((0,0,0),(-tilt,0,0)).tr((rx*t*math.sin(a),cy-ry*t*math.cos(a),z),(0,0,D(a)));o.append(p)
    return o
def strap(pts,c='#3b2a1e',w=.018,bone='chest',mat='leather'):return tube(pts,[w]*len(pts),c,5,bone=bone,mat=mat)
def rivets(pts,bone,c='#b98a3a',r=.009):return [ell(r,c,6,4,bone=bone,mat='metal').tr(p) for p in pts]
def cloth_skin(R,parts,name,body,lift=0.):
    """одежда берёт веса с тела, поэтому гнётся вместе с ним"""
    t=cKDTree(body.v)
    for p in parts:
        if hasattr(p,'w') or p.bone=='rigid':continue
        if getattr(p,'soft',False):
            d,i=t.query(p.v,k=4);w=1/(d+.02)**2;w/=w.sum(1)[:,None];p.w=[]
            for a,b in zip(i,w):
                q={}
                for j,x in zip(a,b):
                    for bn,y in body.w[j].items():
                        if bn[:3] in('arm','han','fin','cla'):bn='chest'
                        q[bn]=q.get(bn,0)+x*y
                p.w.append(q)
    return R.skin(parts,name)
def soft(p):p.soft=True;return p
def fin(name,R):
    export(name,True);P=os.path.join(OUT,'..','data','anims.json');J=json.load(open(P)) if os.path.exists(P) else {};J[name]={k[1]:round(v,3) for k,v in SPEED.items()};SPEED.clear();json.dump(J,open(P,'w'),sort_keys=True)
def limbguard(B,s,u,l0,l1,r0,r1,c,mat,seg=11,flare=0):return lathe([(r0*1.0,0),(r0,.02),((r0+r1)/2*1.02,.5),(r1,.96),(r1*(1.12+flare),1)],seg,c,cap=False,bone=u,mat=mat).tr(sc=(1,1,1)) if 0 else limb(at(B,u,t=l0),at(B,u,t=l1),r0,r1,c,seg,bone=u,mat=mat)
def cutf(p,pred):
    p.f=[f for f in p.f if not pred(p.v[list(f)].mean(0))];return p
def player():
    reset();B=hbones();R=Rig(B);c=dict(skin='#cf9b7c',top='#d6cfba',pants='#5b4c3d',boots='#4a3526',sleeve='#d6cfba')
    body=fuse(hbody(B,1.8,c,1.0,1.0),.0135,.34,2);H=H_(B)
    ex=face_eyes(B,1.)+[ell((.022,.012,.007),'#a8695a',8,5,bone='jaw',mat='skin').tr(H+[0,-.105,-.052])]
    # пояс, сумка, ремешки, обмотки
    ex+=[torso(B,[(.168,-.03),(.176,-.012),(.176,.014),(.168,.03)],'#4a3323','hips',(1,.76,1),(0,.004,-.05),20,'leather'),box((.05,.022,.052),'#b98a3a',.008,bone='hips').tr(at(B,'hips',(0,-.136,-.012),.6)),ell((.05,.036,.055),'#6d4a2f',9,7,bone='hips').tr(at(B,'hips',(.145,-.02,-.075),.6)),ell((.036,.03,.042),'#7b5a3c',9,7,bone='hips').tr(at(B,'hips',(-.13,.065,-.07),.6))]
    for s,x in(('L',1),('R',-1)):
        ex+=[limb(at(B,'legL.'+s,t=.18+.13*i),at(B,'legL.'+s,t=.24+.13*i),.0665-.0052*i,.063-.0052*i,['#6b5744','#5f4c3b'][i%2],10,bone='legL.'+s,mat='cloth') for i in range(4)];ex+=[limb(at(B,'armL.'+s,t=.62+.12*i),at(B,'armL.'+s,t=.68+.12*i),.043-.003*i,.041-.003*i,'#6d4a2f',9,bone='armL.'+s,mat='leather') for i in range(3)]
        ex+=[torso(B,[(.057,-.012),(.064,.0),(.057,.012)],'#3d2c20','foot.'+s,(1,1,1),(0,0,0),10,'leather',base='foot.'+s)]
    ob=R.skin([body]+ex,'body')
    q=np.random.default_rng(4)
    # волосы прядями и борода
    hp=[];hn=[];hf=[]
    for i in range(330):
        a=q.uniform(0,6.28);e=q.uniform(-.25,1.45);d=np.array([math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)])
        if d[1]<-.42 and d[2]<.62:continue
        hp.append(H+[0,.02,.048]+d*[.1,.12,.122]);hn.append(d);hf.append([d[0]*.2,.5+.3*d[1],-.8-.3*max(0,-d[2])])
    hair=[ell((.1,.12,.12),'#4a2f1c',14,10,bone='head',mat='fur').tr(H+[0,.024,.05]),tufts(hp,hn,hf,.07,.02,'#4a2f1c','#6e4a2b','head',q,jit=.14,curl=.12)]
    bp=[];bn=[];bf=[]
    for i in range(120):
        a=q.uniform(-1.25,1.25);z=q.uniform(-.115,-.045);d=np.array([math.sin(a),-math.cos(a),-.35]);
        if abs(a)<.33 and z>-.066:continue
        bp.append(H+[.072*math.sin(a),-.02-.082*math.cos(a),z]);bn.append(d);bf.append([.1*d[0],-.25,-1])
    hair+=[tufts(bp,bn,bf,.06,.015,'#4a2f1c','#83582f','jaw',q,jit=.2,curl=.2)]+[tube([H+[x*.014,-.098,.047],H+[x*.036,-.1,.055],H+[x*.057,-.082,.047]],[.007,.008,.004],'#4a2f1c',5,bone='head',mat='fur') for x in(-1,1)]
    R.skin(hair,'hair')
    # туника со складками, цвет игрока
    def folds(p,n,a,z0,z1):
        for i,v in enumerate(p.v):
            t=np.clip((z0-v[2])/(z0-z1),0,1);an=math.atan2(v[1],v[0]);p.v[i,:2]*=1+a*t*math.sin(an*n)+a*.4*t*math.sin(an*n*2.3+1)
        return p
    zz=at(B,'hips',t=0)[2];sk=folds(lathe([(.216,-.335),(.21,-.33),(.2,-.22),(.192,-.1),(.176,-.01),(.17,.05)],40,'#ffffff',cap=False,bone='hips',jit=.03,mat='cloth').tr((0,.004,zz),sc=(1,.8,1)),9,.055,zz,zz-.33);ch=lathe([(.168,-.02),(.19,.09),(.21,.2),(.212,.27),(.17,.335),(.1,.36),(.082,.375)],28,'#ffffff',cap=False,bone='chest',jit=.03,mat='cloth').tr(at(B,'spine',(0,0,-.03),0),sc=(1,.76,1))
    tr=[lathe([(.218,-.338),(.2195,-.315)],40,'#c9a24e',cap=False,bone='hips',mat='cloth').tr((0,.004,zz),sc=(1,.8,1))];folds(tr[0],9,.055,zz,zz-.33);tr+=[strap([at(B,'chest',(-.135,-.085,.11)),at(B,'chest',(-.03,-.155,.0)),at(B,'spine',(.09,-.135,-.03)),at(B,'hips',(.15,-.05,.03),.9)],'#4a3323',.014)]
    for s,x in(('L',1),('R',-1)):tr.append(lathe([(.078,0),(.075,.06),(.088,.1)],12,'#ffffff',cap=False,bone='armU.'+s,mat='cloth',jit=.03).tr(at(B,'armU.'+s,(0,0,-.085),0)))
    cloth_skin(R,[soft(sk),soft(ch),soft(tr[0])]+[t for t in tr[1:]],'tunic',body)
    zs=at(B,'spine',t=0)[2];zc=at(B,'chest',t=1)[2]
    def each(f):return flat([f(s,x) for s,x in(('L',1),('R',-1))])
    # ---- шлемы ----
    hc=H+np.array([0,.012,.03])
    fc=lathe([(.128,-.11),(.137,-.03),(.13,.06),(.09,.125),(.02,.15)],14,'#6b4a30',cap=False,bone='head',mat='leather').tr(hc,sc=(1,1.08,1));cutf(fc,lambda v:v[1]<hc[1]-.05 and v[2]<hc[2]+.045);qp=np.random.default_rng(9);A=[(qp.uniform(-2.2,2.2),qp.uniform(-.1,.1)) for _ in range(150)]
    h1=[fc,tufts([hc+[.136*math.sin(a),.146*math.cos(a),z-.02] for a,z in A],[[math.sin(a),math.cos(a),.2] for a,z in A],[[.2*math.sin(a),.3*math.cos(a),-1] for a,z in A],.07,.02,'#7a5a3c','#b08a5c','head',qp),tufts([hc+[.12*math.sin(a),-.125*math.cos(a),.045+.01*math.sin(5*a)] for a in np.linspace(-1.3,1.3,34)],[[math.sin(a),-math.cos(a),.3] for a in np.linspace(-1.3,1.3,34)],[[.3*math.sin(a),-.2,.9] for a in np.linspace(-1.3,1.3,34)],.05,.018,'#8c6a46','#c49d6c','head',qp)]+[cone(.02,.07,'#7a5a3c',5,bone='head',mat='fur').tr(hc+[x*.09,.02,.11],(8,x*24,0)) for x in(-1,1)]
    dome=lambda c,r=.132:[lathe([(r,-.02),(r*1.01,.03),(r*.9,.085),(r*.62,.127),(r*.3,.147),(.0,.153)],18,c,cap=False,bone='head',mat='metal').tr(hc,sc=(1,1.12,1)),lathe([(r*1.02,-.032),(r*1.07,-.018),(r*1.07,.006),(r*1.02,.018)],18,c,cap=False,bone='head',mat='metal').tr(hc,sc=(1,1.12,1))]
    band=lambda c,ax:tube([hc+np.array([(0,-.15+.0,.0),(0,-.128,.075),(0,-.06,.142),(0,.04,.153),(0,.12,.09),(0,.15,.0)][i] if ax else [(-.138,0,0),(-.115,0,.08),(-.05,0,.142),(.05,0,.142),(.115,0,.08),(.138,0,0)][i]) for i in range(6)],[.014]*6,c,5,bone='head',mat='metal')
    h2=dome('#b0823a')+[band('#8a5b2a',1),band('#8a5b2a',0),box((.026,.012,.12),'#8a5b2a',.005,bone='head',mat='metal').tr(hc+[0,-.15,-.055])]+flat([[Part([(x*.128,-.07,-.02),(x*.128,.05,-.02),(x*.112,.03,-.13),(x*.08,-.075,-.145),(x*.092,-.1,-.05)],[(0,1,2,3,4)],'#b0823a',bone='head',mat='metal',smooth=False).tr(hc),tube([hc+[x*.13,.0,.04],hc+[x*.2,-.01,.06],hc+[x*.235,-.03,.13],hc+[x*.225,-.05,.2]],[.026,.024,.015,.003],'#e0d6bd',8,bone='head',mat='bone'),lathe([(.03,0),(.034,.012),(.028,.024)],9,'#8a5b2a',bone='head',mat='metal').tr(hc+[x*.12,0,.035],(0,x*72,0))] for x in(-1,1)])+rivets([hc+[.143*math.sin(a),-.158*math.cos(a),-.006] for a in np.linspace(0,6.1,15)],'head','#d8ab5c')
    h3=dome('#79838c',.134)+[band('#565f67',1),band('#565f67',0)]+flat([[tube([hc+[x*.012,-.152,-.012],hc+[x*.05,-.156,-.002],hc+[x*.082,-.135,-.022],hc+[x*.075,-.143,-.058],hc+[x*.035,-.158,-.062],hc+[x*.012,-.16,-.038]],[.0085]*6,'#565f67',5,bone='head',mat='metal')] for x in(-1,1)])+[box((.024,.012,.1),'#565f67',.004,bone='head',mat='metal').tr(hc+[0,-.16,-.052])]+scales(hc[1],.135,.15,hc[2]-.16,hc[2]-.045,5,26,.036,.034,'#69737b','head',taper=lambda z:1.,skip=lambda a,z:abs((a+3.1416)%6.2832-3.1416)<.62,tilt=2)+rivets([hc+[.145*math.sin(a),-.16*math.cos(a),-.006] for a in np.linspace(0,6.1,15)],'head','#a2acb5')
    h4=[ell((.15,.165,.172),'#d2d7d9',20,14,bone='head',mat='plain').tr(H+[0,.012,.02]),ell((.118,.07,.082),'#12181c',16,10,bone='head',mat='ice').tr(H+[0,-.118,.018]),lathe([(.112,-.012),(.122,0),(.112,.012)],20,'#3a4a52',cap=False,bone='head',mat='metal').tr(H+[0,-.112,.018],(90,0,0),(1,1,.72)),lathe([(.12,-.04),(.142,-.02),(.142,.02),(.128,.03)],18,'#3a4a52',cap=False,bone='chest',mat='metal').tr(at(B,'neck',t=.5)),box((.05,.03,.02),'#7ff5e6',.004,bone='head',glow=True).tr(H+[0,-.13,.125])]+flat([[cyl(.042,.035,12,'#3a4a52',bone='head',mat='metal').tr(H+[x*.135,.01,.01],(0,x*90,0)),cyl(.024,.05,10,'#7ff5e6',bone='head',glow=True).tr(H+[x*.13,.01,.01],(0,x*90,0))] for x in(-1,1)])
    h5=dome('#d3e0ee',.136)+[band('#b5803f',1),band('#b5803f',0)]+[Part([(x*.13,-.09,-.02),(x*.135,.05,-.02),(x*.118,.03,-.13),(x*.06,-.118,-.155),(x*.05,-.14,-.06)],[(0,1,2,3,4)],'#d3e0ee',bone='head',mat='metal',smooth=False).tr(hc) for x in(-1,1)]+flat([[Part([(x*.135,-.02,.02),(x*.15,.05,.03),(x*.2,.13,.2),(x*.175,.03,.13),(x*.19,.06,.26),(x*.155,-.01,.12)],[(0,1,3),(1,2,3),(3,2,4),(0,3,5),(5,3,4)],'#e8f2ff',bone='head',mat='metal',smooth=False).tr(hc),box((.006,.05,.012),'#8fdcff',0,bone='head',glow=True).tr(hc+[x*.14,-.03,.0])] for x in(-1,1)])+[bell(.075,'#b5803f',bone='head').tr(hc+[0,.0,.14])]
    for i,h in enumerate((h1,h2,h3,h4,h5)):R.skin(h,'h%d'%(i+1))
    # ---- тело ----
    tz=lambda z:.9+.55*np.clip((z-zs)/(zc-zs),0,.75)-(1.4*max(0,(z-zs)/(zc-zs)-.78))
    def paul(s,x,r,c,mat,n=3,edge=None):
        o=[]
        for i in range(n):
            t=i/n;p=lathe([(r*(1.02+.02*i),-.035),(r*(1.0+.02*i),.0),(r*.8,.045),(r*.42,.07),(0,.078)],14,c,cap=False,bone='armU.'+s if i else 'clav.'+s,mat=mat).tr((0,0,0),(0,x*(16+20*i),0)).tr(at(B,'armU.'+s,(x*(.0+.016*i),.0,.012-.045*i),0));o.append(p)
            if edge:o.append(lathe([(r*1.04+.02*r*i,-.04),(r*1.09+.02*r*i,-.034),(r*1.03+.02*r*i,-.026)],14,edge,cap=False,bone='armU.'+s if i else 'clav.'+s,mat='metal').tr((0,0,0),(0,x*(16+20*i),0)).tr(at(B,'armU.'+s,(x*(.0+.016*i),.0,.012-.045*i),0)))
        return o
    brac=lambda s,x,c,mat,edge=None:[limb(at(B,'armL.'+s,t=.3),at(B,'armL.'+s,t=.93),.06,.044,c,12,bone='armL.'+s,mat=mat)]+([torso(B,[(.062,-.01),(.067,0),(.062,.01)],edge,'armL.'+s,(1,1,1),at(B,'armL.'+s,t=.3)-at(B,'armL.'+s,t=0),12,'metal',base='armL.'+s),torso(B,[(.045,-.008),(.05,0),(.045,.008)],edge,'armL.'+s,(1,1,1),at(B,'armL.'+s,t=.9)-at(B,'armL.'+s,t=0),12,'metal',base='armL.'+s)] if edge else [])
    vest=soft(torso(B,[(.196,-.17),(.183,-.05),(.182,.06),(.212,.17),(.222,.25),(.19,.33),(.12,.37)],'#7b5a3c',seg=26,mat='leather',sc=(1,.78,1)));qv=np.random.default_rng(12)
    ruff=[(qv.uniform(0,6.28),qv.uniform(-.03,.05)) for _ in range(210)];rp=[at(B,'chest',(.175*math.sin(a),-.135*math.cos(a)+.01,.07+z-.02*math.cos(a)),1.) for a,z in ruff]
    fr=lambda c1,c2,L=.1:tufts(rp,[[math.sin(a),-math.cos(a),.7] for a,z in ruff],[[.8*math.sin(a),-.8*math.cos(a),-.55] for a,z in ruff],L,.026,c1,c2,'chest',np.random.default_rng(5))
    hem=[(a,) for a in np.linspace(0,6.28,54)]
    b1=[vest,fr('#8a6846','#c39a68'),tufts([at(B,'spine',(.2*math.sin(a),-.158*math.cos(a),-.165),0) for a, in hem],[[math.sin(a),-math.cos(a),0] for a, in hem],[[.15*math.sin(a),-.15*math.cos(a),-1] for a, in hem],.075,.024,'#7a5a3c','#b08a5c','hips',qv),strap([at(B,'chest',(.13,-.1,.12)),at(B,'chest',(.0,-.176,-.02)),at(B,'spine',(-.13,-.13,-.03))],'#3b2a1e',.013)]+[strap([at(B,'chest',(-.028,-.172,z)),at(B,'chest',(.028,-.172,z-.02))],'#d9c7a0',.005) for z in(-.02,-.06,-.1,.02)]+each(lambda s,x:brac(s,x,'#6d4a2f','leather')+[tufts([at(B,'armU.'+s,(x*.03+.07*math.cos(a),.07*math.sin(a),-.0),.05) for a in np.linspace(0,6.28,26)],[[math.cos(a),math.sin(a),.6] for a in np.linspace(0,6.28,26)],[[.4*math.cos(a),.4*math.sin(a),-1]for a in np.linspace(0,6.28,26)],.085,.026,'#8a6846','#c39a68','armU.'+s,qv)])
    skirt=lambda c,n,mat='leather',L=.2,rr=.2,edge=None:flat([[Part([(-.034,0,0),(.034,0,0),(.04,-.018,-L*.6),(.036,-.02,-L),(-.036,-.02,-L),(-.04,-.018,-L*.6)],[(0,1,2,5),(5,2,3,4)],c,bone='hips',mat=mat,smooth=False,jit=.12).tr((0,0,0),(-6,0,0)).tr(at(B,'hips',(rr*math.sin(a),-rr*.8*math.cos(a)+.005,-.02),.3),(0,0,D(a)))]+([box((.066,.012,.014),edge,.003,bone='hips',mat='metal').tr((0,-.02-.1*L,-L+.008)).tr(at(B,'hips',(rr*math.sin(a),-rr*.8*math.cos(a)+.005,-.02),.3),(0,0,D(a)))] if edge else []) for a in np.linspace(0,6.28,n,endpoint=False)])
    b2=[soft(torso(B,[(.196,-.17),(.19,-.05),(.188,.06),(.212,.17),(.22,.25),(.185,.33),(.115,.37)],'#5d3d28',seg=24,sc=(1,.78,1)))]+scales(0,.204,.16,zs-.13,zs+.31,9,21,.066,.074,'#b0823a','chest',taper=lambda z:.96+.16*np.clip((z-zs)/.3,0,1)-(.5*max(0,(z-zs-.24)/.1)*.4))+skirt('#5d3d28',14,edge='#c99a48')+each(lambda s,x:paul(s,x,.112,'#b0823a','metal',2,'#d8ab5c')+brac(s,x,'#b0823a','metal','#d8ab5c'))+[torso(B,[(.1,.35),(.13,.36),(.12,.385),(.095,.38)],'#c99a48',sc=(1,.85,1),seg=16,mat='metal')]
    plate=lambda c,e:[soft(torso(B,[(.2,-.02),(.208,.05),(.228,.15),(.236,.23),(.205,.31),(.13,.362)],c,seg=26,sc=(1,.8,1),mat='metal')),torso(B,[(.203,-.035),(.213,-.022),(.213,.0),(.204,.01)],e,'spine',seg=26,sc=(1,.8,1),mat='metal'),tube([at(B,'chest',(0,-.19,.13)),at(B,'chest',(0,-.202,.02)),at(B,'spine',(0,-.178,-.02))],[.006,.011,.006],e,5,bone='chest',mat='metal')]
    b3=plate('#79838c','#565f67')+scales(0,.21,.168,zs-.2,zs-.02,6,30,.044,.042,'#69737b','hips',tilt=3)+[fr('#4a4038','#8a7a66',.12)]+each(lambda s,x:paul(s,x,.12,'#79838c','metal',3,'#a2acb5')+brac(s,x,'#79838c','metal','#a2acb5')+[limb(at(B,'armU.'+s,t=.3),at(B,'armU.'+s,t=.98),.07,.058,'#59626a',11,bone='armU.'+s,mat='metal')])
    b4=[soft(torso(B,[(.198,-.2),(.196,-.06),(.196,.06),(.22,.17),(.226,.25),(.19,.33),(.12,.375)],'#cdd2d4',seg=26,sc=(1,.82,1),mat='cloth')),box((.25,.14,.33),'#3a4a52',.035,bone='chest',mat='metal').tr(at(B,'chest',(0,.205,-.02))),box((.05,.018,.21),'#7ff5e6',.005,bone='chest',glow=True).tr(at(B,'chest',(0,.278,-.02))),box((.15,.05,.12),'#3a4a52',.018,bone='chest',mat='metal').tr(at(B,'chest',(0,-.172,.0))),box((.09,.012,.035),'#7ff5e6',.004,bone='chest',glow=True).tr(at(B,'chest',(0,-.199,.02)))]+[cyl(.045,.34,12,'#8f989c',bone='chest',mat='metal').tr(at(B,'chest',(x*.09,.29,-.2))) for x in(-1,1)]+[tube([at(B,'chest',(x*.06,-.19,-.03)),at(B,'chest',(x*.19,-.13,-.1)),at(B,'chest',(x*.2,.06,-.12)),at(B,'chest',(x*.11,.18,-.12))],[.015]*4,'#2a2d31',7,bone='chest',mat='leather') for x in(-1,1)]+each(lambda s,x:[limb(at(B,'armU.'+s,t=.0),at(B,'armU.'+s,t=1),.084,.064,'#cdd2d4',12,bone='armU.'+s,mat='cloth'),limb(at(B,'armL.'+s,t=.0),at(B,'armL.'+s,t=.8),.064,.05,'#cdd2d4',12,bone='armL.'+s,mat='cloth'),ell((.045,.055,.07),'#2a2d31',10,8,bone='hand.'+s,mat='leather').tr(at(B,'hand.'+s))]+paul(s,x,.1,'#3a4a52','metal',1)+[torso(B,[(.058,-.014),(.066,0),(.058,.014)],'#3a4a52','armL.'+s,(1,1,1),at(B,'armL.'+s,t=.8)-at(B,'armL.'+s,t=0),12,'metal',base='armL.'+s)])
    b5=plate('#d3e0ee','#b5803f')+scales(0,.212,.17,zs-.19,zs-.02,5,22,.062,.064,'#c3d3e6','hips',tilt=4)+[fr('#cfd6da','#ffffff',.13),tufts([at(B,'chest',(.17*math.sin(a),.1+.05*math.cos(a),.08),1.) for a in np.linspace(-1.5,1.5,90)],[[math.sin(a)*.5,1,.3]for a in np.linspace(-1.5,1.5,90)],[[.3*math.sin(a),.5,-1] for a in np.linspace(-1.5,1.5,90)],.17,.034,'#cfd6da','#ffffff','chest',np.random.default_rng(6))]+[box((.01,.006,.06),'#8fdcff',0,bone='chest',glow=True).tr(at(B,'chest',(x*.05,-.19+abs(x)*.02,.03+.02*abs(x))),(0,x*28,0)) for x in(-1.5,-.5,.5,1.5)]+each(lambda s,x:paul(s,x,.13,'#d3e0ee','metal',3,'#b5803f')+brac(s,x,'#d3e0ee','metal','#b5803f')+[limb(at(B,'armU.'+s,t=.3),at(B,'armU.'+s,t=.98),.07,.058,'#8f9fb2',11,bone='armU.'+s,mat='metal'),bell(.05,'#b5803f',bone='clav.'+s).tr(at(B,'armU.'+s,(x*.02,-.1,.0),0))])
    for i,b in enumerate((b1,b2,b3,b4,b5)):cloth_skin(R,b,'b%d'%(i+1),body)
    # ---- ноги ----
    def grv(s,x,c,mat,e=None,th=None,knee=True):
        o=[limb(at(B,'legL.'+s,(0,-.004,0),.1),at(B,'legL.'+s,(0,-.004,0),.96),.078,.058,c,13,bone='legL.'+s,mat=mat)]
        if knee:o+=[ell((.062,.05,.062),e or c,11,8,bone='legL.'+s,mat=mat).tr(at(B,'legL.'+s,(0,-.045,0),.0)),]
        if e:o+=[torso(B,[(.08,-.01),(.086,0),(.08,.01)],e,'legL.'+s,(1,1,1),at(B,'legL.'+s,(0,-.004,0),.12)-at(B,'legL.'+s,t=0),13,'metal',base='legL.'+s),tube([at(B,'legL.'+s,(0,-.083,0),.14),at(B,'legL.'+s,(0,-.066,0),.9)],[.007,.006],e,5,bone='legL.'+s,mat='metal')]
        o+=[limb(at(B,'foot.'+s,(0,.02,-.028),0),at(B,'foot.'+s,(0,.0,.02),1),.052,.049,c if mat=='metal' else '#4a3526',11,bone='foot.'+s,mat=mat),ell((.054,.07,.04),c if mat=='metal' else '#4a3526',11,7,bone='toe.'+s,mat=mat).tr(at(B,'toe.'+s,(0,.012,.016),.4))]
        if th:o+=[limb(at(B,'legU.'+s,(0,-.004,0),.1),at(B,'legU.'+s,(0,-.004,0),.92),.104,.074,th[0],13,bone='legU.'+s,mat=th[1])]
        return o
    l1=each(lambda s,x:[limb(at(B,'legU.'+s,(0,0,0),.06),at(B,'legU.'+s,(0,0,0),.96),.1,.071,'#6d4a2f',12,bone='legU.'+s,mat='leather'),limb(at(B,'legL.'+s,t=.02),at(B,'legL.'+s,t=.95),.073,.056,'#7b5a3c',12,bone='legL.'+s,mat='leather'),tufts([at(B,'legL.'+s,(.075*math.cos(a),.075*math.sin(a),0),.12) for a in np.linspace(0,6.28,26)],[[math.cos(a),math.sin(a),.3]for a in np.linspace(0,6.28,26)],[[.3*math.cos(a),.3*math.sin(a),-1]for a in np.linspace(0,6.28,26)],.075,.024,'#8a6846','#c39a68','legL.'+s,qv)]+[strap([at(B,'legL.'+s,(.068*math.cos(a+t*.5),.068*math.sin(a+t*.5),0),.35+.4*t) for a in np.linspace(0,6.28,9)],'#3b2a1e',.007,'legL.'+s) for t in(0,.5,1)])
    l2=each(lambda s,x:grv(s,x,'#b0823a','metal','#d8ab5c',('#5d3d28','leather')));l3=each(lambda s,x:grv(s,x,'#79838c','metal','#a2acb5',('#59626a','metal'))+scales(0,.102,.102,0,.0,1,1,.01,.01,'#69737b','legU.'+s)[:0]);l4=each(lambda s,x:grv(s,x,'#cdd2d4','cloth',None,('#cdd2d4','cloth'),False)+[ell((.066,.052,.07),'#3a4a52',11,8,bone='legL.'+s,mat='metal').tr(at(B,'legL.'+s,(0,-.045,0),.0)),torso(B,[(.066,-.016),(.074,0),(.066,.016)],'#3a4a52','legL.'+s,(1,1,1),at(B,'legL.'+s,t=.92)-at(B,'legL.'+s,t=0),12,'metal',base='legL.'+s),limb(at(B,'foot.'+s,(0,.02,-.028),0),at(B,'foot.'+s,(0,.0,.022),1),.058,.055,'#2a2d31',11,bone='foot.'+s,mat='leather'),ell((.06,.076,.045),'#2a2d31',11,7,bone='toe.'+s,mat='leather').tr(at(B,'toe.'+s,(0,.012,.018),.4))])
    l5=each(lambda s,x:grv(s,x,'#d3e0ee','metal','#b5803f',('#8f9fb2','metal'))+[box((.008,.006,.1),'#8fdcff',0,bone='legL.'+s,glow=True).tr(at(B,'legL.'+s,(x*.04,-.074,0),.45))])+skirt('#c3d3e6',12,'metal',.17,.2,'#b5803f')
    for i,l in enumerate((l1,l2,l3,l4,l5)):R.skin(l,'l%d'%(i+1))
    # плащ-оберег
    cp=Part(*(lambda n,m:([(math.sin((i/n-.5)*1.9)*(.17+.1*j/m),.085+.075*math.cos((i/n-.5)*1.9)+.06*(j/m)+.012*math.sin(i*2.1)*j/m,zc+.02-.86*j/m) for j in range(m+1) for i in range(n+1)],[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(m) for i in range(n)]))(16,12),'#5b5d63',mat='fur')
    cp.w=[]
    for v in cp.v:
        t=np.clip((zc-v[2])/.86,0,1);q_={'chest':max(0,1-2.2*t),'spine':max(0,1-abs(t-.35)*3),'hips':max(.0,min(1,(t-.3)*2.2)*(1-.55*max(0,t-.5)*2))}
        if t>.5:q_['legU.L' if v[0]>0 else 'legU.R']=(t-.5)*.8*min(1,abs(v[0])*9)
        cp.w.append(q_)
    qf=np.random.default_rng(8);a2=qf.uniform(-1.6,1.6,130);cape=[cp,tufts([at(B,'chest',(.18*math.sin(a),.03+.1*math.cos(a),.075),1.) for a in a2],[[math.sin(a),math.cos(a),.6]for a in a2],[[.7*math.sin(a),.7*math.cos(a),-.7]for a in a2],.12,.03,'#4d4f55','#9a9b9f','chest',qf)];R.skin(cape,'cape')
    human_anims(R,B,'man');fin('player',R)
def mob_h(name,h,w,arm,leg,hunch,bulk,c,m,style,extra,vox=.018,ratio=.32,nz=0,fingers=4,face=True,sm_=2):
    reset();B=hbones(h,w,arm,leg,hunch);R=Rig(B);k=h/1.8;body=fuse(hbody(B,h,c,w,bulk,m,face,True,fingers),vox*k,ratio,sm_)
    if nz:body.noise(nz,6)
    P=[body]+extra(B,k,body);R.skin(P,'body');human_anims(R,B,style);fin(name,R)
def rag(B,k,c,z0,L,n=26,mat='cloth',bone='hips',r=.17,seed=1,sy=.8):
    q=np.random.default_rng(seed);o=[]
    for i in range(n):
        a=i/n*6.283+q.uniform(-.1,.1);l=L*q.uniform(.55,1.15)*k;w=.05*k*q.uniform(.7,1.3);d=np.array([math.sin(a),-math.cos(a)*sy,0]);t=np.array([math.cos(a),math.sin(a)*sy,0]);p=at(B,bone,(0,0,z0*k))+d*r*k;v=[p-t*w,p+t*w,p+t*w*1.1+d*.03*k-[0,0,l*.55],p-t*w*.9+d*.035*k-[0,0,l*.55],p+t*w*q.uniform(-.6,.6)+d*.05*k-[0,0,l]];P=Part(v,[(0,1,2,3),(3,2,4)],c,bone=bone,mat=mat,jit=.2);o.append(P)
    return o
def husk():
    def x(B,k,body):
        H=H_(B,k);o=[ell(np.array((.047,.03,.062))*k,'#07070a',12,9,bone='jaw',mat='plain').tr(at(B,'jaw',(0,-.018*k,-.0),.75))];o+=[ell(np.array((.021,.014,.018))*k,'#07070a',9,6,bone='head',mat='plain').tr(H+np.array([s*.037,-.1,.02])*k) for s in(-1,1)]
        o+=rag(B,k,'#6b6d66',.0,.55,24)+rag(B,k,'#7b7d75',.1,.4,18,bone='chest',r=.18,seed=3)
        o+=[tube([at(B,'chest',(s*.12,-.1,.1)),at(B,'chest',(s*.04,-.155,z)),at(B,'chest',(-s*.03,-.15,z-.04))],[.007,.008,.005],'#4f514a',5,bone='chest',mat='leather') for s in(-1,1) for z in(.02,-.07)]
        q=np.random.default_rng(2);A=q.uniform(.4,5.9,70);o+=[tufts([H+np.array([.1*math.sin(a),-.115*math.cos(a)+.02,.06])*k for a in A],[[math.sin(a),-math.cos(a),.5]for a in A],[[.15*math.sin(a),-.1*math.cos(a),-1]for a in A],.24*k,.012*k,'#8f918c','#c9cbc6','head',q,jit=.15,curl=.1)];return o
    mob_h('husk',1.86,.86,1.14,1.,.07,.84,dict(skin='#b4b8b3',top='#9a9e98',pants='#6f726c',sleeve='#aeb2ad',boots='#a3a7a2'),dict(top='skin',sleeve='skin',boots='skin'),'zombie',x)
def branchy(H,k,n,c,bone='head',L=.45,seed=1,up=1.,r=.03,spread=.17):
    q=np.random.default_rng(seed);o=[]
    for i in range(n):
        a=i/n*6.28+q.uniform(-.2,.2);d=np.array([math.cos(a),math.sin(a),0]);p=[H+d*.06*k+[0,0,.08*k],H+d*spread*k+[0,0,(.08+L*.42*up)*k],H+(d*(spread+.06)+np.array([-d[1],d[0],0])*q.uniform(-.09,.09))*k+[0,0,(.08+L*q.uniform(.75,1.2)*up)*k]];o.append(tube(p,[r*k,r*.62*k,.004],c,6,bone=bone,mat='bark'))
        for j in range(2):b=p[1]+(p[2]-p[1])*q.uniform(.1,.7);e=b+np.array([q.uniform(-.12,.12),q.uniform(-.12,.12),q.uniform(.06,.16)])*k;o.append(tube([b,e],[r*.36*k,.003],c,4,bone=bone,mat='bark'))
    return o
def barkplates(body,n,c,seed=0,s=1.):
    """щепа и наросты по поверхности"""
    return furcover(body,lambda p:True,n,.13*s,.035*s,c,'#8a7050',lambda p:[0,0,-1],seed,mat='bark',curl=.16,seg=2,jit=.25)
def wood():
    def x(B,k,body):
        H=H_(B,k);o=branchy(H,k,10,'#4a3a28',L=.36)+barkplates(body,420,'#3f3122',3,k)+eyes(B,k,'#ffb347',.034,-.112,.02,.016)
        for b,of,r,n in(('chest',(0,.09,.16),(.27,.17,.12),130),('clav.L',(.08,0,.05),(.12,.12,.09),50),('clav.R',(-.08,0,.05),(.12,.12,.09),50),('hips',(0,.08,.02),(.16,.1,.08),40)):l=leaves(at(B,b,np.array(of)*k),np.array(r)*k,n,.085*k,'#2c4a1c','#86a63e',n);l.bone=b;o.append(l)
        o+=[ell(np.array((.04,.03,.03))*k*q_,'#b5552f',9,6,bone=b,mat='skin').tr(at(B,b,np.array(p)*k)) for b,p,q_ in(('chest',(.13,-.1,.05),1),('chest',(.16,-.07,.0),.7),('armU.L',(.06,-.03,0),.8),('legU.R',(-.08,-.05,0),.9))]
        for s,x_ in(('L',1),('R',-1)):
            for j in(-1.5,-.5,.5,1.5):r0=at(B,'fing.'+s,(0,j*.02*k,0),0);o.append(tube([r0,r0+np.array([0,j*.01,-.08])*k,r0+np.array([-x_*.03,j*.012-.02,-.17])*k],[.014*k,.011*k,.003],'#3d2f20',5,bone='fing.'+s,mat='bark'))
        return o
    mob_h('wood',2.15,1.12,1.2,.95,.09,1.0,dict(skin='#5d4a35',top='#54442f',pants='#4a3a28',sleeve='#5d4a35',boots='#463726'),{a:'bark' for a in('skin','top','pants','sleeve','boots')},'brute',x,nz=.018,fingers=0)
def drowned():
    def x(B,k,body):
        H=H_(B,k);q=np.random.default_rng(3);A=q.uniform(.5,5.8,90);o=[tufts([H+np.array([.1*math.sin(a),-.115*math.cos(a)+.02,q.uniform(.02,.11)])*k for a in A],[[math.sin(a),-math.cos(a),.4]for a in A],[[.12*math.sin(a),-.08*math.cos(a),-1]for a in A],.34*k,.02*k,'#1f2c1a','#4f6334','head',q,mat='leaf',jit=.2,curl=.12)]
        o+=rag(B,k,'#3b4230',.0,.5,22,seed=5)+rag(B,k,'#4a5238',.1,.42,14,bone='chest',r=.19,seed=6)+eyes(B,k,'#b6ff7a',.036,-.113,.02,.013)
        o+=furcover(body,lambda p:p[2]>.4,60,.12,.02,'#2f4022','#6f8a3a',lambda p:[0,-.1,-1],4,mat='leaf',curl=.2)
        for i in range(26):a=q.uniform(0,6.28);o.append(ell(q.uniform(.012,.032)*k,['#8b8a72','#a39f88','#6f7a62'][i%3],7,5,bone='chest',mat='stone').tr(at(B,'chest',np.array([.17*math.sin(a),.12*math.cos(a)+.03,q.uniform(-.14,.14)])*k)))
        o+=[tube([at(B,'chest',np.array([.17*math.cos(a),.13*math.sin(a),-.1+.05*math.sin(a*2)])*k) for a in np.linspace(0,6.28,17)],[.013*k]*17,'#6a4a38',6,bone='chest',mat='rusty')];return o
    mob_h('drowned',1.8,1.06,1.08,.95,.1,1.06,dict(skin='#6d8a78',top='#5a7364',pants='#454f3f',sleeve='#66826f',boots='#5f7a6a'),dict(top='skin',sleeve='skin',boots='skin'),'zombie',x,nz=.007)
def hazmat():
    def x(B,k,body):
        H=H_(B,k);o=[ell(np.array((.145,.155,.175))*k,'#c9922f',18,12,bone='head',mat='cloth').tr(H+[0,.01,.02]),ell(np.array((.108,.06,.085))*k,'#0e1216',14,9,bone='head',mat='ice').tr(H+[0,-.118*k,.025]),lathe([(.1,-.012),(.112,0),(.1,.012)],18,'#3f4448',cap=False,bone='head',mat='metal').tr(H+[0,-.112*k,.025],(90,0,0),(1,1,.78)),box((.28,.15,.4),'#4b5a44',.03,bone='chest',mat='metal').tr(at(B,'chest',(0,.2,-.02)))]
        o+=[cyl(.052,.42,12,'#7d868b',bone='chest',mat='rusty').tr(at(B,'chest',(s*.085,.31,-.21))) for s in(-1,1)]+[cyl(.03,.05,10,'#3f4448',bone='head',mat='metal').tr(H+[s*.055,-.15,-.075],(90,0,s*20)) for s in(-1,1)]+[tube([H+[.055,-.19,-.08],at(B,'chest',(.13,-.16,.08)),at(B,'chest',(.19,.04,.02)),at(B,'chest',(.09,.24,.05))],[.018]*4,'#1c1e20',8,bone='chest',mat='leather')]
        q=np.random.default_rng(4)
        for i in range(9):o.append(cone(q.uniform(.02,.04),q.uniform(.12,.42),'#6ff0e0',5,bone='head',glow=i%2==0,smooth=False,mat='ice').tr(H+[q.uniform(-.09,.09),q.uniform(-.02,.09),.12],(q.uniform(-34,26),q.uniform(-34,34),0)))
        for b,p in(('clav.L',(.1,.0,.05)),('armL.R',(-.03,.02,0)),('spine',(.13,-.05,0)),('legU.L',(.08,-.03,0))):
            for i in range(3):o.append(cone(.02,q.uniform(.08,.22),'#6ff0e0',5,bone=b,glow=i==0,smooth=False,mat='ice').tr(at(B,b,p),(q.uniform(-60,60),(1 if p[0]>0 else -1)*q.uniform(20,80),0)))
        o+=[torso(B,[(.18,-.02),(.188,0),(.18,.02)],'#2a2a2c','hips',(1,.8,1),(0,0,.06),18,'leather',base='hips')]+flat([[limb(at(B,'legL.'+s,t=.5),at(B,'legL.'+s,t=1),.066,.056,'#26282a',11,bone='legL.'+s,mat='leather')] for s in'LR']);return o
    mob_h('hazmat',1.86,1.08,1.02,1.,.05,1.14,dict(skin='#c9922f',top='#cf9a38',pants='#bd8a30',boots='#26282a',glove='#26282a',sleeve='#cf9a38'),dict(skin='cloth'),'zombie',x,face=False)
def brute(name,fur,skin,eye,h=2.7,horn=True,c2='#ffffff'):
    def x(B,k,body):
        H=H_(B,k);o=furcover(body,lambda p:p[2]>.5*k and not(p[1]<H[1]-.05*k and p[2]>H[2]-.12*k and abs(p[0])<.09*k) and not(abs(p[0])>.33*k and p[2]<.62*k),1900,.13*k,.03*k,fur,c2,lambda p:[np.sign(p[0])*.15,.05,-1],5,curl=.35)
        if horn:o+=flat([[tube([H+np.array(q)*k for q in((s*.08,.0,.07),(s*.17,.02,.11),(s*.24,-.03,.17),(s*.25,-.1,.27),(s*.21,-.14,.34))],[.044*k,.04*k,.03*k,.017*k,.003],'#d9d2c0',10,bone='head',mat='bone')] for s in(-1,1)])
        o+=[tube([at(B,'jaw',np.array((s*.04,-.01,.0))*k,.8),at(B,'jaw',np.array((s*.052,-.035,.055))*k,.8)],[.012*k,.002],'#eee6d0',6,bone='jaw',mat='bone') for s in(-1,1)]+eyes(B,k,eye,.036,-.114,.02,.014)
        for s in'LR':
            for j in range(4):r0=at(B,'fing.'+s,(0,(j-1.5)*.021*k,-.055*k),0);o.append(cone(.011*k,.05*k,'#3a3a40',5,bone='fing.'+s,mat='bone').tr(r0,(190,0,0)))
        o+=rag(B,k,'#4a3a30' if horn else '#23252f',.0,.4,18,mat='leather',r=.21,seed=2);return o
    mob_h(name,h,1.42,1.22,.82,.21,1.12,dict(skin=skin,top=fur,pants=fur,sleeve=fur,boots=fur),dict(top='fur',pants='fur',sleeve='fur',boots='fur'),'brute',x,vox=.019,ratio=.3)
def echo():
    reset();B=hbones(1.8);R=Rig(B);c=dict(skin='#171a24',top='#10131c',pants='#0d0f16',sleeve='#12151f',boots='#0b0c12');body=fuse(hbody(B,1.8,c,1.,1.),.0165,.34,2);H=H_(B);q=np.random.default_rng(5);P=[body]
    P+=rag(B,1,'#141722',.0,.42,26,r=.18,seed=4)+[lathe([(.13,-.13),(.142,-.03),(.13,.07),(.085,.13),(.0,.155)],18,'#11141e',cap=False,bone='head',mat='cloth').tr(H+[0,.03,.03],sc=(1,1.1,1))]+eyes(B,1,'#cfeaff',.036,-.112,.018,.012)
    for i in range(38):
        j=q.integers(0,len(body.v));p=body.v[j]
        if p[2]<.5:continue
        w=max(body.w[j],key=body.w[j].get);P.append(box((.006,.006,q.uniform(.04,.15)),'#9fd8ff',0,bone=w,glow=True).tr(p*1.004,(q.uniform(-50,50),q.uniform(-60,60),0)))
    R.skin(P,'body');human_anims(R,B,'man');fin('echo',R)
# ================= звери =================
def beast(name,L,H,o,c1,c2,c3,kind,ex=None,vox=.02,rat=.34,fur=900,fl=.09,fw=.022,eye='#1a1512',glow=False,hoof=False,leg=.035,body=(.13,.17),hd=(.075,.1),snout=.55,dark=None,mat='fur'):
    reset();B=qbones(L,H,o);R=Rig(B);hl=o.get('head',.3);g=lambda n,t=.5,q=(0,0,0):at(B,n,q,t);P=[];w,hh=body;z=lambda s:mat+'>' if mat=='fur' else mat
    def e(n,r,c,t=.5,off=(0,0,0),m=None,rot=(0,0,0),seg=13):P.append(ell(r,c,seg,9,bone=n,mat=m or z(1)).tr((0,0,0),rot).tr(g(n,t,off)))
    e('chest',(w,L*.27,hh*1.05),c1,.35,(0,0,-.02*H));e('chest',(w*.8,L*.16,hh*.8),c1,1.,(0,.03*L,-.06*H));e('spine',(w*.93,L*.24,hh*.86),c1,.5,(0,0,.0));e('body',(w*.92,L*.24,hh*.86),c1,.45,(0,0,.0));e('spine',(w*.75,L*.26,hh*.5),c2,.5,(0,0,-hh*.55));e('chest',(w*.72,L*.2,hh*.5),c2,.6,(0,0,-hh*.62))
    e('chest',(w*.5,L*.2,hh*.4),dark or c1,.4,(0,0,hh*.75))
    n0,n1,n2=g('neck',0),g('neck',1),g('neck2',1);P+=[limb(n0+[0,.03*L,-.03*H],n1,hh*.72,hh*.56,c1,12,bone='neck',mat=z(1)),limb(n1,n2,hh*.55,hd[1]*.92,c1,12,bone='neck2',mat=z(1)),limb(n0+[0,-.0,-hh*.35],n1+[0,0,-hh*.25],hh*.5,hh*.36,c2,10,bone='neck',mat=z(1))]
    hx,hy=hd;P+=[ell((hx,hl*.36,hy),c1,14,10,bone='head',mat=z(1)).tr(g('head',.22)),limb(g('head',.4,(0,0,-hy*.12)),g('head',.96,(0,0,-hy*.02)),hx*.72,hx*snout*.8,c1 if kind!='bear' else c2,11,bone='head',mat=z(1)),limb(g('jaw',.1,(0,0,hy*.1)),g('jaw',.94,(0,0,hy*.12)),hx*.55,hx*snout*.5,c2,9,bone='jaw',mat=z(1))]+[ell((hx*.4,hl*.14,hy*.42),c1,9,7,bone='head',mat=z(1)).tr(g('head',.3,(s*hx*.55,0,hy*.42))) for s in(-1,1)]+[ell((hx*.5,hl*.2,hy*.5),c2,9,7,bone='head',mat=z(1)).tr(g('head',.3,(s*hx*.5,0,-hy*.4))) for s in(-1,1)]
    for s,x in(('L',1),('R',-1)):
        lc=dark or c1;P+=[ell((leg*1.9,leg*3.,H*.17),c1,10,8,bone='f%sU'%s,mat=mat).tr(g('f%sU'%s,.12,(-x*leg*.4,0,.0))),limb(g('f%sU'%s,.1),g('f%sU'%s,1),leg*2.1,leg*1.25,c1,10,bone='f%sU'%s,mat=mat),limb(g('f%sL'%s,0),g('f%sL'%s,1),leg*1.25,leg*.72,lc,9,bone='f%sL'%s,mat=mat),limb(g('f%sF'%s,0),g('f%sF'%s,.85),leg*.74,leg*.72,lc,8,bone='f%sF'%s,mat=mat)]
        P+=[ell((leg*2.3,leg*4.,H*.2),c1,11,9,bone='b%sU'%s,mat=mat).tr(g('b%sU'%s,.28,(-x*leg*.5,leg*.8,0))),limb(g('b%sU'%s,.15),g('b%sU'%s,1),leg*2.9,leg*1.6,c1,10,bone='b%sU'%s,mat=mat),limb(g('b%sL'%s,0),g('b%sL'%s,1),leg*1.7,leg*.74,lc,9,bone='b%sL'%s,mat=mat),limb(g('b%sF'%s,0),g('b%sF'%s,.9),leg*.8,leg*.7,lc,8,bone='b%sF'%s,mat=mat)]
        if not hoof:
            for f in('f','b'):P.append(ell((leg*1.15,leg*1.7,leg*.75),lc,9,6,bone=f+s+'F',mat=mat).tr(g(f+s+'F',1,(0,-leg*.7,leg*.25))))
    for i in(1,2,3):P.append(limb(g('tail%d'%i,0),g('tail%d'%i,1),leg*(.9-.2*i)*o.get('tw',1),leg*(.75-.2*i)*o.get('tw',1),c1,8,bone='tail%d'%i,mat=mat))
    bodym=fuse(P,vox,rat,2);M=[bodym]
    for s,x in(('L',1),('R',-1)):
        a,b=g('ear'+s,0),g('ear'+s,1);d=b-a;ew=o.get('ew',.3)*np.linalg.norm(d)*1.25;f=np.array([0,-1,.2]);sd=np.cross(d,f);sd/=np.linalg.norm(sd);bk=np.array([0,.35,0])*ew
        ear=Part([a-sd*ew*.8,a+sd*ew*.8,a+bk-d*.05,a+d*.55-sd*ew*.62,a+d*.55+sd*ew*.62,a+d*.5+bk*1.3,b],[(0,2,5,3),(2,1,4,5),(3,5,6),(5,4,6),(0,3,4,1),(3,6,4)],c1,bone='ear'+s,mat='fur');ear.c[[0,1,3,4]]*=.8;M.append(ear);ex_=g('head',.34,(x*hx*.74,-hl*.05,hy*.3));M+=[ell((hx*.15,hx*.17,hx*.17),eye,9,7,bone='head',glow=glow,mat='plain').tr(ex_)]
        if not glow:M.append(ell(hx*.045,'#ffffff',5,4,bone='head',glow=True).tr(ex_+[x*hx*.1,-hx*.08,hx*.09]))
        for f in('f','b'):
            q=g(f+s+'F',1)
            if hoof:M+=[box((leg*.75,leg*1.5,leg*1.1),'#211a15',leg*.25,bone=f+s+'F',mat='bone').tr(q+[y*leg*.42,-leg*.5,leg*.1]) for y in(-1,1)]
            else:M+=[tube([q+[y*leg*.65,-leg*1.9,leg*.3],q+[y*leg*.7,-leg*2.6,leg*.22],q+[y*leg*.7,-leg*3.,-leg*.1]],[leg*.24,leg*.17,.001],'#1c1815',5,bone=f+s+'F',mat='bone') for y in(-1,0,1)]
    M+=[ell((hx*snout*.46,hx*snout*.34,hx*snout*.36),'#171310',9,7,bone='head',mat='skin').tr(g('head',1.,(0,-hx*snout*.5,hx*snout*.18)))]
    if kind in('dog','bear'):
        for s in(-1,1):M+=[cone(hx*.075,hx*.36,'#efe8d6',6,bone='head',mat='bone').tr(g('head',.88,(s*hx*snout*.42,0,-hx*snout*.45)),(180,0,0)),cone(hx*.06,hx*.28,'#efe8d6',6,bone='jaw',mat='bone').tr(g('jaw',.9,(s*hx*snout*.34,0,hx*snout*.4)))]
        M.append(ell((hx*snout*.36,hl*.24,hx*.07),'#a04a4a',9,5,bone='jaw',mat='skin').tr(g('jaw',.55,(0,0,hx*snout*.42))))
    if fur:
        fy=B['chest'][2][1];by=B['body'][1][1];hz=H*.9
        def flow(p):
            if p[1]<fy-.02:return [0,.55,-.5]
            if p[2]<hz*.62:return [0,.12,-1]
            return [0,1,-.55]
        M+=furcover(bodym,lambda p:p[2]>H*.42 and p[1]>g('head',.0)[1]+hy*.4,fur,fl,fw,c1,c3,flow,3,curl=.13,jit=.16)
        ru=furcover(bodym,lambda p:fy-o.get('neck',.3)*.75<p[1]<fy+.12*L and p[2]>hz*.6,int(fur*.35*o.get('ruff',1)),fl*1.75,fw*1.35,dark or c1,c3,lambda p:[0,.75,-.7],4,curl=.24,jit=.2);M+=ru
        M+=furcover(bodym,lambda p:abs(p[0])<w*.35 and p[2]>hz+hh*.5 and p[1]>fy-.05,int(fur*.16),fl*1.5,fw*1.2,dark or c1,dark or c1,lambda p:[0,1,.1],6,curl=.25,jit=.15)
        if o.get('bush',0):
            for i in(1,2,3):a,b=g('tail%d'%i,0),g('tail%d'%i,1);q=np.random.default_rng(i);n=int(46*o['bush']);T=q.uniform(0,1,n);A=q.uniform(0,6.28,n);d=(b-a)/np.linalg.norm(b-a);r=leg*o['bush']*(.9,1.1,.8)[i-1];M.append(tufts([a+(b-a)*t+np.array([math.cos(x_),0,math.sin(x_)])*r*.5 for t,x_ in zip(T,A)],[[math.cos(x_),0,math.sin(x_)] for x_ in A],[d*1.2+np.array([math.cos(x_),0,math.sin(x_)])*.3 for x_ in A],fl*1.5,fw*1.2,c1,c3,'tail%d'%i,q))
    if ex:M+=ex(B,g,bodym)
    R.skin(M,'body');qanims(R,B,L,H,kind);fin(name,R)
def antler(sc,c,bells=False,moss=False):
    def f(B,g,body):
        o=[];H=g('head',.12)
        for x in(-1,1):
            m=[H+np.array(q)*sc for q in((x*.05,0,.07),(x*.12,.07,.17),(x*.25,.11,.3),(x*.33,.07,.46),(x*.32,-.02,.64),(x*.26,-.09,.76))];o.append(tube(m,[.031*sc,.027*sc,.023*sc,.019*sc,.012*sc,.003],c,9,bone='head',mat='bone'));o.append(lathe([(.03*sc,-.01),(.042*sc,.0),(.03*sc,.012)],9,c,bone='head',mat='bone').tr(m[0]))
            for a,d in((0,(x*.03,-.2,.13)),(1,(x*.06,-.19,.16)),(2,(x*.2,-.06,.17)),(3,(x*.2,.05,.13)),(3,(x*.02,-.2,.12)),(4,(x*.12,.06,.12))):
                b=m[a]*.6+m[a+1]*.4;d=np.array(d)*sc;o.append(tube([b,b+d*.55+[0,0,-.01*sc],b+d+[0,0,.03*sc]],[.018*sc,.013*sc,.003],c,7,bone='head',mat='bone'))
                if bells and a!=1:e=b+d*.85;o+=[bell(.085*sc,'#b5803f',bone='head').tr(e-[0,0,.115*sc]),tube([e,e-[0,0,.035*sc]],[.004*sc]*2,'#3b3026',4,bone='head',mat='leather')]
                if moss:l=leaves(b+d*.3,.05*sc,9,.03*sc,'#3b5822','#93ab43',a);l.bone='head';l.m=mid('moss');o.append(l)
        return o
    return f
def boarx(B,g,b):
    q=np.random.default_rng(7);o=flat([[tube([g('jaw',.8,(x*.045,0,.02)),g('jaw',.86,(x*.085,-.02,.05)),g('jaw',.84,(x*.09,-.015,.12))],[.014,.012,.002],'#efe6cf',7,bone='jaw',mat='bone'),tube([g('head',.86,(x*.04,0,-.02)),g('head',.9,(x*.07,-.015,.01)),g('head',.88,(x*.07,-.005,.055))],[.011,.009,.002],'#efe6cf',7,bone='head',mat='bone')] for x in(-1,1)])
    Y=np.linspace(-.52,.3,60);o.append(tufts([[q.uniform(-.02,.02),y,B['chest'][1][2]+.2-.05*abs(y+.2)+(.04 if y<-.2 else 0)] for y in Y],[[0,.1,1]]*60,[[0,.5,.8]]*60,.15,.02,'#211610','#4a3527','spine',q,curl=.2));o[-1].w=[{('neck' if v[1]<-.42 else 'chest' if v[1]<-.1 else 'spine' if v[1]<.12 else 'body'):1.} for v in o[-1].v];return o
def crys(c,n,s,sel=None):
    def f(B,g,b):
        q=np.random.default_rng(9);o=[];I=[i for i in range(len(b.v)) if b.v[i][2]>B['chest'][1][2]+.03 and b.v[i][1]>B['neck'][1][1]-.05]
        for i in q.choice(I,n):w=max(b.w[i],key=b.w[i].get);o.append(cone(q.uniform(.02,.04)*s,q.uniform(.1,.32)*s,c,5,bone=w,glow=q.random()<.45,smooth=False,mat='ice').tr(b.v[i]-[0,0,.02],(q.uniform(-50,10),q.uniform(-30,30),0)))
        return o
    return f
def toadx(B,g,b):
    q=np.random.default_rng(2);o=[]
    for i in q.choice([i for i in range(len(b.v)) if b.v[i][2]>.24],70):w=max(b.w[i],key=b.w[i].get);o.append(ell(q.uniform(.012,.038),['#8a9a4a','#a8a85a','#6f7f3a'][i%3],8,6,bone=w,mat='skin').tr(b.v[i]))
    o+=flat([[ell((.052,.052,.05),'#5f6f3c',11,8,bone='head',mat='skin').tr(g('head',.2,(x*.1,0,.1))),ell(.037,'#e8c84a',10,8,bone='head',glow=True).tr(g('head',.2,(x*.118,-.02,.112))),ell((.012,.01,.028),'#111',6,5,bone='head',mat='plain').tr(g('head',.2,(x*.135,-.048,.115)))] for x in(-1,1)]);o+=[ell((.13,.12,.09),'#c9cd96',12,8,bone='jaw',mat='skin').tr(g('jaw',.2,(0,.02,-.05)))];return o
def boss1x(B,g,b):
    q=np.random.default_rng(3);o=antler(2.7,'#cdbf9f',True,True)(B,g,b)
    for n,t,r,c in(('chest',.7,(.42,.3,.17),110),('chest',.1,(.42,.34,.15),110),('spine',.4,(.4,.34,.14),100),('body',.5,(.38,.34,.14),90)):l=leaves(g(n,t,(0,0,.5)),r,c,.14,'#2c4a1c','#8aa845',c+int(t*9));l.bone=n;o.append(l)
    o+=furcover(b,lambda p:p[2]>1.4 and p[2]<2.0,260,.5,.035,'#4f6330','#8a9a4a',lambda p:[0,.1,-1],8,mat='moss',curl=.12,jit=.15)
    for i in range(9):y=-.9+i*.22;x=.4*math.sin(i*2.3);o+=shroomy(g('spine',.5,(x,y,.62-.12*abs(x))),.05+.02*(i%3),'spine' if abs(y)<.35 else ('chest' if y<0 else 'body'))
    return o
def shroomy(p,r,b):return [lathe([(r,0),(r*.92,r*.35),(r*.5,r*.8),(0,r*.95)],11,'#b5552f',bone=b,mat='skin').tr(p),cyl(r*.3,r*1.1,7,'#d9cfb8',bone=b,mat='skin').tr(np.array(p)-[0,0,r])]
exec(open('/tmp/sp.py').read()) if not os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)),'special.py')) else exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'special.py')).read())
def boss2():
    def x(B,k,body):
        H=H_(B,k);o=branchy(H,k,18,'#3f3122',L=.5,r=.032)+barkplates(body,1100,'#35281a',3,k*.9)+eyes(B,k*1.15,'#ffb347',.03,-.1,.016,.013);q=np.random.default_rng(6)
        for b,of,r,n in(('chest',(0,.12,.18),(.34,.2,.15),240),('clav.L',(.1,.0,.07),(.17,.17,.12),110),('clav.R',(-.1,.0,.07),(.17,.17,.12),110),('head',(0,.05,.17),(.18,.17,.1),120),('hips',(0,.1,.05),(.2,.12,.1),80)):l=leaves(at(B,b,np.array(of)*k),np.array(r)*k,n,.075*k,'#1f361a','#5d8030',n);l.bone=b;o.append(l)
        o+=[ell(np.array((.085,.06,.1))*k,'#ff8a2a',14,10,bone='chest',glow=True).tr(at(B,'chest',np.array((0,-.1,0))*k))]+[tube([at(B,'chest',np.array((s*.0,-.165,z))*k),at(B,'chest',np.array((s*.09,-.15,z+.012))*k),at(B,'chest',np.array((s*.17,-.08,z+.03))*k)],[.017*k,.016*k,.012*k],'#33271a',7,bone='chest',mat='bark') for s in(-1,1) for z in(-.1,-.045,.01,.065)]
        for i in range(16):a=q.uniform(0,6.28);p=at(B,'chest',np.array([.26*math.cos(a),.17*math.sin(a),q.uniform(-.12,.12)])*k);d=np.array([math.cos(a),math.sin(a),0]);o.append(tube([p,p+d*.2+[0,0,-.4],p+d*.14+[0,0,-1.0],p+d*.3+[0,0,-1.5]],[.06,.045,.03,.004],'#5f4c35',6,bone='chest',mat='bark'))
        for s,x_ in(('L',1),('R',-1)):
            for j in(-1.5,-.5,.5,1.5):r0=at(B,'fing.'+s,(0,j*.03*k,0),0);o.append(tube([r0,r0+np.array([0,j*.012,-.09])*k,r0+np.array([-x_*.03,j*.015-.03,-.2])*k],[.022*k,.017*k,.004],'#33271a',6,bone='fing.'+s,mat='bark'))
        for i in range(12):b=['chest','armU.L','armU.R','legU.L','legU.R','spine'][i%6];o+=shroomy(at(B,b,np.array([(.2 if b in('chest','spine') else .08)*(-1)**i,-.06,q.uniform(-.1,.1)])*k),.07+.05*q.random(),b)
        return o
    mob_h('boss2',4.6,1.42,1.33,.76,.42,1.08,dict(skin='#4b3b29',top='#54432f',pants='#3f3122',sleeve='#4b3b29',boots='#3a2d1e'),{a:'bark' for a in('skin','top','pants','sleeve','boots')},'brute',x,nz=.05,fingers=0,vox=.019,ratio=.36)
def boss3():
    def x(B,k,body):
        H=H_(B,k);q=np.random.default_rng(5);o=[bell(.98,'#6a8a68',bone='head').tr(H+[0,.0,-.3]),torso(B,[(.52,-.03),(.6,.0),(.6,.05),(.52,.08)],'#8a9a62','head',(1,1,1),H-at(B,'head',t=0)+[0,0,-.28],22,'metal',base='head'),bell(.92,'#8a6a38',bone='hand.R').tr(at(B,'hand.R',(0,-.12,-1.25))),tube([at(B,'hand.R'),at(B,'hand.R',(0,-.08,-.35)),at(B,'hand.R',(0,-.12,-.42))],[.05]*3,'#3b3026',8,bone='hand.R',mat='leather')]
        o+=[ell(.062,'#b6ff7a',9,7,bone='head',glow=True).tr(H+[s*.13,-.42,-.1]) for s in(-1,1)]+furcover(body,lambda p:True,420,.55,.05,'#223018','#5d7a34',lambda p:[0,-.05,-1],4,mat='leaf',curl=.15)+rag(B,k,'#2f3b28',.0,.62,26,mat='leaf',r=.24,seed=7)
        for j in range(3):
            for i in range(18):
                a=i/18*6.28;p=at(B,'chest',np.array([.24*math.cos(a),.18*math.sin(a),.12-.11*j+.05*math.sin(a*2+j)])*k);o.append(lathe([(.075,-.035),(.1,0),(.075,.035),(.05,.0)],9,'#6a4a38',cap=False,bone='chest',mat='rusty').tr((0,0,0),(90 if i%2 else 0,0,0),(1,1,1.3)).tr(p,(0,0,D(a))))
        for i in range(70):
            j=q.integers(0,len(body.v));w=max(body.w[j],key=body.w[j].get);o.append(ell(q.uniform(.03,.1),['#a39f88','#8b8a72','#c2bfa8'][i%3],8,6,bone=w,mat='stone').tr(body.v[j]))
        return o
    mob_h('boss3',4.2,1.3,1.28,.8,.46,1.12,dict(skin='#64806f',top='#4f6a5c',pants='#3a4437',sleeve='#5b7566',boots='#4f6a5c'),dict(top='skin',sleeve='skin',boots='skin'),'brute',x,nz=.02,vox=.019,ratio=.34)
def boss5():
    def x(B,k,body):
        H=H_(B,k);q=np.random.default_rng(8);o=furcover(body,lambda p:p[2]>2.6 and p[2]<4.55 and not(p[1]<H[1] and abs(p[0])<.3 and p[2]>4.2),700,.34,.07,'#b9c8d2','#ffffff',lambda p:[np.sign(p[0])*.2,.05,-1],5,curl=.35)
        o+=[tube([H+np.array(p)*k for p in((s*.08,.0,.07),(s*.2,.02,.1),(s*.3,-.02,.2),(s*.31,-.1,.34),(s*.24,-.17,.46))],[.052*k,.047*k,.036*k,.022*k,.003],'#cfe8f2',12,bone='head',mat='ice') for s in(-1,1)]+eyes(B,k*1.08,'#dff8ff',.034,-.107,.018,.013)
        bd=[(q.uniform(-1.1,1.1),q.uniform(-.1,-.04)) for _ in range(150)];o+=[tufts([H+np.array([.07*math.sin(a),-.02-.08*math.cos(a),z])*k for a,z in bd],[[math.sin(a),-math.cos(a),-.2]for a,z in bd],[[.15*math.sin(a),-.3,-1]for a,z in bd],.3*k,.022*k,'#cfdde6','#ffffff','jaw',q,jit=.14,curl=.2)]
        for i in range(46):
            j=q.integers(0,len(body.v));w=max(body.w[j],key=body.w[j].get);p=body.v[j]
            if p[2]>3.4 and abs(p[0])>.5 or p[2]<1.2:o.append(cone(q.uniform(.06,.14),q.uniform(.25,.8),'#a8e4ff',6,bone=w,smooth=False,glow=i%5==0,mat='ice').tr(p,(q.uniform(-60,30),np.sign(p[0])*q.uniform(10,60),0)))
        zs=at(B,'spine',t=0)[2];o+=scales(.02,.17*k*1.3,.13*k*1.2,zs-.25,zs+.55,6,18,.26,.27,'#8f7a4a','spine',tilt=6)+rag(B,k,'#4a3a30',.0,.42,22,mat='leather',r=.21,seed=3)
        h=at(B,'hand.R');o+=[tube([h+[0,1.,.0],h+[0,-2.4,.0]],[.075,.07],'#4b382a',10,bone='hand.R',mat='planks>'),Part([(0,-1.7,.12),(0,-2.35,.12),(0,-2.75,1.05),(0,-2.05,1.3),(0,-1.35,1.05)]+[(s*.1,-2.03,.35) for s in(-1,1)]+[(s*.08,-2.05,.1) for s in(-1,1)],[(0,5,1),(1,5,2),(2,5,3),(3,5,4),(4,5,0),(1,6,0),(2,6,1),(3,6,2),(4,6,3),(0,6,4)],'#a8e4ff',bone='hand.R',smooth=False,mat='ice').tr(h)]+[strap([h+[.075*math.cos(a),y,.075*math.sin(a)] for a in np.linspace(0,6.28,9)],'#b5803f',.014,'hand.R','metal') for y in(-1.8,-1.4,-.5,.5)]+[bell(.3,'#b5803f',bone='hand.R').tr(h+[0,.95,-.42])];return o
    mob_h('boss5',5.2,1.35,1.18,.86,.28,1.1,dict(skin='#86a6ba',top='#6d8da3',pants='#4a5a68',sleeve='#7f9fb3',boots='#6f5a48'),dict(top='skin',sleeve='skin',boots='leather'),'brute',x,nz=.025,vox=.019,ratio=.34)
ALL=dict(player=player,husk=husk,wood=wood,drowned=drowned,hazmat=hazmat,echo=echo,brute=lambda:brute('brute','#b9c4ca','#8fa3ad','#6fd8ff'),brute2=lambda:brute('brute2','#12141d','#0e0f16','#9fd8ff',3.0,True,'#3a4058'),
 deer=lambda:beast('deer',1.15,1.0,dict(w=.085,neck=.4,nup=.4,head=.29,hdrop=.45,tail=.14,ew=.26,ruff=.8),'#8a5c38','#cbb08a','#b58a5c','deer',antler(.62,'#d6c7a4'),.0165,.36,650,.045,.014,hoof=True,leg=.026,body=(.135,.18),hd=(.058,.075),snout=.62,dark='#6b4529'),
 hare=lambda:beast('hare',.36,.2,dict(w=.035,neck=.05,nup=.06,head=.11,hdrop=.3,tail=.05,ew=.13),'#94795a','#d8c9ae','#bda37e','hop',None,.0085,.45,420,.032,.009,leg=.012,body=(.06,.075),hd=(.036,.042),snout=.7),
 boar=lambda:beast('boar',1.05,.62,dict(w=.1,neck=.2,nup=.0,head=.36,hdrop=.42,tail=.2,ew=.3,sq=.8,ruff=1.4),'#46332580'[:7],'#6b513b','#7a5c42','boar',boarx,.019,.36,1000,.085,.018,hoof=True,leg=.034,body=(.175,.21),hd=(.09,.105),snout=.62,dark='#33251b'),
 wolf=lambda:beast('wolf',1.05,.74,dict(w=.085,neck=.25,nup=.17,head=.29,hdrop=.3,tail=.44,ew=.33,bush=2.,ruff=1.5),'#4a4b50','#a5a29b','#8f8f90','dog',None,.0175,.36,1150,.085,.02,'#ffd45a',True,leg=.03,body=(.12,.165),hd=(.07,.075),snout=.52,dark='#34353a'),
 wolf2=lambda:beast('wolf2',1.25,.86,dict(w=.1,neck=.28,nup=.18,head=.33,hdrop=.3,tail=.48,ew=.33,bush=2.1,ruff=1.8),'#b9c9d3','#e8f0f4','#ffffff','dog',crys('#a8e4ff',26,1.),.02,.36,1300,.11,.025,'#6fd8ff',True,leg=.036,body=(.145,.195),hd=(.082,.088),snout=.52,dark='#93aab8'),
 bear=lambda:beast('bear',1.5,1.0,dict(w=.17,neck=.3,nup=.06,head=.38,hdrop=.28,tail=.1,ew=.42,sq=.7,ruff=1.2),'#3d2a1c','#6b4c33','#6e4c31','bear',None,.029,.36,1700,.12,.032,leg=.068,body=(.27,.31),hd=(.135,.14),snout=.55,dark='#2c1e14'),
 toad=lambda:beast('toad',.62,.38,dict(w=.17,neck=.06,nup=.03,head=.24,hdrop=.1,tail=.04,ew=.05,sq=1.3),'#5c6c3c','#b9bd86','#7f8f4a','hop',toadx,.019,.4,0,leg=.036,body=(.2,.15),hd=(.15,.1),snout=.85,mat='skin'),
 spider=lambda:spider('spider',.8,'#3a302a','#251e1a','#ff4a3c',False),probe=lambda:spider('probe',1.),wisp=lambda:floater('wisp','wisp'),shard=lambda:floater('shard','shard'),
 boss1=lambda:beast('boss1',2.9,2.45,dict(w=.26,neck=.95,nup=.8,head=.74,hdrop=.42,tail=.4,ew=.22,ruff=2.),'#5a4028','#9a8460','#8a6a44','elk',boss1x,.052,.42,1800,.22,.05,'#ffe28a',True,hoof=True,leg=.085,body=(.42,.52),hd=(.165,.2),snout=.6,dark='#3f2c1c'),
 boss2=boss2,boss3=boss3,boss4=lambda:spider('boss4',3.1,'#5d646b','#34393e','#5ff0dd',True,True),boss5=boss5,boss6=boss6,bird=bird)
if __name__=='__main__':
    for n in (sys.argv[1:] or ALL):ALL[n]();print('OK',n,flush=True)
