import sys;sys.path.insert(0,__file__.rsplit('/',1)[0])
from mk import *
from creatures import bell
M={}
def prop(f):M[f.__name__]=f;return f
U=lambda a,b:rng.uniform(a,b)
def trunk(h,r,c,bend=.15,seg=7,top=.35,roots=True,c2=None):
    """ствол начинается точно в нуле, у земли расширяется; корни выходят из самого ствола и уходят в землю"""
    b0=bend*h*.12;ax=lambda t:np.array([bend*math.sin(t*2.2)*h*.25,bend*math.cos(t*1.7)*h*.12-b0,h*t]);pts=[ax(t) for t in np.linspace(0,1,6)];rs=[r*(1-(1-top)*i/5) for i in range(6)]
    T=[-.05/h,.018,.05,.10]+[.2,.4,.6,.8,1.] if roots else list(np.linspace(0,1,6));fl=lambda t:1+.62*max(0,1-max(0,t)/.10)**2 if roots else 1
    o=[tube([ax(t) for t in T],[r*(1-(1-top)*max(0,t))*fl(t) for t in T],c,max(seg,8) if roots else seg)]
    if c2:o[0].speck(c2,.18)
    if roots:
        n=6 if r>.18 else 5
        for i in range(n):
            a=i/n*6.283+U(-.28,.28);d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0])*U(-.5,.5)*r;L=U(2.5,3.7)*r
            o.append(tube([d*r*.55+[0,0,r*2.0],d*r*1.18+[0,0,r*.95],d*r*1.75+s*.3+[0,0,r*.34],d*L*.82+s*.7+[0,0,r*.06],d*L+s+[0,0,-.09]],[r*.42,r*.46,r*.36,r*.22,r*.06],c,6))
    return o,pts
def birch(h=6.2,s=1,c1='#5d7a2c',c2='#b4c254'):
    o,p=trunk(h,.16,'#d9d5c8',.22,7,.3,True,'#2d2a27')
    for i in range(7):
        a=i*2.4;z=h*(.5+.07*i);b=p[min(5,int(z/h*5))]*[1,1,0]+[0,0,z];d=np.array([math.cos(a),math.sin(a),.45])*(1.25-.1*i);o.append(tube([b,b+d*.6,b+d],[.05,.035,.01],'#c9c4b5',5));o.append(leaves(b+d*1.0,(.85,.85,.62),230,.17,c1,c2,s*10+i,.2))
    o.append(leaves(p[-1]+[0,0,.1],(.8,.8,.75),220,.17,c1,c2,s*10+9,.2));return o
@prop
def tree_birch():return birch()
@prop
def tree_birch2():return birch(5.2,3,'#7a6a22','#dba93c')
@prop
def tree_oak():
    o,p=trunk(4.4,.34,'#54412f',.2,9,.55)
    for i in range(8):
        a=i*2.4;z=2.4+.27*i;b=np.array([p[3][0],p[3][1],z]);d=np.array([math.cos(a),math.sin(a),.55])*(2.-.12*i);o.append(tube([b,b+d*.55,b+d],[.13,.09,.03],'#54412f',5));o.append(leaves(b+d*1.05,(1.15,1.15,.8),300,.2,'#35511f','#86a03c',40+i))
    o.append(leaves([p[-1][0],p[-1][1],5.2],(1.3,1.3,.9),330,.2,'#3b5822','#93ab43',49));return o
def bough(base,dirv,L,w,droop,c1,c2,snow=None,tw=7,q=None):
    """еловая лапа: ось и два ряда веточек, хвоя свисает"""
    q=q or rng;v=[];f=[];nn=[];cc=[];d=np.array(dirv,float);d/=np.linalg.norm(d);s=np.array([-d[1],d[0],0]);s/=np.linalg.norm(s)+1e-9;a1,a2,sn=lin(c1),lin(c2),lin(snow or c2)
    P=lambda t:np.array(base)+d*L*t+np.array([0,0,-droop*L*t*t+.10*L*t])
    def col(t,e):
        k=np.clip(.25+.55*t+e+q.uniform(-.14,.14),0,1);c=a1*(1-k)+a2*k
        return sn*q.uniform(.9,1.05) if snow and q.random()<.62*(.45+t) else c
    for i in range(tw):
        t=.1+.86*i/(tw-1);p=P(t);pn=P(min(1,t+.12));ax=pn-p;l=w*(1.02-t)**.62*q.uniform(.82,1.18)+.05*L
        for sg in(-1,1):
            tip=p+s*sg*l+d*l*.62+np.array([0,0,-l*q.uniform(.16,.34)]);b0=p-ax*.32;b1=p+ax*.75;m=(p+tip)/2+np.array([0,0,l*.1]);w_=ax*.55;o=len(v);v+=[b0,b1,m-w_*.8,m+w_*.75,tip];nn+=[(d*.3+[0,0,1])]*2+[s*sg*.4+[0,0,.9]]*2+[s*sg*.6+[0,0,.7]];cc+=[col(t,-.2)*.7,col(t,-.2)*.7,col(t,0),col(t,0),col(t,.22)*1.1];f+=[(o,o+1,o+3,o+2) if sg>0 else (o+1,o,o+2,o+3),(o+2,o+3,o+4) if sg>0 else (o+3,o+2,o+4)]
    o=len(v);v+=[P(.86)-s*w*.1,P(.86)+s*w*.1,P(1.12)];nn+=[[0,0,1.]]*3;cc+=[col(.9,0),col(.9,0),col(1,.25)*1.1];f.append((o,o+1,o+2));R_=Part(v,f,'#fff',n=np.array(nn),mat='leaf');R_.c=np.clip(np.array(cc),0,1);return R_
def conifer(h,r,n,c1,c2,snow=None,bare=0.):
    q=np.random.default_rng(int(h*100));o,p=trunk(h,.2 if h>6 else .15,'#4a382a',.04,9,.14);z0=h*(bare+.1*(1-bare));m=int(n*1.75)
    if bare:o+=[tube([[0,0,h*z],[.3*math.cos(z*40),.3*math.sin(z*40),h*z+.05]],[.03,.008],'#4a382a',5) for z in np.linspace(.12,bare,7)]
    for i in range(m):
        t=i/(m-1);z=z0+(h-z0)*(.0+.95*t);R=r*(1-t)**.78+.14;k=max(5,int(11*(1-t*.55)))
        for j in range(k):
            a=(j+.5*(i%2)+q.uniform(-.18,.18))/k*6.283;l=R*q.uniform(.84,1.12);up=.05+.5*t*t;o.append(bough([0,0,z],[math.cos(a),math.sin(a),up],l,l*.36,.34*(1-t*.75),c1,c2,snow,6 if l>.8 else 4,q))
    o+=[bough([0,0,h*.95],[math.cos(a),math.sin(a),2.6],.42,.1,0,c1,c2,snow,3,q) for a in(0,2.1,4.2)];return o
@prop
def tree_spruce():return conifer(8.5,1.9,9,'#1f3524','#3f6440')
@prop
def tree_spruce2():return conifer(6.2,1.5,7,'#22392a','#4a6f45')
@prop
def tree_pine():return conifer(10.5,1.7,6,'#2f4a2c','#5f8148',None,.42)
@prop
def tree_snow():return conifer(7.6,1.8,8,'#2b4347','#4c6a68','#e6eef2')
@prop
def tree_snow2():return conifer(5.2,1.35,6,'#2b4347','#4c6a68','#e6eef2')
def bare(h,r,c,n=9,seed=1,char=None):
    o,p=trunk(h,r,c,.3,7,.3)
    q=np.random.default_rng(seed)
    for i in range(n):
        z=h*q.uniform(.38,.95);b=np.array([np.interp(z/h,np.linspace(0,1,6),[k[0] for k in p]),np.interp(z/h,np.linspace(0,1,6),[k[1] for k in p]),z]);a=q.uniform(0,6.28);L=q.uniform(.6,1.5)*(1.25-z/h)*1.4;d=np.array([math.cos(a),math.sin(a),q.uniform(.2,.9)])*L;m=b+d*.5+[0,0,-.05];e=b+d
        o.append(tube([b,m,e],[r*.36,r*.24,.01],c,5));o.append(tube([m,m+np.array([d[1],-d[0],d[2]])*.45],[r*.18,.006],c,4))
    if char:
        for x in o:x.grad(char,0,h*.7)
    return o
@prop
def tree_dead():return bare(4.6,.2,'#6b6257',10,2)
@prop
def tree_burn():return bare(5.0,.22,'#2b2726',8,5,'#171515')
@prop
def tree_burn2():return bare(2.6,.26,'#2b2726',3,6,'#171515')
@prop
def tree_willow():
    o=bare(4.6,.3,'#4a4436',8,9)
    for i in range(110):
        a=U(0,6.28);r=U(.6,1.95);t=np.array([r*math.cos(a),r*math.sin(a),U(3.4,4.7)-r*.3]);L=U(1.2,2.5);w=.05
        P=Part([t+[-w,0,0],t+[w,0,0],t+[w*.8,.05,-L*.6],t+[0,.1,-L],t+[-w*.8,.05,-L*.6]],[(0,1,2,3,4)],'#5d6f3c',n=np.array([[math.cos(a),math.sin(a),.5]]*5));P.grad('#83914f',t[2]-L,t[2]);o.append(P)
    o.append(leaves([0,0,4.3],(1.7,1.7,.7),420,.18,'#3b4a27','#7c8c48',5,.4));return o
@prop
def bush():return [leaves([0,0,.35],(.6,.55,.42),300,.13,'#35501f','#83a041',1)]
@prop
def bush_berry():return [leaves([0,0,.4],(.62,.58,.45),300,.12,'#2f4c22','#6d9142',2)]+[ell(.05,'#d23a4a',6,4,glow=False).tr((.58*math.cos(a)*math.cos(e),.55*math.sin(a)*math.cos(e),.42+.44*math.sin(e))) for a,e in [(i*2.4,.1+.09*(i%9)) for i in range(20)]]
@prop
def bush_snow():return [leaves([0,0,.3],(.5,.5,.36),220,.12,'#50666a','#e8f0f3',7)]+[ell(.045,'#7fd4ff',6,4,glow=True).tr((.48*math.cos(i*2.4),.48*math.sin(i*2.4),.25+.04*i)) for i in range(9)]
def fronds(n,L,w,c1,c2,up=.6,seg=4,curl=.7):
    o=[]
    for i in range(n):
        a=i/n*6.283+U(-.2,.2);d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);v=[];f=[];l=L*U(.75,1.15)
        for j in range(seg+1):
            t=j/seg;p=d*l*t*.8+np.array([0,0,l*(up*t*1.5-curl*t*t)]);ww=w*math.sin(math.pi*min(.97,t*.85+.12));v+=[p-s*ww,p+[0,0,ww*.4],p+s*ww]
        for j in range(seg):
            for k in(0,1):f.append((j*3+k,j*3+k+3,j*3+k+4,j*3+k+1))
        P=Part(v,f,c1,n=np.array([d*.4+[0,0,.9]]*len(v)));P.grad(c2,0,L*.5);o.append(P)
    return o
@prop
def fern():return fronds(9,.75,.12,'#2f4a22','#7c9d45')
@prop
def reed():
    o=[]
    for i in range(12):
        x,y=U(-.3,.3),U(-.3,.3);h=U(1.0,1.8);b=U(-.15,.15);o.append(tube([(x,y,0),(x+b*.4,y,h*.6),(x+b,y,h)],[.018,.014,.008],'#8a8a4c',4))
        if i%2==0:o.append(cyl(.035,.22,6,'#5a3d25').tr((x+b*.9,y,h-.15)))
    return o+fronds(8,1.0,.035,'#5f7038','#9aa356',1.1,4,.5)
def grass(c1,c2,n=9,h=.42,sp=.28,w=.03):
    o=[]
    for i in range(n):
        x,y=U(-sp,sp),U(-sp,sp);H=h*U(.6,1.2);a=U(0,6.28);dx,dy=math.cos(a)*w,math.sin(a)*w;bx,by=U(-.12,.12),U(-.12,.12)
        P=Part([(x-dx,y-dy,0),(x+dx,y+dy,0),(x+dx*.7+bx*.4,y+dy*.7+by*.4,H*.55),(x+bx,y+by,H),(x-dx*.7+bx*.4,y-dy*.7+by*.4,H*.55)],[(0,1,2,3,4)],c1,n=np.array([[0,0,1.]]*5));P.grad(c2,0,H);o.append(P)
    return o
def tuft7(L,W,H,lean=.30,sp=.10):
    """кустик: снимки травы крест-накрест, края отклонены наружу. L: какой снимок на каждой карточке"""
    o=[];n=len(L)
    for i,k in enumerate(L):
        a=i*math.pi/n+U(-.2,.2);s=np.array([math.cos(a),math.sin(a),0]);f=np.array([-s[1],s[0],0])*(1 if i%2 else -1);c=np.array([U(-sp,sp),U(-sp,sp),0]);w=W*U(.9,1.1);h=H*U(.88,1.12);v=[];uv=[]
        for t in(0,.45,1.):
            for j in(-.5,.5):v.append(c+s*w*j+f*(lean*h*t**1.5+.02)+np.array([0,0,h*t*(1-.08*t)]));uv.append((.5+j*.99,1-t*.99))
        P=Part(v,[(0,1,3,2),(2,3,5,4)],'#ffffff',jit=0,n=np.array([f*.6+[0,0,1.]]*6),mat='leaf');P.rp=np.c_[np.array(uv),[k]*6];o.append(P)
    return o
@prop
def g_meadow():return tuft7((0,1,0),.86,.60)
@prop
def g_dry():return tuft7((3,3),.7,.55)
@prop
def g_moss():return tuft7((2,2),.62,.46,.35)
def flower(c,c2):
    o=[]
    for i in range(5):
        x,y=U(-.3,.3),U(-.3,.3);h=U(.25,.45);o.append(tube([(x,y,0),(x+.02,y,h)],[.01,.008],'#5f7f35',4))
        for j in range(5):
            a=j/5*6.28;o.append(Part([(x+.02,y,h),(x+.02+.05*math.cos(a-.5),y+.05*math.sin(a-.5),h+.02),(x+.02+.09*math.cos(a),y+.09*math.sin(a),h+.01),(x+.02+.05*math.cos(a+.5),y+.05*math.sin(a+.5),h+.02)],[(0,1,2,3)],c,n=np.array([[0,0,1.]]*4)))
        o.append(ell(.022,c2,5,4).tr((x+.02,y,h+.02)))
    return o
@prop
def flower1():return flower('#e9e4f2','#e8b93a')
@prop
def flower2():return flower('#7b6fd0','#f0e6a0')
@prop
def flower3():return flower('#d8584a','#3a2a20')
@prop
def herb():return fronds(7,.38,.05,'#4f7a3a','#a5c46a',1.,3)+[ell((.05,.05,.03),'#f2efe0',7,4).tr((.1*math.cos(i*2.1),.1*math.sin(i*2.1),.36+.03*i)) for i in range(5)]
def shroom(c,s=1,glow=False,n=4):
    o=[]
    for i in range(n):
        x,y=U(-.16,.16)*s,U(-.16,.16)*s;h=U(.1,.22)*s;o+=[cyl(.025*s,h,6,'#d9cfb8',.02*s).tr((x,y,0)),lathe([(.085*s,0),(.08*s,.03*s),(.045*s,.07*s),(.0,.085*s)],9,c,glow=glow).tr((x,y,h-.01))]
    return o
@prop
def mushroom():return shroom('#b5552f')
@prop
def mushroom_blue():return shroom('#59b8ff',1.3,True)
@prop
def rock1():return [rock(.75,'#7d7f7c',3,.35,(1.1,1,.8),1,'#5f7440')]
@prop
def rock2():return [rock(1.25,'#75787a',3,.4,(1,1.2,.95),2,'#5f7440'),rock(.5,'#7d7f7c',1,.35,(1,1,.8),9,'#5f7440').tr((1.1,.5,0))]
@prop
def rock3():return [rock(2.1,'#6c7072',4,.45,(1.2,1,1.25),3,'#5a6e3e'),rock(1.1,'#75787a',3,.4,(1,1,.9),5,'#5f7440').tr((1.8,-.7,0)),rock(.7,'#7d7f7c',1,.4,(1,1,.8),6,'#5f7440').tr((-1.7,.9,0))]
@prop
def rock_snow():return [rock(1.4,'#66757f',3,.42,(1.1,1,.95),4,'#eef4f7'),rock(.6,'#66757f',1,.35,(1,1,.8),9,'#eef4f7').tr((1.2,.6,0))]
@prop
def rock_ash():return [rock(1.3,'#3a3637',3,.5,(1.1,1,1.1),8),rock(.6,'#454041',1,.4,(1,1,.8),9).tr((1.1,-.6,0))]
def ore(c,base='#6d6f6e',glow=False,seed=11,spiky=False):
    o=[rock(.95,base,3,.35,(1.1,1,.85),seed)]
    for i in range(13):
        a=i*2.4;e=.15+.09*i;d=np.array([math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)]);p=d*[.98,.9,.76]
        o.append(cone(.09,U(.25,.6),c,5,glow=glow,smooth=False).tr(p*.85,(-d[1]*70,d[0]*70,0)) if spiky else rock(U(.13,.24),c,1,.3,(1,1,1),i,glow=glow).tr(p*.93))
    return o
@prop
def ore_copper():return ore('#b8683a')
@prop
def ore_tin():return ore('#c9ccd4','#565a5c',False,12)
@prop
def ore_iron():return ore('#8a3b22','#4a4234',False,13)
@prop
def ore_crystal():return ore('#6ff0e0','#2e3a3e',True,14,True)
@prop
def ore_star():return ore('#cfe6ff','#4a5a6a',True,15)
@prop
def ice_spike():return [cone(U(.2,.45),U(1.2,3.),'#9fd4ea',6,smooth=False).tr((U(-.6,.6),U(-.6,.6),-.1),(U(-16,16),U(-16,16),0)) for i in range(6)]
@prop
def crystal_big():return [cone(U(.18,.4),U(1.5,3.6),'#5ff0dd',5,smooth=False,glow=i%2==0).tr((U(-.6,.6),U(-.6,.6),-.1),(U(-24,24),U(-24,24),0)) for i in range(7)]
@prop
def p_branch():return [tube([(-.4,0,.05),(0,.05,.07),(.42,-.03,.05)],[.04,.035,.015],'#6b5239',5),tube([(0,.05,.07),(.15,.25,.08)],[.025,.008],'#6b5239',5)]
@prop
def p_stone():return [rock(.17,'#8a8c89',1,.3,(1.1,1,.7),1).tr((0,0,.07)),rock(.11,'#7a7c7a',1,.3,(1,1,.7),2).tr((.2,.1,.04))]
@prop
def p_flint():return [rock(.13,'#3a3d44',1,.5,(1.3,.7,.6),3).tr((0,0,.06)),rock(.1,'#565a63',1,.5,(1.2,.7,.6),4).tr((.16,.08,.04))]
@prop
def log():return [cyl(.15,1.1,9,'#5f4a35').tr((-.55,0,.15),(0,90,0)),cyl(.12,1.105,9,'#c9a878').tr((-.553,0,.15),(0,90,0))]
# ---- постройки, клетка 2 м, стена 2.4 ----
WD=['#7a5c3e','#6d5137','#866747','#735539']
def planks(x0,x1,z0,z1,y=0,t=.09,vert=True,w=.25,skirt=0):
    o=[]
    if vert:
        n=round((x1-x0)/w)
        for i in range(n):o.append(box(((x1-x0)/n-.012,t+U(0,.02),z1-z0+skirt+U(-.03,.03)),WD[int(U(0,4))],.015).tr((x0+(i+.5)*(x1-x0)/n,y,(z0+z1-skirt)/2)))
    else:
        n=round((z1-z0)/w)
        for i in range(n):o.append(box((x1-x0,t+U(0,.02),(z1-z0)/n-.012),WD[int(U(0,4))],.015).tr(((x0+x1)/2,y,z0+(i+.5)*(z1-z0)/n)))
    return o
POST='#5a4330'
def frame(skirt=1.5):return [box((.17,.17,2.45+skirt),POST,.02).tr((x,0,(2.45-skirt)/2)) for x in(-1,1)]+[box((2,.15,.15),POST,.02).tr((0,0,2.36))]
@prop
def b_floor():return [box((.245,1.99,.1),WD[int(U(0,4))],.012).tr((-.875+.25*i,0,-.05)) for i in range(8)]+[box((.16,.16,1.6),POST).tr((x,y,-.85)) for x in(-.9,.9) for y in(-.9,.9)]
@prop
def b_wall():return frame()+planks(-.92,.92,0,2.3,0,.09,True,.25,.5)
@prop
def b_window():return frame()+planks(-.92,.92,0,.9,0,.09,True,.25,.5)+planks(-.92,-.4,.9,2.3)+planks(.4,.92,.9,2.3)+planks(-.4,.4,1.75,2.3)+[box((.86,.13,.07),POST).tr((0,0,z)) for z in(.92,1.75)]+[box((.05,.05,.85),POST).tr((0,0,1.33))]
@prop
def b_doorway():return frame()+planks(-.92,-.55,0,2.3,0,.09,True,.2,.5)+planks(.55,.92,0,2.3,0,.09,True,.2,.5)+planks(-.55,.55,2.05,2.3,0,.09,False)
@prop
def b_door():return [p.tr((.54,0,0)) for p in planks(-.53,.53,.02,2.03,0,.07)+[box((1.,.05,.12),POST).tr((0,-.06,z)) for z in(.4,1.65)]+[ell(.04,'#b98a3a',6,4).tr((.42,-.1,1.))]]
@prop
def b_half():return [box((.17,.17,2.6),POST,.02).tr((x,0,-.25)) for x in(-1,1)]+planks(-.92,.92,0,1.0,0,.09,True,.25,.5)+[box((2,.18,.1),POST,.02).tr((0,0,1.04))]
@prop
def b_roof():
    o=[]
    for i in range(8):
        for j in range(4):o.append(box((.27,.58,.06),['#6b4f33','#5d452d','#775a3b','#64573a'][int(U(0,4))],.01).tr((-.875+.25*i,-.75+.5*j,2.52+.02*j%2+U(0,.03)),(6,0,U(-2,2))))
    return o+[box((2,.12,.12),POST).tr((0,y,2.42)) for y in(-.95,.95)]+[ell((.2,.14,.03),'#6b7f3d',7,4).tr((U(-.8,.8),U(-.8,.8),2.59)) for _ in range(5)]
@prop
def b_pillar():return [box((.24,.24,4),POST,.03).tr((0,0,.45)),box((.34,.34,.12),'#6d5137',.03).tr((0,0,2.36))]
@prop
def b_palisade():return [lathe([(.13,-1.4),(.13,1.9),(.1,2.1),(.0,2.45+.1*(i%2))],7,WD[i%4]).tr((-.875+.25*i,U(-.03,.03),0),(0,0,i*30)) for i in range(8)]+[box((2,.08,.1),POST).tr((0,-.14,1.4))]
@prop
def b_stonewall():
    o=[]
    for j in range(-2,6):
        for i in range(4):o.append(box((.5+U(-.03,.02),.42+U(-.03,.04),.39),['#7d7f7c','#6f7271','#8a8b86','#757876'][int(U(0,4))],.05).tr((-.75+.5*i+(.12 if j%2 else -.12)*(1 if abs(-.75+.5*i)<.7 else 0),0,.2+.4*j)))
    return o
@prop
def b_stairs():return [box((1.9,.5,.12),WD[i%4],.01).tr((0,-.75+.5*i,-.9+.3*i)) for i in range(4)]
@prop
def b_spikes():return [lathe([(.07,0),(.055,.9),(0,1.25)],6,WD[i%4]).tr((-.8+.4*i,.25,0),(38,0,0)) for i in range(5)]+[box((2,.1,.1),POST).tr((0,-.1,.4)),lathe([(.06,0),(.0,.9)],6,POST).tr((-.6,-.15,0),(-40,0,0)),lathe([(.06,0),(.0,.9)],6,POST).tr((.6,-.15,0),(-40,0,0))]
def fire(z,s=1.):return [flames([(0,0,z-.03*s,.78*s),(.045*s,.02*s,z-.02*s,.54*s),(-.04*s,-.03*s,z-.02*s,.50*s)])]
@prop
def b_campfire():return [rock(.15,'#777a78',1,.3,(1,1,.8),i).tr((.52*math.cos(i*.7),.52*math.sin(i*.7),.05)) for i in range(9)]+[cyl(.065,.75,6,'#4a3423').tr((.3*math.cos(a),.3*math.sin(a),.05),(0,-52,math.degrees(a))) for a in(0,1.57,3.14,4.71)]
@prop
def fx_fire():return fire(.08)
@prop
def b_workbench():return [box((1.7,.13,.09),WD[i%4],.01).tr((0,-.32+.16*i,.82)) for i in range(5)]+[box((.12,.12,.8),POST).tr((x,y,.4)) for x in(-.7,.7) for y in(-.28,.28)]+[box((1.4,.08,.1),POST).tr((0,0,.25)),box((.3,.2,.12),'#c9a878',.02).tr((-.4,.1,.92),(0,0,20)),cyl(.025,.4,6,'#7a5c3e').tr((.1,-.1,.89),(0,90,30)),box((.12,.09,.09),'#777d82',.01).tr((.12,-.09,.9),(0,0,30)),box((.45,.02,.12),'#9aa0a4').tr((.5,.15,.91),(80,0,10))]
@prop
def b_forge():return [rock(.75,'#6a6664',2,.18,(1.15,1,.9),21).tr((0,0,.3)),box((.95,.75,1.0),'#6f6a67',.08).tr((0,0,.75)),box((.5,.1,.38),'#ff7a22',0,glow=True).tr((0,-.36,.68)),lathe([(.36,0),(.26,.5),(.22,1.0)],8,'#5c5755',smooth=False).tr((0,.05,1.2)),box((.42,.2,.16),'#3d4246',.03).tr((1.0,-.2,.62)),cyl(.18,.55,8,'#6b5239').tr((1.0,-.2,0)),cone(.09,.2,'#3d4246',6).tr((1.2,-.2,.62),(0,90,0))]
@prop
def b_cauldron():return [lathe([(.12,.28),(.34,.34),(.42,.55),(.38,.78),(.42,.82)],11,'#33363a',cap=False),lathe([(.38,.7),(.0,.7)],11,'#7a8a3a',cap=False)]+[cyl(.03,1.55,5,'#5a4330').tr((.6*math.cos(a),.6*math.sin(a),0),(0,-24,math.degrees(a))) for a in(.5,2.6,4.7)]+fire(.0,.55)
@prop
def b_chest():return [box((.95,.6,.45),'#7a5c3e',.03).tr((0,0,.25)),box((.98,.63,.2),'#6d5137',.06).tr((0,0,.55))]+[box((.07,.65,.6),'#5f6468',.01).tr((x,0,.33)) for x in(-.35,.35)]+[box((.14,.05,.16),'#b98a3a',.01).tr((0,-.32,.45))]
@prop
def b_bed():return [box((1.0,2.0,.16),POST,.03).tr((0,0,.25)),box((.92,1.85,.14),'#cbbd9a',.05).tr((0,0,.38)),box((.96,1.2,.12),'#7a4a3a',.05).tr((0,-.32,.44)),box((.7,.36,.14),'#e6dcc4',.06).tr((0,.68,.5)),box((1.04,.1,.75),'#6d5137',.03).tr((0,1.0,.38)),box((1.04,.1,.45),'#6d5137',.03).tr((0,-1.0,.25))]
@prop
def b_torch():return [cyl(.04,1.5,6,'#5a4330',.05).tr((0,0,0)),lathe([(.06,1.42),(.1,1.55),(.08,1.62)],7,'#3d342c')]+[p.tr((0,0,1.55)) for p in fire(0,.5)]
@prop
def b_chair():return [box((.45,.45,.06),WD[0],.01).tr((0,0,.45)),box((.45,.06,.55),WD[1],.01).tr((0,.21,.75))]+[box((.06,.06,.45),POST).tr((x,y,.22)) for x in(-.18,.18) for y in(-.18,.18)]
@prop
def b_table():return [box((1.6,.3,.07),WD[i%4],.01).tr((0,-.3+.3*i,.76)) for i in range(3)]+[box((.09,.09,.74),POST).tr((x,y,.37)) for x in(-.65,.65) for y in(-.32,.32)]
@prop
def b_rug():return [ell((.95,.65,.02),'#7b5a3c',12,4).tr((0,0,.02)).noise(.05,4)]+[ell((.16,.28,.02),'#6d4a2f',7,4).tr((x*.72,y*.5,.02),(0,0,x*y*40)) for x in(-1,1) for y in(-1,1)]
@prop
def b_chime():return [box((.14,.14,2.3),POST,.02).tr((x*.7,0,1.15),(0,-x*5,0)) for x in(-1,1)]+[box((1.7,.16,.16),POST,.03).tr((0,0,2.25)),bell(.62,'#b5803f').tr((0,0,1.45)),box((.05,.05,.2),'#3b3026').tr((0,0,2.13)),box((.02,.4,.02),'#3b3026').tr((0,-.2,1.42))]
@prop
def b_lab():return [box((1.8,.8,.08),'#aab2b5',.02).tr((0,0,.85)),box((.5,.7,.8),'#4b555b',.03).tr((-.6,0,.42)),box((.5,.7,.8),'#4b555b',.03).tr((.6,0,.42)),box((.5,.35,.4),'#2f373c',.03).tr((-.5,.1,1.1)),box((.4,.02,.28),'#7ff5b0',0,glow=True).tr((-.5,-.09,1.12)),cone(.07,.3,'#6ff0e0',5,glow=True,smooth=False).tr((.3,.1,.89)),cyl(.05,.22,8,'#c9d6da').tr((.55,-.1,.89)),cyl(.06,.16,8,'#e0a03a').tr((.7,.12,.89)),cyl(.02,.6,5,'#888').tr((.05,.2,.89))]
@prop
def b_waystone():return [rock(.95,'#5d6468',2,.12,(.42,.28,1.5),31).tr((0,0,1.05)),lathe([(.95,-.3),(.9,.12),(.7,.16)],9,'#6c7274',smooth=False)]+[box((.05,.02,.34),'#7fd8ff',0,glow=True).tr((x,-.285+abs(x)*.1,z),(0,r,0)) for x,z,r in((0,1.7,0),(.1,1.35,40),(-.1,1.35,-40),(0,1.0,0),(.08,.75,-30))]+[bell(.3,'#b5803f').tr((0,-.0,2.45))]
@prop
def b_drill():return [box((1.,1.,.25),'#4b555b',.04).tr((0,0,.12)),cyl(.1,1.6,8,'#7d868b').tr((0,0,.2)),box((.6,.6,.45),'#c9922f',.05).tr((0,0,1.4)),ell(.08,'#ff5a3c',6,4,glow=True).tr((0,-.32,1.45))]+[tube([(x*.2,y*.2,1.3),(x*.7,y*.7,0)],[.04,.04],'#4b555b',5) for x in(-1,1) for y in(-1,1)]
@prop
def b_garden():return [box((1.9,1.9,.22),'#4a3423',.08).tr((0,0,0))]+[box((2,.08,.3),WD[i%4],.01).tr((0,(-1 if i<2 else 1)*.96,.05),(0,0,0)) if i%2==0 else box((.08,2,.3),WD[i%4],.01).tr(((-1 if i<2 else 1)*.96,0,.05)) for i in range(4)]+sum([[x.tr((-.6+.6*i,-.6+.6*j,.1)) for x in fronds(5,.32,.05,'#4f7a3a','#a5c46a',1.,3)] for i in range(3) for j in range(3)],[])
# ---- руины и места ----
@prop
def r_wall():return [q for q in M['b_stonewall']() if U(0,1)<.8 and (q.v[:,2].mean()<1.2 or U(0,1)<.5)]
@prop
def r_house():
    o=[]
    for i in range(26):
        a=i/26*6.283;x=4.2*math.cos(a);y=2.6*math.sin(a)
        if abs(y+2.6)<.35 and abs(x)<1:continue
        h=U(.3,1.5);o.append(rock(.5,['#7d7f7c','#6f7271','#666a68'][i%3],1,.25,(1,.8,h),i,'#5f7440').tr((x,y,h*.2)))
    for x in(-2.4,0,2.4):
        for y in(-1.4,1.4):
            if U(0,1)<.8:o.append(lathe([(.13,-.2),(.11,U(1.2,2.8))],7,'#4a3a2c').tr((x,y,0),(U(-9,9),U(-9,9),0)))
    o+=[box((.18,.16,4.),'#4a3a2c',.02).tr((U(-2,2),U(-1,1),.35),(80,0,U(0,180))) for _ in range(3)];return o
@prop
def r_boat():
    o=[]
    for s in(-1,1):
        for j in range(4):
            pts=[(s*(.25+.3*j)*math.sin(math.pi*(t*.92+.04))**.6,-3.4+6.8*t,.12+.26*j+(abs(t-.5)*2)**3*.9) for t in np.linspace(0,1,9)]
            if s==1 and j==3:pts=pts[:5]
            o.append(tube(pts,[.1]*len(pts),WD[j],4))
    for i in range(7):y=-2.4+.8*i;o.append(tube([(-.95,y,.8),(0,y,.05),(.95,y,.8)],[.05]*3,POST,5))
    o+=[tube([(0,-3.5,.8),(0,-4.,1.7),(.05,-3.8,2.4),(.0,-3.45,2.5)],[.12,.11,.08,.05],'#5a4330',6),cyl(.09,3.4,7,POST).tr((.1,.3,.1),(16,38,0))];return o
@prop
def r_rune():return [rock(1.,'#6a7073',2,.14,(.62,.26,1.5),41,'#5f7440').tr((0,0,1.0))]+[box((.045,.02,.26),'#ffb45a',0,glow=True).tr((x,-.27+abs(x)*.12,z),(0,r,0)) for x,z,r in((-.2,1.7,0),(-.12,1.75,35),(.1,1.7,0),(.2,1.65,-35),(-.15,1.25,0),(-.05,1.3,-35),(.15,1.25,20),(-.1,.8,0),(.1,.8,35))]
@prop
def r_grave():return [rock(.5,'#6a7073',1,.15,(.7,.22,1.1),i,'#5f7440').tr((0,.75,.4)) for i in(5,)]+[ell((.45,.85,.2),'#4a3b2b',10,5).tr((0,-.1,0))]+[rock(.12,'#7d7f7c',1,.3,(1,1,.7),i).tr((.45*math.cos(i*.7),-.1+.85*math.sin(i*.7),.05)) for i in range(9)]
@prop
def r_barrow():
    o=[ell((5.,4.4,2.1),'#6f8a45',44,20,mat='moss').tr((0,.6,-.1)).noise(.35,.5)]
    for x in(-1,1):o+=[rock(.8,'#6a7073',1,.2,(.55,.5,1.5),7+x).tr((x*1.05,-3.6,.9))]
    return o+[rock(1.,'#6a7073',1,.15,(1.6,.6,.32),9).tr((0,-3.6,2.1)),box((1.5,.6,1.8),'#0c0b0b').tr((0,-3.3,.9))]
@prop
def r_circle():return [rock(1.,['#6a7073','#5e6467'][i%2],2,.18,(.5,.35,1.2+.25*(i%3)),50+i,'#5f7440').tr((7*math.cos(i/9*6.283),7*math.sin(i/9*6.283),.9),(U(-6,6),U(-6,6),i*40)) for i in range(9)]+[lathe([(1.6,-.2),(1.5,.3),(1.2,.45)],10,'#6a7073',smooth=False)]+[box((.08,.5,.03),'#ffb45a',0,glow=True).tr((.8*math.cos(i/6*6.28),.8*math.sin(i/6*6.28),.46),(0,0,i*60)) for i in range(6)]
@prop
def r_bell():return [box((.5,.5,5.5),POST,.06).tr((x*2.2,0,2.6),(0,-x*6,0)) for x in(-1,1)]+[box((5.4,.5,.5),POST,.06).tr((0,0,5.2)),bell(2.2,'#6d7f58').tr((0,0,2.6)),box((.12,.12,.5),'#3b3026').tr((0,0,4.95))]
@prop
def r_tent():
    """палатка: полотнище с провисом и складками, растяжки, колышки, лежанка"""
    H,W,L=1.78,1.42,1.72;o=[];c1,c2=lin('#6d7446'),lin('#565d38');q=np.random.default_rng(5)
    def pt(s,u,t):
        # u вдоль конька -1..1, t от конька 0 до земли 1
        z=H*(1-t)-.10*(1-u*u)*(1-t);x=s*(W*t**.92+.02);sg=.075*math.sin(math.pi*t)*(1+.35*math.cos(u*9+s));x-=s*sg*.7;z-=sg*.8;f=.018*math.sin(u*17+t*5+s*2)*t+.012*math.sin(u*31-t*9);y=u*(L+.10*t*(1 if abs(u)>.8 else 0))
        return np.array([x+s*f,y,max(.012,z+f*.5)])
    n,m=22,11
    for s in(1,-1):
        v=[];f=[];cc=[]
        for lay in(0,1):
            for i in range(n+1):
                for j in range(m+1):
                    p=pt(s,i/n*2-1,j/m)
                    if lay:p=p-np.array([s*.022,0,.014])
                    v.append(p);k=.5+.5*noise.noise(Vector((p[0]*1.4,p[1]*1.7,p[2]*2.1+s)));c=c1*k+c2*(1-k);cc.append(c*(1-.32*max(0,j/m-.72)/.28)*(.72 if lay else 1))
        N_=(n+1)*(m+1);g=lambda i,j,l=0:l*N_+i*(m+1)+j
        for i in range(n):
            for j in range(m):
                a=(g(i,j),g(i,j+1),g(i+1,j+1),g(i+1,j));d=tuple(x+N_ for x in a)[::-1];f+=[a if s>0 else a[::-1],d if s>0 else d[::-1]]
        for i in range(n):a=(g(i,m),g(i,m,1),g(i+1,m,1),g(i+1,m));f.append(a if s>0 else a[::-1])
        for i in(0,n):
            for j in range(m):a=(g(i,j),g(i,j,1),g(i,j+1,1),g(i,j+1));f.append(a if (s>0)==(i==0) else a[::-1])
        P=Part(np.array(v),f,'#fff',mat='cloth');P.c=np.array(cc);o.append(P)
        for u in(-.96,-.32,.32,.96):
            e=pt(s,u,1.);k=e+np.array([s*.26,.10*np.sign(u),0]);o+=[tube([e+[0,0,.05],k+[0,0,.10]],[.008,.008],'#c9b78c',5,mat='cloth'),tube([k+[s*.03,0,.17],k+[-s*.03,0,-.10]],[.018,.010],POST,6,mat='bark')]
        # заплата
        if s>0:
            v=[pt(s,.18+.30*i,.40+.22*j)+[.012,0,.014] for i in(0,1) for j in(0,1)];o.append(Part(v,[(0,1,3,2)],'#8a7a52',mat='cloth',smooth=False))
    # задняя стенка, приоткрытый полог
    b=[pt(-1,1,1-j/8)*[.985,.97,.99] for j in range(9)]+[pt(1,1,j/8)*[.985,.97,.99] for j in range(1,9)];o.append(Part(b+[(0,L*.985,.012)],[(i,i+1,len(b)) for i in range(len(b)-1)],'#59603a',mat='cloth',smooth=False));o.append(Part([p-np.array([0,.02,0]) for p in b]+[(0,L*.975,.012)],[(i+1,i,len(b)) for i in range(len(b)-1)],'#474d2f',mat='cloth',smooth=False))
    fl=[pt(-1,-1,t)+[0,-.01-.05*math.sin(t*9),0] for t in np.linspace(.04,1,9)];fr=[p+np.array([.16+.22*t+.05*math.sin(t*12),-.07-.10*t,0]) for p,t in zip(fl,np.linspace(0,1,9))];o.append(Part(fl+fr,[(i,i+9,i+10,i+1) for i in range(8)]+[(i+1,i+10,i+9,i) for i in range(8)],'#626a3f',mat='cloth'))
    for y in(-L-.02,L-.04):o.append(tube([(.02,y,-.10),(-.01,y,H*.5),(.0,y,H+.16)],[.042,.038,.030],POST,9,mat='bark'))
    o.append(tube([(0,-L-.12,H+.02),(0,0,H-.075),(0,L+.10,H+.02)],[.026,.024,.022],POST,8,mat='bark'))
    for y,d in((-L-.02,-1),(L,1)):o+=[tube([(0,y,H+.08),(0,y+d*.95,.06)],[.009,.009],'#c9b78c',5,mat='cloth'),tube([(0,y+d*.99,.16),(0,y+d*.90,-.10)],[.02,.011],POST,6,mat='bark')]
    # лежанка: шкура, скатка, котелок
    o+=[box((.92,1.9,.10),'#7d6a48',.045,mat='fur').tr((.36,.25,.05)),box((.86,1.25,.07),'#8a4a34',.034,mat='cloth').tr((.36,-.02,.125)),tube([(-.02,1.02,.18),(.74,1.02,.18)],[.115,.115],'#a08a5c',12,mat='cloth'),lathe([(0,0),(.10,.0),(.125,.06),(.12,.15),(.128,.16)],14,'#3a3c3e',mat='metal').tr((-.62,-.55,.01))]
    q=np.random.default_rng(2);P=[np.array([.36+q.uniform(-.46,.46),.25+q.uniform(-.95,.95),.09]) for _ in range(90)];o.append(tufts_(P,q));return o
def tufts_(P,q):
    from rig import tufts
    return tufts(P,[[0,0,1]]*len(P),[[q.uniform(-1,1),q.uniform(-1,1),.25] for _ in P],.10,.022,'#6b5636','#a68d60',None,q)
@prop
def r_skel():
    c='#d8d0ba';return [ell((.1,.12,.11),c,8,6).tr((0,-.75,.1)),ell(.025,'#1a1715',5,4).tr((.04,-.86,.12)),ell(.025,'#1a1715',5,4).tr((-.04,-.86,.12))]+[tube([(-.16,-.45+.09*i,.03),(0,-.45+.09*i,.16),(.16,-.45+.09*i,.03)],[.015]*3,c,4) for i in range(5)]+[tube([(0,-.6,.06),(0,.1,.05)],[.025,.025],c,5),tube([(.09,.1,.04),(.16,.5,.04),(.1,.9,.03)],[.03,.022,.02],c,5),tube([(-.09,.1,.04),(-.3,.4,.04),(-.12,.8,.03)],[.03,.022,.02],c,5),tube([(.18,-.5,.05),(.42,-.3,.04),(.5,.0,.03)],[.022,.018,.015],c,5),tube([(-.18,-.5,.05),(-.4,-.6,.04),(-.55,-.85,.03)],[.022,.018,.015],c,5)]
MT=['#7a8285','#6c7477','#848c8f']
@prop
def s_module():
    o=[box((6,4,.3),'#4b555b',.04).tr((0,0,0))]
    for (x,y,w,r) in((0,1.95,6,0),(-2.95,0,4,90),(2.95,0,4,90),(-2,-1.95,2,0),(2,-1.95,2,0)):
        n=int(w)
        for i in range(n):
            if U(0,1)<.1:continue
            q=[box((.98,.12,1.7+U(-.3,.3)),MT[int(U(0,3))],.03),box((.9,.14,.12),'#c9922f').tr((0,0,.45))]
            for p in q:p.tr((-w/2+.5+i,0,.95));p.tr((x,y,0),(0,0,r)) if r==0 else (p.tr((0,0,0),(0,0,r)),p.tr((x,y,0)))
            o+=q
    o+=[box((.14,.14,2.2),'#4b555b').tr((x,y,1.1)) for x in(-2.95,-1,1,2.95) for y in(-1.95,1.95) if not(abs(x)==1 and y>0)];o+=[box((.5,.08,.1),'#ff5a3c',0,glow=True).tr((0,1.85,1.7))];return o
@prop
def s_antenna():
    o=[];h=13
    for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):o.append(tube([(x*1.1,y*1.1,0),(x*.25,y*.25,h)],[.07,.04],'#8a4538',5))
    for i in range(9):
        z=i*h/9;r=1.1-.85*i/9;r2=1.1-.85*(i+1)/9
        for (a,b) in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))):o.append(tube([(a[0]*r,a[1]*r,z),(b[0]*r2,b[1]*r2,z+h/9)],[.03,.03],'#a8a29a' if i%2 else '#8a4538',4))
    return o+[lathe([(.0,0),(.7,.12),(1.15,.45)],12,'#c9ced1',cap=False).tr((.3,0,8.5),(0,70,0)),ell(.16,'#ff3a2a',7,5,glow=True).tr((0,0,h+.1))]
@prop
def s_gen():return [box((2.2,1.2,1.2),'#5a6a4c',.06).tr((0,0,.7)),box((.7,.05,.5),'#2f373c').tr((-.5,-.62,.8)),ell(.06,'#7ff5b0',6,4,glow=True).tr((.4,-.62,1.)),ell(.06,'#ff5a3c',6,4,glow=True).tr((.6,-.62,1.)),cyl(.12,.9,8,'#3d4246').tr((.7,.2,1.3)),tube([(1.1,0,.3),(1.6,-.3,.05),(2.6,-.2,.03)],[.05]*3,'#1a1a1c',5)]
@prop
def s_term():return [box((.9,.6,.9),'#4b555b',.04).tr((0,0,.45)),box((.7,.5,.6),'#8f9a94',.06).tr((0,.05,1.2)),box((.5,.03,.38),'#7ff5b0',0,glow=True).tr((0,-.2,1.22)),box((.6,.25,.04),'#2f373c',.01).tr((0,-.2,.92),(-10,0,0))]
@prop
def s_fence():return [cyl(.05,2.2,6,'#7d868b').tr((x,0,0)) for x in(-1,1)]+[tube([(-1,0,z),(0,U(-.05,.05),z-U(0,.12)),(1,0,z)],[.012]*3,'#7d868b',4) for z in(.4,.8,1.2,1.6,2.)]
@prop
def s_lamp():return [cyl(.07,4.2,7,'#5d666a').tr((0,0,0)),tube([(0,0,4.1),(0,-.5,4.4),(0,-1.,4.35)],[.05,.05,.05],'#5d666a',5),box((.3,.5,.12),'#3d4246',.03).tr((0,-1.1,4.3)),box((.2,.38,.04),'#ffe2a0',0,glow=True).tr((0,-1.1,4.22))]
@prop
def s_crate():return [box((.95,.95,.8),'#5a6a4c',.04).tr((0,0,.4))]+[box((1.,.1,.84),'#46543b',.01).tr((0,y,.41)) for y in(-.3,.3)]
@prop
def s_barrel():return [lathe([(.3,0),(.32,.05),(.3,.3),(.32,.45),(.3,.6),(.32,.85),(.3,.9)],10,'#b5822a')]
@prop
def s_scrap():return [box((U(.3,.9),U(.2,.6),U(.05,.3)),['#7a5a42','#6c7477','#8a4538','#4b555b'][i%4],.02).tr((U(-.7,.7),U(-.7,.7),U(.05,.4)),(U(-30,30),U(-30,30),U(0,180))) for i in range(13)]+[lathe([(.4,0),(.42,.08),(.4,.16)],10,'#3d4246').tr((.4,-.5,.1),(20,10,0))]
@prop
def s_tank():return [lathe([(.8,0),(.85,.1),(.85,1.9),(.7,2.2),(.2,2.3)],12,'#aab2b5'),lathe([(.87,.7),(.87,1.5)],12,'#6ff0e0',cap=False,glow=True)]
@prop
def s_reactor():return [lathe([(3.2,-.3),(3.1,.3),(2.4,.5)],14,'#4b555b',smooth=False),lathe([(1.1,.4),(1.2,1.2),(.9,3.2),(1.3,3.8)],12,'#6c7477',smooth=False)]+[cone(.3,U(1.2,3),'#5ff0dd',5,glow=True,smooth=False).tr((.9*math.cos(i*1.05),.9*math.sin(i*1.05),1.2+.3*i),(-math.sin(i*1.05)*50,math.cos(i*1.05)*50,0)) for i in range(7)]+[box((.5,.5,1.4),'#7a8285',.05).tr((2.5*math.cos(i*1.57+.78),2.5*math.sin(i*1.57+.78),1)) for i in range(4)]
@prop
def s_bunker():return [box((7,5,2.6),'#5c6366',.25).tr((0,.5,1.1)),box((2.2,.5,2.2),'#3d4246',.05).tr((0,-2.1,1.1)),box((1.8,.1,1.9),'#8a4538',.03).tr((0,-2.35,1.)),ell((.12,.05,.12),'#ff5a3c',7,5,glow=True).tr((0,-2.4,2.25))]+[box((7.3,5.3,.4),'#dfe8ec',.12).tr((0,.5,2.5))]
@prop
def door_ice():return [rock(1.,'#8fc4dc',2,.2,(1.2,.9,3.2),60+i).tr((x*3.4,0,2.4),(0,-x*8,0)) for i,x in enumerate((-1,1))]+[rock(1.,'#8fc4dc',2,.2,(4.6,.9,.9),66).tr((0,0,5.6))]+[bell(.7,'#b5803f').tr((-1.8+.9*i,0,4.1)) for i in range(5)]
@prop
def chest_old():return [p for p in M['b_chest']()]+[ell((.3,.2,.04),'#6b7f3d',7,4).tr((.2,.1,.66))]
@prop
def bones():return [tube([(U(-.4,.4),U(-.4,.4),.04),(U(-.4,.4),U(-.4,.4),.06)],[.035,.03],'#d8d0ba',5) for _ in range(7)]+[ell((.12,.17,.12),'#d8d0ba',8,6).tr((.1,0,.12))]
@prop
def b_banner():return [cyl(.05,2.8,6,POST),box((.9,.05,.05),POST).tr((0,0,2.6)),Part([(-.4,-.03,2.58),(.4,-.03,2.58),(.4,-.03,1.4),(0,-.03,1.15),(-.4,-.03,1.4)],[(0,1,2,3,4)],'#8a3b2e',smooth=False),Part([(-.15,-.05,2.2),(.15,-.05,2.2),(.0,-.05,1.7)],[(0,1,2)],'#e0c27a',smooth=False)]
@prop
def bag():return [ell((.28,.24,.3),'#7a6142',9,7).tr((0,0,.26)).noise(.03,5),tube([(0,0,.5),(0,.02,.62)],[.09,.12],'#7a6142',7),tube([(-.1,0,.5),(0,-.1,.5),(.1,0,.5),(0,.1,.5),(-.1,0,.5)],[.02]*5,'#c9a878',4)]
# ---- предметы ----
def haft(L=.75,c='#6b4f35',r=.022):return [tube([(0,0,-.18),(0,0,L*.5),(0,0,L)],[r,r*.9,r*1.1],c,6),tube([(0,0,-.1),(0,0,.1)],[r*1.35,r*1.35],'#3b2a1e',6)]
def axe(c,s=1.):return haft(.72)+[Part([(0,-.03,.56),(0,-.03,.72),(0,-.26*s,.80*1.),(0,-.31*s,.62),(0,-.24*s,.44)]+[(x,y,z) for x in(.028,-.028) for y,z in((-.0,.55),(.0,.73),(.05,.7),(.05,.58))],[(0,1,2,3,4)],c,smooth=False),box((.055,.12,.17),c,.01).tr((0,.0,.64)),Part([(.02,-.05,.57),(.02,-.05,.71),(-.02,-.05,.71),(-.02,-.05,.57),(0,-.26*s,.80),(0,-.31*s,.62),(0,-.24*s,.46)],[(0,1,4,5,6),(3,6,5,4,2),(1,2,4),(0,6,3)],c,smooth=False)]
def pick(c):return haft(.75)+[tube([(0,-.4,.6),(0,-.2,.71),(0,0,.74),(0,.2,.71),(0,.38,.62)],[.006,.03,.038,.03,.01],c,5,smooth=False)]
def sword(c,L=.85,g='#8a6a34',glow=None):
    o=[tube([(0,0,-.12),(0,0,.08)],[.018,.018],'#3b2a1e',6),box((.04,.22,.035),g,.008).tr((0,0,.1)),ell(.03,g,6,5).tr((0,0,-.14)),Part([(.012,0,.11),(0,-.035,.11),(-.012,0,.11),(0,.035,.11),(.01,0,L*.9),(0,-.03,L*.9),(-.01,0,L*.9),(0,.03,L*.9),(0,0,L+.08)],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,8),(5,6,8),(6,7,8),(7,4,8)],c,smooth=False)]
    if glow:o.append(box((.028,.012,L*.75),glow,0,glow=True).tr((0,0,L*.5)))
    return o
def spear(c):return [tube([(0,0,-.7),(0,0,.1),(0,0,.95)],[.018,.02,.018],'#6b4f35',6),cone(.045,.3,c,4,smooth=False).tr((0,0,.92),sc=(.5,1,1)),tube([(0,0,.88),(0,0,.97)],[.028,.028],'#3b2a1e',6)]
def mace(c,spk=True):return haft(.7)+[ell(.105,c,8,6,smooth=False).tr((0,0,.74))]+([cone(.025,.09,c,4,smooth=False).tr(np.array([0,0,.74])+np.array(d)*.09,(-d[1]*90,d[0]*90,0)) for d in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(.7,.7,0),(-.7,.7,0))] if spk else [])
def bow(c,g=None):return [tube([(0,.12,-.62),(0,-.02,-.42),(0,-.09,-.15),(0,-.07,0),(0,-.09,.15),(0,-.02,.42),(0,.12,.62)],[.008,.018,.022,.026,.022,.018,.008],c,6),tube([(0,.12,-.62),(0,.12,.62)],[.004,.004],'#e6dcc4',4),tube([(0,-.07,-.08),(0,-.07,.08)],[.032,.032],g or '#3b2a1e',6)]
def shield(c,rim,boss):return [lathe([(.42,-.02),(.42,.02),(.3,.05),(0,.06)],14,c,smooth=False).tr(rot=(90,0,0)),tube([(.42*math.cos(a),0,.42*math.sin(a)) for a in np.linspace(0,6.283,15)],[.025]*15,rim,5),ell((.11,.07,.11),boss,9,6).tr((0,-.07,0))]+[box((.03,.02,.78),rim).tr((x,-.045,0)) for x in(-.18,.18)]
def arrow(c):return [q.tr((x,0,0)) for x in(-.05,0,.05) for q in(cyl(.008,.7,4,'#8a6a48'),cone(.022,.1,c,4,smooth=False).tr((0,0,.68)),box((.004,.06,.12),'#d8d0ba').tr((0,0,.08)))]
def ingot(c):return [Part([(-.2,-.09,0),(.2,-.09,0),(.2,.09,0),(-.2,.09,0),(-.16,-.055,.09),(.16,-.055,.09),(.16,.055,.09),(-.16,.055,.09)],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c,smooth=False).tr((x,y,z),(0,0,r)) for x,y,z,r in((0,-.11,0,4),(0,.11,0,-3),(0,0,.09,8))]
def lump(c,c2=None,glow=False):return [rock(.16,c if not c2 else '#6d6f6e',1,.35,(1.1,1,.85),3).tr((0,0,.1)),rock(.12,c if not c2 else '#6d6f6e',1,.35,(1,1,.85),4).tr((.2,.08,.07))]+([rock(.06,c2,1,.3,(1,1,1),i,glow=glow).tr((.13*math.cos(i*1.5),.11*math.sin(i*1.5),.12+.03*(i%3))) for i in range(6)] if c2 else [])
def meat(c,f):return [ell((.18,.13,.07),c,10,6).tr((0,0,.08)).noise(.02,6),ell((.185,.135,.045),f,10,6).tr((.01,.01,.06)).noise(.02,6),tube([(.12,0,.08),(.3,0,.1)],[.022,.018],'#eee6d0',6),ell(.034,'#eee6d0',6,5).tr((.31,.01,.1))]
def bottle(c,glow=False):return [lathe([(.07,0),(.1,.03),(.1,.16),(.04,.24),(.035,.3)],9,c,glow=glow),cyl(.035,.05,7,'#8a6a48').tr((0,0,.3))]
def bowl(c,bits):return [lathe([(.08,0),(.17,.05),(.2,.13),(.185,.13)],11,'#7a5c3e',cap=False),lathe([(.185,.115),(0,.12)],11,c,cap=False)]+[ell(.035,bits,6,4).tr((.1*math.cos(i*1.3),.1*math.sin(i*1.3),.125)) for i in range(5)]

# ---------- мелочь под ногами (раскидывается шейдером) ----------
def leafq(p,a,L,w,c,c2,tilt=.2):
    d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);z=np.array([0,0,1.]);p=np.array(p,float)
    P=Part([p,p+d*L*.35+s*w+z*L*tilt*.6,p+d*L*.75+s*w*.7+z*L*tilt,p+d*L+z*L*tilt*.5,p+d*L*.75-s*w*.7+z*L*tilt,p+d*L*.35-s*w+z*L*tilt*.6],[(3,2,1,0),(5,4,3,0)],c,n=np.array([[0,0,1.]]*6));P.grad(c2,p[2],p[2]+L*tilt+.001);return P
@prop
def sc_leaf():return [leafq((U(-.5,.5),U(-.5,.5),U(.005,.03)),U(0,6.28),U(.07,.13),U(.022,.04),['#8a5a2a','#a8742e','#6b4526','#b58a3a','#7a3f22'][i%5],['#c9963f','#8a5a2a','#d0a24a'][i%3],U(.05,.35)) for i in range(22)]
@prop
def sc_peb():return [rock(U(.018,.075)*(1.5 if i==0 else 1),['#a19c90','#8f8a7f','#b0a898','#857f74'][i%4],2,.34,(1.2,1,.6),i,smooth=True,mat='stone').tr((U(-.4,.4),U(-.4,.4),-.008),(0,0,U(0,360))) for i in range(7)]
@prop
def sc_twig():
    o=[]
    for i in range(6):
        x,y,a=U(-.4,.4),U(-.4,.4),U(0,6.28);L=U(.15,.4);dx,dy=math.cos(a)*L,math.sin(a)*L;o.append(tube([(x-dx,y-dy,.012),(x,y,.03),(x+dx,y+dy,.012)],[.012,.01,.005],'#54412f',5));o.append(tube([(x,y,.025),(x+dx*.4-dy*.4,y+dy*.4+dx*.4,.05)],[.007,.003],'#54412f',4))
    for i in range(3):o.append(ell((.035,.035,.06),'#6b4a2c',8,6,).tr((U(-.3,.3),U(-.3,.3),.03),(80,0,i*70)))
    return o
@prop
def sc_dry():
    o=[]
    for i in range(16):
        x,y=U(-.14,.14),U(-.14,.14);h=U(.5,.95);a=U(0,6.28);b=U(.08,.3);bx,by=b*math.cos(a),b*math.sin(a);o.append(tube([(x,y,0),(x+bx*.3,y+by*.3,h*.6),(x+bx,y+by,h)],[.008,.006,.003],'#b59a55',3))
        if i%2==0:
            for j in range(5):o.append(leafq((x+bx*(.7+.06*j),y+by*(.7+.06*j),h*(.86+.03*j)),a+j*2.4,.07,.014,'#d8bf7c','#e6d49a',.9))
    return o+grass('#8a8a42','#c2ae62',9,.5,.16,.018)
@prop
def sc_broad():return [leafq((0,0,.02),i*2.4,U(.2,.36),U(.055,.085),'#3f6228','#7fa348',U(.35,.8)) for i in range(11)]
@prop
def sc_clover():
    o=[]
    for i in range(16):
        x,y,h=U(-.3,.3),U(-.3,.3),U(.05,.12);o.append(tube([(x,y,0),(x,y,h)],[.004,.003],'#4f7a3a',3))
        for j in range(3):o.append(leafq((x,y,h),j*2.094+i,.055,.026,'#3f7030','#8fbf62',.25))
    for i in range(3):o.append(ell(.028,['#f0e8f2','#d9a8cf'][i%2],8,6).tr((U(-.25,.25),U(-.25,.25),.16)))
    return o
@prop
def sc_lily():
    o=[]
    for i in range(4):
        x,y,r=U(-.6,.6),U(-.6,.6),U(.16,.3);n=16;a0=U(0,6.28);v=[(x,y,.012)]+[(x+r*math.cos(a0+.25+k/n*5.8),y+r*math.sin(a0+.25+k/n*5.8),.012+.02*(k%2)*.4+.012) for k in range(n+1)];P=Part(v,[(0,k+1,k+2) for k in range(n)],'#5f9444',n=np.array([[0,0,1.]]*len(v)));o.append(P)
        if i==0:
            for ring,(L,t,c) in enumerate(((.13,.6,'#f4e6ee'),(.1,1.3,'#f0c8da'))):
                for j in range(8):o.append(leafq((x+.05,y,.04),j*.785+ring*.4,L,.03,c,'#ffffff',t))
            o.append(ell(.025,'#e8b93a',7,5).tr((x+.05,y,.07)))
    return o
@prop
def sc_ash():return [rock(U(.05,.16),['#1c1a1b','#2b2627','#3a3334'][i%3],2,.5,(1.2,.8,.7),i).tr((U(-.4,.4),U(-.4,.4),.0)) for i in range(6)]+[tube([(U(-.3,.3),U(-.3,.3),0),(U(-.35,.35),U(-.35,.35),U(.12,.4))],[.02,.006],'#1d1918',5) for i in range(4)]
@prop
def sc_frost():
    o=grass('#8a9a8f','#eef6fb',13,.42,.17,.02)+[leafq((U(-.1,.1),U(-.1,.1),U(.2,.36)),i*2.4,.08,.02,'#dfeaf2','#ffffff',.5) for i in range(8)];return o
@prop
def sc_ice():return [cone(U(.03,.07),U(.1,.34),'#a8dcf5',6,smooth=False,mat='ice').tr((U(-.25,.25),U(-.25,.25),-.02),(U(-28,28),U(-28,28),i*50)) for i in range(7)]
@prop
def sc_hum():return [ell((U(.1,.24),U(.1,.24),U(.03,.06)),'#7d9a50',12,6,mat='moss').tr((U(-.4,.4),U(-.4,.4),-.01)).noise(.04,7) for i in range(5)]
@prop
def sc_heath():
    o=[]
    for i in range(16):
        a=i*2.4;b=U(.08,.24);h=U(.16,.32);p=np.array([b*math.cos(a),b*math.sin(a),h]);o.append(tube([(0,0,0),p*[.5,.5,.6],p],[.008,.006,.003],'#5a4330',3))
        for j in range(7):o.append(leafq(p*(.55+.075*j),a+j*2.4,.035,.011,['#5f7038','#8a4a8f','#b06ab0','#a05aa0'][min(3,j//2)],'#cf94cf' if j>2 else '#7f9048',.8))
    return o

# ---------- оружие: вторая версия, с долом, обмоткой, заклёпками ----------
def grip(z0,z1,r=.017,c='#3b2a1e',c2='#5b4029'):
    o=[tube([(0,0,z0),(0,0,z1)],[r,r],c,8,mat='leather')];n=int((z1-z0)/.018)
    for i in range(n):
        z=z0+(i+.5)*(z1-z0)/n;o.append(tube([(r*1.02*math.cos(a),r*1.02*math.sin(a),z+.006*math.sin(a)) for a in np.linspace(0,6.283,7)],[.005]*7,c2,4,mat='leather'))
    return o
def blade(c,z0,L,w,t=.011,fuller=True,curve=0.,edge=None):
    n=14;v=[];f=[];Z=np.linspace(0,1,n)
    for i,k in enumerate(Z):
        ww=w*(1-.18*k) if k<.86 else w*(1-.18*.86)*max(.02,1-((k-.86)/.14)**1.4);z=z0+L*k;y=curve*k*k;tt=t*(1-.45*k);fl=.35*tt if fuller and k<.72 else tt
        v+=[(0,y-ww,z),(tt,y-ww*.45,z),(fl,y,z),(tt,y+ww*.45,z),(0,y+ww,z),(-tt,y+ww*.45,z),(-fl,y,z),(-tt,y-ww*.45,z)]
    for i in range(n-1):
        for j in range(8):f.append((i*8+j,i*8+(j+1)%8,(i+1)*8+(j+1)%8,(i+1)*8+j))
    return Part(v,f,c,smooth=False,mat='metal')
def sword(c,L=.85,g='#8a6a34',glow=None):
    o=grip(-.12,.07)+[blade(c,.1,L-.02,.036)]
    o.append(tube([(0,-.125,.118),(0,-.07,.098),(0,0,.092),(0,.07,.098),(0,.125,.118)],[.011,.014,.02,.014,.011],g,8,mat='metal'));o+=[ell(.017,g,8,6,mat='metal').tr((0,y,.12)) for y in(-.13,.13)]
    o+=[ell((.022,.03,.026),g,10,7,mat='metal').tr((0,0,-.14)),ell(.012,'#8a3b2e' if not glow else glow,8,6,glow=bool(glow)).tr((.018,0,-.14)),lathe([(.024,.075),(.026,.09),(.022,.1)],10,g,mat='metal')]
    if glow:
        for i in range(5):o.append(box((.026,.008,.055),glow,0,glow=True).tr((0,0,.24+i*L*.14),(12*(-1)**i,0,0)))
    return o
def dagger(c,g='#8a6a34',glow=None,flint=False):
    o=grip(-.1,.05,.015)
    if flint:return [tube([(0,0,-.12),(0,0,.06)],[.02,.024],'#6b4f35',7)]+[tube([(.026*math.cos(a),.026*math.sin(a),.03+.004*a) for a in np.linspace(0,18.8,22)],[.005]*22,'#c9b98a',4),rock(.09,c,2,.35,(.28,.55,2.),5,smooth=False).tr((0,0,.17))]
    o+=[blade(c,.065,.32,.027,.009,True,.03),tube([(0,-.055,.07),(0,0,.055),(0,.055,.04)],[.009,.014,.009],g,7,mat='metal'),ell((.018,.022,.018),g,9,6,mat='metal').tr((0,0,-.115))]
    if glow:o+=[box((.02,.006,.04),glow,0,glow=True).tr((0,.004*i,.14+.06*i)) for i in range(3)]
    return o
def haft(L=.75,c='#6b4f35',r=.022):return [tube([(0,0,-.2),(.003,0,L*.2),(-.003,0,L*.6),(0,0,L)],[r*1.15,r*.9,r*.92,r*1.1],c,9,mat='bark')]+grip(-.13,.08,r*1.12)+[tube([(0,0,-.215),(0,0,-.19)],[r*1.3,r*1.3],'#4b4038',8,mat='metal')]
def axe(c,s=1.):
    n=9;v=[];f=[];A=np.linspace(-1,1,n)
    for x in(1,-1):
        for a in A:v.append((.004*x,-.27*s*(1-.13*a*a),.63+a*.155*s+.02))
        for a in A:v.append((.019*x,-.045,.63+a*.05))
    for k in range(2):
        b=k*2*n
        for i in range(n-1):f.append((b+i,b+i+1,b+n+i+1,b+n+i))
    for i in range(n-1):f.append((i,i+1,2*n+i+1,2*n+i))
    f+=[(0,n,3*n,2*n),(n-1,2*n-1,4*n-1,3*n-1)]
    return haft(.74)+[Part(v,f,c,smooth=False,mat='metal'),box((.052,.105,.125),c,.012,mat='metal').tr((0,.0,.635)),box((.04,.05,.08),c,.01,mat='metal').tr((0,.07,.635))]+[ell(.008,'#c9b98a',6,5,mat='metal').tr((x,0,.635+z)) for x in(-.028,.028) for z in(-.035,.035)]+[tube([(.03*math.cos(a),.03*math.sin(a),.545+.004*a) for a in np.linspace(0,18.8,20)],[.005]*20,'#8a6a48',4)]
def pick(c):
    v=[(0,-.42,.55),(0,-.3,.66),(0,-.15,.725),(0,0,.745),(0,.15,.725),(0,.27,.68),(0,.34,.65)]
    return haft(.75)+[tube(v,[.004,.022,.033,.042,.033,.026,.02],c,6,smooth=False,mat='metal'),box((.012,.09,.05),c,.004,mat='metal').tr((0,.37,.635),(-20,0,0)),lathe([(.034,-.05),(.04,0),(.034,.05)],10,'#4b4038',mat='metal').tr((0,0,.735))]
def spear(c):return [tube([(0,0,-.75),(.002,0,0),(0,0,.92)],[.017,.02,.017],'#6b4f35',9,mat='bark')]+grip(-.15,.15,.021)+[blade(c,.93,.34,.045,.013,False),lathe([(.019,.84),(.026,.88),(.022,.95)],9,c,mat='metal'),cone(.019,.09,c,7,mat='metal').tr((0,0,-.75),(180,0,0))]+[tube([(.024*math.cos(a),.024*math.sin(a),.8+.004*a) for a in np.linspace(0,18.8,20)],[.005]*20,'#8a3b2e',4)]
def mace(c,spk=True):
    o=haft(.66)+[lathe([(.03,.6),(.045,.63),(.045,.65),(.06,.67),(.085,.72),(.085,.78),(.055,.83),(.0,.85)],12,c,smooth=False,mat='metal')]
    if spk:o+=[cone(.022,.085,c,5,smooth=False,mat='metal').tr((.075*math.cos(a),.075*math.sin(a),.75),(-math.sin(a)*90,math.cos(a)*90,0)) for a in np.arange(8)*.785]+[cone(.022,.09,c,5,smooth=False,mat='metal').tr((0,0,.84))]
    else:o+=[box((.012,.075,.15),c,.004,mat='metal').tr((.085*math.cos(a),.085*math.sin(a),.75),(0,0,math.degrees(a)+90)) for a in np.arange(7)*.8976]
    return o
def shield(c,rim,boss):
    o=[];n=7;R=.42
    for i in range(n):
        x=-R+(i+.5)*2*R/n;hh=math.sqrt(max(.01,R*R-(abs(x)+R/n*.6)**2));o.append(box((2*R/n-.006,.022+.004*(i%2),hh*2),c,.004,mat='planks').tr((x,-.018*(1-(x/R)**2),0)))
    o.append(tube([(R*math.cos(a),0,R*math.sin(a)) for a in np.linspace(0,6.283,29)],[.022]*29,rim,7,mat='metal'));o.append(lathe([(.135,0),(.13,.012),(.1,.02),(.092,.05),(.055,.08),(0,.09)],16,boss,mat='metal').tr((0,-.03,0),(90,0,0)))
    o+=[ell(.012,boss,7,5,mat='metal').tr((.115*math.cos(a),-.045,.115*math.sin(a))) for a in np.arange(8)*.785]+[ell(.013,boss,7,5,mat='metal').tr((R*math.cos(a),-.022,R*math.sin(a))) for a in np.arange(12)*.5236+.26]
    o+=[box((.028,.012,R*1.5),rim,.004,mat='metal').tr((x,-.034,0)) for x in(-.2,.2)];return o
def bow(c,g=None):
    P=[(0,.13,-.66),(0,.045,-.6),(0,-.03,-.42),(0,-.095,-.16),(0,-.07,0),(0,-.095,.16),(0,-.03,.42),(0,.045,.6),(0,.13,.66)]
    return [tube(P,[.007,.011,.018,.023,.026,.023,.018,.011,.007],c,9,mat='bark'),tube([(0,.125,-.655),(0,.125,.655)],[.0035,.0035],'#e6dcc4',4)]+[tube([(.028*math.cos(a),-.07+.028*math.sin(a),-.09+.0072*a) for a in np.linspace(0,25,34)],[.006]*34,g or '#3b2a1e',4,mat='leather')]+[tube([(.02*math.cos(a),y+.02*math.sin(a),z+.004*a*(1 if z>0 else -1)) for a in np.linspace(0,12.6,14)],[.005]*14,'#8a3b2e' if not g else '#7fd8ff',4) for y,z in((-.03,.4),(-.03,-.4))]
# ---------- море, пещеры, находки ----------
@prop
def cave_mouth():
    o=[]
    for i in range(11):
        a=i/10*math.pi;x=2.05*math.cos(a);z=2.5*math.sin(a)**.8 if 0<i<10 else .2;o.append(rock(U(.7,1.),['#6c7072','#75787a','#5e6467'][i%3],3,.4,(1,1.1,1),i+3,'#5f7440').tr((x*1.12,.15+U(-.15,.15),z)))
    for s_ in(-1,1):o.append(rock(1.2,'#6c7072',3,.4,(1,1,1.2),20+s_,'#5f7440').tr((s_*2.9,.5,.4)))
    o.append(Part([(1.9*math.cos(a),.35,max(0,2.35*math.sin(a))) for a in np.linspace(0,math.pi,14)],[tuple(range(14))],'#020203',smooth=False,mat='plain'));o+=[rock(U(.12,.3),'#75787a',2,.4,(1,1,.7),40+i).tr((U(-2,2),U(-1.6,-.7),0)) for i in range(7)]
    o+=[tube([(-1.5+.6*i,-.75,2.3-abs(i-2)*.25),(-1.45+.6*i,-.9,1.7-abs(i-2)*.25),(-1.5+.6*i,-.85,1.3+U(-.2,.2))],[.02,.014,.005],'#4f6a3a',4) for i in range(6)];return o
@prop
def rope_exit():
    o=[tube([(.02*math.sin(z*3),.02*math.cos(z*2),z) for z in np.linspace(.05,9,30)],[.03]*30,'#b59a6a',7)]+[ell((.055,.055,.05),'#a08a5a',8,6).tr((0,0,z)) for z in np.arange(.5,8.6,.55)]
    return o+[tube([(.16*math.cos(a)*(1+a*.03),.16*math.sin(a)*(1+a*.03),.03) for a in np.linspace(0,15,40)],[.03]*40,'#b59a6a',5)]+[rock(U(.15,.45),['#6c7072','#75787a'][i%2],3,.4,(1,1,.7),60+i,'#5f7440').tr((U(.8,1.5)*math.cos(i),U(.8,1.5)*math.sin(i),0)) for i in range(8)]+fronds(6,.4,.05,'#4f7a3a','#8fae52',1.,3)
@prop
def stalag():return [cone(U(.12,.3)*(1.5 if i==0 else 1),U(.5,1.)*(1.9 if i==0 else 1),['#6f6a62','#7d7870','#5e5a54'][i%3],9,mat='stone').tr((0 if i==0 else U(-.6,.6),0 if i==0 else U(-.6,.6),-.05),(U(-6,6),U(-6,6),0)).noise(.05,5) for i in range(6)]
@prop
def glowshroom():
    o=[]
    for i in range(7):
        x,y=U(-.35,.35),U(-.35,.35);h=U(.12,.45);r=U(.06,.15);o+=[tube([(x*.8,y*.8,0),(x,y,h*.6),(x,y,h)],[.022,.016,.014],'#cfd8c8',6),lathe([(r,0),(r*.95,r*.35),(r*.55,r*.75),(0,r*.9)],12,'#3fae9a').tr((x,y,h-.01)),lathe([(r*.92,-.004),(0,.01)],12,'#7ff5d0',glow=True).tr((x,y,h-.012))]
    return o
@prop
def crystal_small():return [cone(U(.05,.12),U(.3,.8),'#8fe0ff',6,smooth=False,mat='ice').tr((U(-.25,.25),U(-.25,.25),-.05),(U(-30,30),U(-30,30),i*40)) for i in range(6)]+[cone(.05,.35,'#bff0ff',5,smooth=False,glow=True).tr((0,0,0),(8,5,0))]
@prop
def kelp():
    o=[]
    for i in range(9):
        x,y=U(-.4,.4),U(-.4,.4);h=U(.9,2.);w=U(.04,.08);b=U(-.3,.3);v=[];f=[]
        for j in range(8):
            t=j/7;v+=[(x+b*t+.09*math.sin(t*9+i)-w*(1-t*.7),y+.05*math.cos(t*8),h*t),(x+b*t+.09*math.sin(t*9+i)+w*(1-t*.7),y+.05*math.cos(t*8),h*t)]
        for j in range(7):f.append((j*2,j*2+1,j*2+3,j*2+2))
        P=Part(v,f,'#3f5a2a',n=np.array([[0,-.4,.9]]*16));P.grad('#8a9a3a',0,h);o.append(P)
    return o
@prop
def beacon():
    o=[rock(U(.35,.5),'#6c7072',2,.3,(1,1,.7),i,'#5f7440').tr((.85*math.cos(i*.785),.85*math.sin(i*.785),.15)) for i in range(8)]+[tube([(.7*math.cos(a),.7*math.sin(a),0),(.22*math.cos(a),.22*math.sin(a),1.75)],[.07,.055],'#5a4330',7,mat='bark') for a in(0.5,2.6,4.7)]
    return o+[lathe([(.18,1.6),(.5,1.72),(.58,1.95),(.53,1.95),(.44,1.76),(0,1.7)],14,'#4b4038',cap=False,mat='metal')]+[tube([(U(-.35,.35),U(-.35,.35),1.78),(U(-.3,.3),U(-.3,.3),2.0)],[.045,.035],'#54412f',6,mat='bark') for i in range(7)]
@prop
def pier():
    o=[]
    for i in range(16):o.append(box((1.9+U(-.12,.12),.46,.07),WD[i%4],.012,mat='planks').tr((U(-.04,.04),-i*.5+.5,.78),(0,U(-1,1),U(-2,2))))
    for i in range(4):o.append(box((1.7+U(-.08,.08),.40,.07),WD[(i+1)%4],.012,mat='planks').tr((U(-.03,.03),.92+.36*i,.66-.20*i),(-29,U(-1,1),U(-2,2))))   # сходни на берег
    o+=[tube([(s_*.62,.70,.70),(s_*.62,2.15,-.12)],[.06,.06],POST,6,mat='bark') for s_ in(-1,1)]
    for i in range(5):
        for s_ in(-1,1):o.append(tube([(s_*.95,-i*1.8+.4,-2.4),(s_*.95,-i*1.8+.4,1.05+U(0,.25))],[.1,.09],POST,8,mat='bark'))
    o+=[tube([(s_*.7,.7,.7),(s_*.7,-7.2,.7)],[.07,.07],POST,6,mat='bark') for s_ in(-1,1)]+[tube([(.95+.12*math.cos(a),-6.8+.12*math.sin(a),.95+.02*a) for a in np.linspace(0,18,24)],[.025]*24,'#b59a6a',5)];return o
@prop
def boat():
    o=[]
    for s_ in(-1,1):
        for j in range(4):o.append(tube([(s_*(.16+.17*j)*math.sin(math.pi*(t*.94+.03))**.55,-1.75+3.5*t,.02+.135*j+(abs(t-.5)*2)**3*.42) for t in np.linspace(0,1,13)],[.075]*13,WD[j],6,mat='planks'))
    o+=[tube([(s_*.72*math.sin(math.pi*(t*.94+.03))**.55,-1.75+3.5*t,.5+(abs(t-.5)*2)**3*.45) for t in np.linspace(0,1,13)],[.035]*13,'#5a4330',6) for s_ in(-1,1)]
    v=[(0,-1.6,.12)]+[(.52*math.sin(math.pi*t),-1.6+3.2*t,.1) for t in np.linspace(.08,.92,9)]+[(0,1.6,.12)]+[(-.52*math.sin(math.pi*t),-1.6+3.2*t,.1) for t in np.linspace(.92,.08,9)];o.append(Part(v,[tuple(range(len(v)))],'#6b4f35',mat='planks'))
    o+=[box((1.2,.26,.05),WD[i],.01,mat='planks').tr((0,y,.4)) for i,y in enumerate((-.75,.35,1.1))]+[tube([(0,-1.78,.2),(0,-1.95,.75),(0,-1.85,1.05),(0,-1.7,1.1)],[.07,.06,.045,.03],'#5a4330',8,mat='bark'),lathe([(.05,0),(.09,.03),(.09,.15),(.05,.18)],9,'#4b4038',mat='metal').tr((0,-1.72,.82)),ell(.045,'#ffcf7a',8,6,glow=True).tr((0,-1.72,.91))];return o
@prop
def oar():return [tube([(0,0,-.9),(0,0,.7)],[.022,.024],'#8a6a48',7,mat='bark'),box((.02,.17,.5),'#7a5c3e',.008,mat='planks').tr((0,0,-1.1))]
def fish_(c,c2,L=.4,h=.11):
    P=lathe([(.004,0),(h*.45,L*.12),(h*.72,L*.35),(h*.62,L*.6),(h*.25,L*.85),(h*.12,L*.95)],12,c,cap=False).tr((0,0,0),(90,0,0),(.55,1,1.25));P.grad(c2,-h*.5,h*.7);y0=P.v[:,1].min();y1=P.v[:,1].max();t=y0 if abs(y0)>abs(y1) else y1;s_=1 if t>0 else -1
    return [P,Part([(0,t*.93,0),(0,t+s_*.1,.1),(0,t+s_*.05,0),(0,t+s_*.1,-.1)],[(0,1,2),(0,2,3)],c2),Part([(0,t*.3,h*.7),(0,t*.55,h*1.35),(0,t*.75,h*.4)],[(0,1,2)],c2)]+[ell(.011,'#101010',6,5).tr((x,t*.1,.012)) for x in(-.022,.022)]
@prop
def fish():return fish_('#8fa3ad','#4a5f6a',.42)
@prop
def butterfly():
    o=[ell((.006,.03,.006),'#1d1a18',6,4)]
    return o+[Part([(0,.02,0),(s_*.07,.05,.0),(s_*.075,.01,0),(s_*.03,-.005,0)],[(0,1,2,3)],'#e8a23a',n=np.array([[0,0,1.]]*4)) for s_ in(-1,1)]+[Part([(0,0,0),(s_*.05,-.005,0),(s_*.045,-.045,0),(s_*.01,-.035,0)],[(0,1,2,3)],'#c9702a',n=np.array([[0,0,1.]]*4)) for s_ in(-1,1)]
@prop
def whale():
    n=34;m=22;Y=np.linspace(0,1,n);v=[];f=[];c=[];rg=np.random.default_rng(8);a1,a2,a3=lin('#22343f'),lin('#4d6b78'),lin('#a9bcc2')
    W=lambda t:np.interp(t,[0,.04,.12,.25,.42,.6,.78,.9,.97,1],[.25,.75,1.15,1.5,1.7,1.45,.85,.42,.24,.12]);Hh=lambda t:np.interp(t,[0,.04,.12,.25,.42,.6,.78,.9,.97,1],[.2,.5,.8,1.15,1.35,1.2,.8,.5,.34,.2])
    for i,t in enumerate(Y):
        for j in range(m):
            a=j/m*6.2832;x=W(t)*math.sin(a);z=Hh(t)*math.cos(a);z=z*(1.0 if z>0 else .85)+(.18*math.exp(-((t-.66)/.035)**2)*8*max(0,math.cos(a))**14);g=.06*math.sin(a*22)*(z<-.1)*(t<.55)
            v.append((x*(1+g),-6.2+13.2*t,z));q=max(0,min(1,.5+.5*math.cos(a)));s_=float(rg.uniform(.85,1.15));c.append((a1*q+a2*(1-q)+(a3*.5 if z<-.55 else 0))*s_)
    for i in range(n-1):
        for j in range(m):f.append((i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j))
    P=Part(v,f,'#22343f',mat='skin');P.c=np.clip(np.array(c),0,1);o=[P]
    def fin(pts,th,c0):
        k=len(pts);pts=np.array(pts,float);V=[tuple(p+[0,0,th*(1-abs(2*i/(k-1)-1))]) for i,p in enumerate(pts)]+[tuple(p-[0,0,th*(1-abs(2*i/(k-1)-1))]) for i,p in enumerate(pts)];cen=pts.mean(0);V+=[tuple(cen+[0,0,th*1.6]),tuple(cen-[0,0,th*1.6])];F=[(i,(i+1)%k,2*k) for i in range(k)]+[(k+(i+1)%k,k+i,2*k+1) for i in range(k)]+[(i,k+i,k+(i+1)%k,(i+1)%k) for i in range(k)];return Part(V,F,c0,mat='skin')
    for s_ in(-1,1):
        o.append(fin([(s_*1.35,-3.0,-.35),(s_*2.3,-2.5,-.5),(s_*3.5,-1.3,-.6),(s_*4.3,.2,-.62),(s_*4.2,.6,-.62),(s_*3.3,-.1,-.6),(s_*2.2,-1.0,-.5),(s_*1.4,-1.5,-.4)],.1,'#3d5866'))
        o.append(fin([(0,6.5,.05),(s_*.9,6.75,.05),(s_*2.1,7.6,.1),(s_*2.7,8.6,.14),(s_*2.4,8.5,.14),(s_*1.4,8.0,.1),(s_*.5,7.9,.06),(0,7.6,.05)],.09,'#2b404c'))
        o+=[ell(.075,'#0a0b0d',8,6).tr((s_*1.02,-4.55,.0))]+[ell((.05,.05,.03),'#c9d2d2',7,5,mat='bone').tr((s_*rg.uniform(.1,.9),rg.uniform(-6,-3.2),float(rg.uniform(.55,.75)))) for i in range(12)]
        o+=[tube([(s_*(.28+.05*i),-1.6+i*1.15,1.36-abs(i-1.2)*.09),(s_*(.42+.05*i),-1.2+i*1.15,1.3-abs(i-1.2)*.09)],[.035,.02],'#6fdcf2',5,glow=True) for i in range(5)]
    return o+[ell((.09,.14,.04),'#0d1114',8,5).tr((s_*.11,-3.55,1.13)) for s_ in(-1,1)]
@prop
def ribs():
    c='#d8d0ba';o=[tube([(0,-.75,.2),(0,-.3,.36),(0,.2,.34),(0,.6,.2)],[.03,.045,.04,.02],c,7,mat='bone')]
    for i in range(6):
        y=-.42+i*.17;w=.26*math.sin((i+1.2)/7.4*math.pi)+.05
        for s_ in(-1,1):o.append(tube([(0,y,.34),(s_*w,y+.03,.3),(s_*w*1.15,y+.05,.12),(s_*w*.7,y+.06,.02)],[.02,.017,.013,.006],c,6,mat='bone'))
    o+=[ell((.1,.17,.09),c,10,7,mat='bone').tr((0,-.95,.12)),cone(.055,.2,c,7,mat='bone').tr((0,-1.05,.09),(95,0,0))]+[ell(.022,'#1a1715',6,5).tr((s_*.075,-.98,.16)) for s_ in(-1,1)]+[tube([(s_*.2,y,.03),(s_*.45,y+.15,.02)],[.022,.016],c,6,mat='bone') for s_ in(-1,1) for y in(-.35,.5)];return o
def flask():return [lathe([(.05,0),(.085,.02),(.095,.09),(.075,.17),(.035,.21),(.03,.27),(.038,.28)],14,'#7a4a2c',mat='leather'),cyl(.028,.05,9,'#8a6a48').tr((0,0,.27)),ell((.03,.03,.034),'#ffb45a',9,7,glow=True).tr((.075,-.05,.09))]+[tube([(.098*math.cos(a),.098*math.sin(a),.09+.006*a) for a in np.linspace(0,12.6,24)],[.006]*24,'#c9b98a',4)]
def mbox():return [box((.34,.24,.16),'#6b4326',.015,mat='planks').tr((0,0,.08)),box((.34,.24,.025),'#7f5230',.01,mat='planks').tr((0,.1,.25),(-70,0,0)),cyl(.045,.22,12,'#c99a48',mat='metal').tr((-.11,0,.17),(0,90,0)),tube([(.17,0,.1),(.23,0,.1),(.23,0,.18)],[.008]*3,'#c99a48',6,mat='metal'),ell(.018,'#e6dcc4',8,6).tr((.23,0,.19)),box((.26,.004,.05),'#a9743a',0,mat='metal').tr((0,-.121,.08))]

def fold(c,c2):return [box((.42,.3,.06),c,.025).tr((0,0,.04+.065*i),(0,0,i*5)) for i in range(3)]+[tube([(-.03,-.17,.1),(-.03,0,.22),(-.03,.17,.1)],[.015]*3,c2,4)]
def armor(c,c2):return [lathe([(.16,0),(.19,.14),(.22,.3),(.16,.4),(.08,.43)],12,c,cap=False).tr(sc=(1,.7,1)),lathe([(.165,.0),(.175,.05)],12,c2,cap=False).tr(sc=(1,.72,1))]+[ell((.09,.09,.07),c2,8,5).tr((x*.22,0,.35)) for x in(-1,1)]
def scroll():return [tube([(-.2,0,.05),(.2,0,.05)],[.05,.05],'#d8c79a',9),tube([(-.03,0,.05),(.03,0,.05)],[.056,.056],'#8a3b2e',9)]

# ---------- станция 1974: вторая версия ----------
def bolt(x,y,z,r=.018,c='#9aa0a4',ax=(90,0,0)):return cyl(r,.02,6,c,mat='metal').tr((x,y,z),ax)
def grille(w,h,n,c='#23282b'):return [box((w,.03,h/n*.45),c,.004,mat='metal').tr((0,0,-h/2+(i+.5)*h/n),(28,0,0)) for i in range(n)]
@prop
def s_gen():
    G='#66745a';D='#2f373c';M_='#7d868b'
    o=[box((2.5,1.3,.14),D,.02,mat='metal').tr((0,0,.12))]+[box((.16,1.42,.14),D,.02,mat='metal').tr((x,0,.05)) for x in(-.9,.9)]
    o+=[box((1.35,1.1,1.05),G,.05,mat='rusty').tr((-.5,0,.75)),box((1.42,1.16,.07),'#56634b',.02,mat='rusty').tr((-.5,0,1.31)),box((.9,.95,.8),'#59675a',.05,mat='rusty').tr((.68,0,.62))]
    o+=[q.tr((-.72,-.565,.72)) for q in grille(.62,.6,8)]+[box((.7,.03,.68),D,.01,mat='metal').tr((-.72,-.545,.72))]+[box((.42,.06,.5),'#3d4246',.015,mat='metal').tr((-.08,-.56,.86))]
    o+=[ell(.028,c,8,6,glow=True).tr((-.2+i*.1,-.6,1.02)) for i,c in enumerate(('#7ff5b0','#ffb45a','#ff5a3c'))]+[lathe([(.06,0),(.065,.015),(.0,.02)],14,'#d8d2c0').tr((-.17+.18*i,-.595,.86),(90,0,0)) for i in range(2)]+[cyl(.016,.06,7,'#c9922f').tr((-.2+.08*i,-.6,.7),(90,0,0)) for i in range(4)]
    o+=[lathe([(.34,0),(.36,.05),(.36,.36),(.30,.42),(.1,.44)],18,M_,mat='metal').tr((1.12,0,.66),(0,90,0))]+[tube([(1.1+.045*i,.37*math.cos(a),.66+.37*math.sin(a)) for a in np.linspace(0,6.283,17)] and [(1.16+.07*i,.375*math.cos(a),.66+.375*math.sin(a)) for a in np.linspace(0,6.283,17)],[.012]*17,'#59605f',5,mat='metal') for i in range(5)]
    o+=[tube([(.55,.25,1.0),(.55,.25,1.55),(.55,.25,1.75),(.75,.25,1.85)],[.085,.085,.08,.075],'#4a3a32',10,mat='rusty'),lathe([(.12,0),(.13,.03),(.13,.34),(.09,.38)],12,'#5a4a40',mat='rusty').tr((.55,.25,1.15)),cyl(.09,.16,10,'#8a4538',mat='rusty').tr((-.95,.25,1.32)),box((.1,.26,.04),'#8a4538',.01,mat='rusty').tr((-.95,.25,1.5))]
    o+=[tube([(.3,-.3,1.02),(.42,-.52,.95),(.72,-.5,.75),(.95,-.3,.7)],[.03]*4,'#1a1a1c',7),tube([(1.3,-.35,.4),(1.6,-.55,.06),(2.2,-.4,.05),(2.8,-.7,.04)],[.05]*4,'#1a1a1c',7),tube([(1.3,-.2,.3),(1.7,-.1,.05),(2.5,.1,.04)],[.035]*3,'#7a2f22',6)]
    o+=[box((1.36,.012,.12),'#c9922f',0,mat='rusty').tr((-.5,-.556,1.2))]+[box((.09,.016,.13),'#1a1a1c',0).tr((-1.1+.17*i,-.558,1.2),(0,28,0)) for i in range(8)]+[bolt(x,-.565,z) for x in(-1.12,.12) for z in(.32,.75,1.1)]
    return o
@prop
def s_term():
    C='#59655f';o=[box((1.05,.66,.82),C,.05,mat='rusty').tr((0,.05,.43)),box((1.12,.72,.05),'#3d4246',.012,mat='metal').tr((0,.03,.86)),box((.92,.5,.05),'#3d4246',.015,mat='metal').tr((0,-.32,.8),(-14,0,0))]
    o+=[box((.052,.05,.03),'#cfc8b4' if (i+j)%7 else '#8a3b2e',.008).tr((-.33+.062*i,-.2-.062*j,.855-.016*j),(-14,0,0)) for i in range(11) for j in range(4)]
    o+=[box((.8,.52,.62),'#a8ada0',.07,mat='metal').tr((-.08,.12,1.2)),box((.66,.05,.5),'#2a3032',.03,mat='metal').tr((-.08,-.145,1.22)),box((.54,.02,.38),'#1f7a55',.0,glow=True).tr((-.08,-.172,1.23))]+[box((U(.12,.46),.008,.016),'#aaffd2',0,glow=True).tr((-.3+U(0,.06),-.186,1.38-.045*i)) for i in range(7)]
    o+=[lathe([(.09,0),(.1,.02),(.1,.05),(.03,.055)],14,'#cfc8b4').tr((.44,.1,1.0+.24*i),(90,0,0)) for i in range(2)]+[box((.2,.3,.62),'#8f9489',.03,mat='metal').tr((.44,.22,1.17))]+[ell(.016,c,7,5,glow=True).tr((.38+.05*i,.06,1.42)) for i,c in enumerate(('#ff5a3c','#ffb45a','#7ff5b0'))]
    o+=[tube([(-.4,.36,.6),(-.7,.5,.2),(-1.1,.45,.04)],[.03]*3,'#1a1a1c',6)]+[q.tr((.2,-.29,.4)) for q in grille(.4,.3,5)];return o
@prop
def s_crate():
    G='#66745a';o=[box((1.02,.92,.62),G,.03,mat='planks').tr((0,0,.35)),box((1.08,.98,.16),'#5a6850',.03,mat='planks').tr((0,0,.74))]
    o+=[box((.07,.99,.86),'#3d4246',.01,mat='metal').tr((x,0,.41)) for x in(-.36,.36)]+[box((1.09,.03,.05),'#3d4246',.008,mat='metal').tr((0,-.485,z)) for z in(.06,.62)]+[box((.12,.05,.16),'#7d868b',.012,mat='metal').tr((x,-.5,.64)) for x in(-.36,.36)]
    o+=[tube([(s_*.56,-.14,.5),(s_*.62,-.14,.42),(s_*.62,.14,.42),(s_*.56,.14,.5)],[.018]*4,'#3b2a1e',6) for s_ in(-1,1)]+[box((.34,.006,.09),'#d8d2c0',0).tr((0,-.464,.42)),box((.2,.006,.06),'#d8d2c0',0).tr((0,-.464,.3)),box((.1,.008,.1),'#c9922f',0).tr((.22,-.464,.2),(0,45,0))]+[bolt(x+d,-.5,z,.012) for x in(-.36,.36) for d in(-.02,.02) for z in(.15,.35,.5)];return o
@prop
def s_barrel():
    o=[lathe([(.3,0),(.325,.02),(.31,.05),(.31,.28),(.33,.31),(.33,.34),(.31,.37),(.31,.6),(.33,.63),(.33,.66),(.31,.69),(.31,.9),(.325,.93),(.31,.96),(.29,.93),(.0,.925)],22,'#b5822a',mat='rusty')]
    return o+[lathe([(.315,.42),(.315,.55)],22,'#1f1f20',cap=False)]+[Part([(0,-.322,.44),(.05,-.322,.53),(-.05,-.322,.53)],[(0,1,2)],'#e8c23a',smooth=False),cyl(.035,.03,8,'#59605f',mat='metal').tr((.15,.08,.925)),cyl(.02,.025,8,'#59605f',mat='metal').tr((-.17,-.05,.925)),ell((.35,.32,.012),'#2a2118',14,5).tr((.12,-.1,.0))]
@prop
def s_scrap():
    C=['#7a5a42','#6c7477','#8a4538','#4b555b','#a07a3a'];o=[]
    for i in range(9):o.append(box((U(.35,.95),U(.25,.7),.025),C[i%5],.006,mat='rusty').tr((U(-.7,.7),U(-.7,.7),U(.05,.45)),(U(-38,38),U(-38,38),U(0,180))))
    for i in range(6):x,y=U(-.8,.8),U(-.8,.8);a=U(0,6.28);L=U(.4,.9);o.append(tube([(x,y,U(.02,.2)),(x+L*.5*math.cos(a),y+L*.5*math.sin(a),U(.2,.55)),(x+L*math.cos(a),y+L*math.sin(a),U(.05,.5))],[.035,.035,.035],C[(i+1)%5],7,mat='rusty'))
    for i in range(3):
        c=np.array([U(-.6,.6),U(-.6,.6),.12]);n=14;o.append(Part([tuple(c+[.24*(1 if j%2 else .8)*math.cos(j/n*6.283),.24*(1 if j%2 else .8)*math.sin(j/n*6.283),0]) for j in range(n)]+[tuple(c+[.24*(1 if j%2 else .8)*math.cos(j/n*6.283),.24*(1 if j%2 else .8)*math.sin(j/n*6.283),.05]) for j in range(n)],[tuple(range(n,2*n))]+[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)],C[(i*2+1)%5],smooth=False,mat='rusty').tr((0,0,0),(U(-20,20),U(-20,20),0)))
    return o+[tube([(.5+.22*math.cos(a),-.5+.22*math.sin(a),.03+.012*a) for a in np.linspace(0,18,40)],[.018]*40,'#1a1a1c',5),lathe([(.3,0),(.33,.05),(.33,.13),(.3,.18),(.18,.18),(.18,0)],18,'#232527').tr((-.55,.45,.1),(24,14,0))]
@prop
def s_tank():
    o=[lathe([(.95,-.05),(.98,.1),(.9,.16)],20,'#3d4246',mat='metal'),lathe([(.76,.12),(.78,.2),(.78,1.95),(.62,2.18),(.2,2.28),(0,2.29)],24,'#aab2b5',mat='metal'),lathe([(.80,.72),(.80,1.42)],24,'#6ff0e0',cap=False,glow=True)]
    o+=[lathe([(.82,z),(.85,z+.03),(.82,z+.07)],24,'#59605f',cap=False,mat='metal') for z in(.3,.64,1.44,1.8)]+[box((.05,.05,.82),'#59605f',.01,mat='metal').tr((.83*math.cos(a),.83*math.sin(a),1.07)) for a in np.arange(8)*.785]
    return o+[tube([(.2,.0,2.25),(.2,0,2.5),(.6,.2,2.6),(1.05,.35,2.3),(1.1,.38,.05)],[.06]*5,'#7d868b',9,mat='metal'),lathe([(.11,0),(.12,.02),(.0,.03)],14,'#d8d2c0').tr((0,-.8,1.62),(90,0,0)),tube([(-.12+.12*math.cos(a)-.3,-.82,.46+.12*math.sin(a)) for a in np.linspace(0,6.283,15)],[.015]*15,'#8a3b2e',5,mat='metal')]
@prop
def s_reactor():
    o=[lathe([(3.3,-.3),(3.25,.18),(3.0,.3),(2.5,.34),(2.45,.52),(0,.55)],32,'#4b555b',smooth=False,mat='concrete'),lathe([(1.45,.5),(1.5,.7),(1.3,.85),(1.15,1.1),(1.1,2.3),(1.3,2.6),(1.55,2.75),(1.55,2.95),(1.2,3.1),(.7,3.3),(.65,3.9),(0,3.95)],28,'#6c7477',mat='metal'),lathe([(1.13,1.25),(1.13,2.15)],28,'#5ff0dd',cap=False,glow=True)]
    o+=[box((.12,.16,1.15),'#3d4246',.02,mat='metal').tr((1.16*math.cos(a),1.16*math.sin(a),1.7),(0,0,math.degrees(a))) for a in np.arange(12)*.5236]
    for i in range(6):
        a=i*1.047+.3;c,q=math.cos(a),math.sin(a);o+=[box((.62,.62,1.5),'#7a8285',.06,mat='rusty').tr((2.55*c,2.55*q,1.05),(0,0,math.degrees(a))),lathe([(.2,0),(.22,.05),(.16,.3),(.05,.36)],12,'#b5803f',mat='metal').tr((2.55*c,2.55*q,1.8)),tube([(2.55*c,2.55*q,2.1),(2.2*c,2.2*q,2.75),(1.6*c,1.6*q,2.86)],[.07,.07,.07],'#8a4538',9,mat='rusty'),tube([(2.4*c,2.4*q,.6),(1.8*c,1.8*q,.72),(1.4*c,1.4*q,.75)],[.09]*3,'#3d4246',9,mat='metal'),ell(.05,'#ff5a3c' if i%2 else '#7ff5b0',8,6,glow=True).tr((2.88*c,2.88*q,1.45))]
    return o+[cone(U(.12,.26),U(.9,2.1),'#5ff0dd',6,glow=True,smooth=False).tr((U(1.15,1.4)*math.cos(i*.9),U(1.15,1.4)*math.sin(i*.9),.5),(-math.sin(i*.9)*38,math.cos(i*.9)*38,0)) for i in range(9)]
@prop
def s_module():
    o=[box((6.1,4.1,.24),'#59605f',.03,mat='concrete').tr((0,0,.02))]+[box((1.44,.94,.03),['#6c7477','#626a6d','#757d80'][(i+j)%3],.01,mat='metal').tr((-2.25+1.5*i,-1.44+.98*j,.15)) for i in range(4) for j in range(4)]
    def wall(x,y,w,r,op=()):
        n=int(w);z=[]
        for i in range(n):
            if i in op:continue
            H=1.75+U(-.02,.02) if U(0,1)<.8 else U(1.,1.5);c=MT[int(U(0,3))];q=[box((.97,.1,H),c,.02,mat='rusty').tr((0,0,H/2+.1))]+[box((.05,.05,H-.1),'#59605f',.01,mat='metal').tr((dx,-.07,H/2+.1)) for dx in(-.3,0,.3)]
            q+=[box((.98,.13,.1),'#c9922f',.01,mat='rusty').tr((0,0,.62)),box((.98,.14,.08),'#3d4246',.01,mat='metal').tr((0,0,.16))]+[bolt(dx,-.075,zz,.016) for dx in(-.42,.42) for zz in(.3,.9,H-.1)]
            if U(0,1)<.25 and H>1.6:q+=[box((.5,.13,.36),'#1f2628',.02,mat='metal').tr((0,0,1.32)),box((.42,.14,.28),'#8fa9b0',.01,mat='ice').tr((0,0,1.32))]
            for p in q:p.tr((-w/2+.5+i,0,0));p.tr((0,0,0),(0,0,r));p.tr((x,y,0))
            z+=q
        return z
    o+=wall(0,1.95,6,0)+wall(-2.95,0,4,90)+wall(2.95,0,4,-90)+wall(-2,-1.95,2,0)+wall(2,-1.95,2,0)
    o+=[box((.16,.16,2.1),'#4b555b',.02,mat='metal').tr((x,y,1.15)) for x in(-2.95,-1,1,2.95) for y in(-1.95,1.95) if not(abs(x)==1 and y>0)]+[box((.6,.07,.1),'#ffb08a',0,glow=True).tr((0,1.86,1.74)),box((.72,.1,.16),'#3d4246',.02,mat='metal').tr((0,1.9,1.74))]
    o+=[tube([(-2.8,1.8,1.6),(0,1.8,1.62),(2.8,1.8,1.6),(2.82,-1.7,1.6)],[.05]*4,'#8a4538',8,mat='rusty'),tube([(-2.8,1.76,1.45),(2.7,1.76,1.45)],[.03]*2,'#7d868b',7,mat='metal'),box((.7,.35,1.3),'#66745a',.03,mat='rusty').tr((-2.4,1.62,.8)),box((1.5,.6,.06),'#7d868b',.02,mat='metal').tr((1.7,1.5,.85))]+[box((.05,.5,.72),'#59605f',.01,mat='metal').tr((x,1.5,.5)) for x in(1.,2.4)]+[box((.3,.2,.22),'#3d4246',.03,mat='metal').tr((1.4,1.5,1.0)),cyl(.06,.18,10,'#d8d2c0').tr((1.95,1.45,.88)),tube([(-1.2,-.4,.17),(-.5,-.2,.17),(.3,-.7,.17),(1.2,-.3,.17)],[.02]*4,'#1a1a1c',5)];return o
@prop
def s_lamp():return [lathe([(.2,0),(.2,.06),(.09,.12),(.065,.3)],12,'#4b555b',mat='metal'),cyl(.055,3.9,10,'#5d666a',mat='rusty').tr((0,0,.2)),tube([(0,0,4.0),(0,-.25,4.35),(0,-.7,4.48),(0,-1.05,4.42)],[.045]*4,'#5d666a',9,mat='metal'),lathe([(.28,0),(.25,.08),(.12,.17),(.05,.24)],14,'#3d4246',mat='metal').tr((0,-1.12,4.22)),ell((.17,.17,.06),'#ffe2a0',12,6,glow=True).tr((0,-1.12,4.2)),box((.16,.1,.24),'#66745a',.015,mat='rusty').tr((0,-.08,1.2)),tube([(.05,0,.25),(.07,0,2.),(.05,0,3.9)],[.012]*3,'#1a1a1c',5)]
@prop
def bag():
    o=[lathe([(.0,0),(.2,.01),(.28,.1),(.29,.24),(.22,.4),(.1,.48),(.075,.52)],16,'#7a6142',cap=False,mat='cloth').noise(.035,6),lathe([(.075,.51),(.13,.6),(.15,.64)],14,'#8a7050',cap=False,mat='cloth').noise(.02,8)]
    return o+[tube([(.085*math.cos(a),.085*math.sin(a),.505+.004*a) for a in np.linspace(0,12.6,22)],[.014]*22,'#c9a878',5),tube([(.08,-.03,.5),(.16,-.12,.42),(.17,-.2,.3)],[.012,.012,.008],'#c9a878',5),box((.12,.01,.13),'#8a3b2e',.0,mat='cloth').tr((.05,-.27,.2),(8,0,12))]
# ---- мелкие предметы, вторая версия ----
def ingot(c):
    def one():
        v=[(-.19,-.075,0),(.19,-.075,0),(.19,.075,0),(-.19,.075,0),(-.165,-.05,.075),(.165,-.05,.075),(.165,.05,.075),(-.165,.05,.075)];return [Part(v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c,smooth=False,mat='metal'),box((.12,.03,.008),c,.002,mat='metal').tr((0,0,.076))]
    o=[]
    for x,y,z,r in((0,-.09,0,3),(0,.09,0,-4),(0,0,.078,38)):o+=[q.tr((x,y,z),(0,0,r)) for q in one()]
    return o
def fold(c,c2):
    o=[]
    for i in range(3):o+=[box((.42-.02*i,.3-.015*i,.05),c,.022,mat='fur').tr((U(-.01,.01),U(-.01,.01),.035+.06*i),(0,0,i*5-4)).noise(.012,9)]
    A=[(.2*math.cos(a),.14*math.sin(a),.17) for a in np.linspace(0,6.283,40)]
    for p in A:o.append(leafq((p[0],p[1],p[2]-U(0,.12)),math.atan2(p[1],p[0]),U(.05,.09),.012,c,c2,-.25))
    return o+[tube([(-.03,-.165,.02),(-.03,-.165,.18),(-.03,0,.2),(-.03,.165,.18),(-.03,.165,.02)],[.012]*5,c2,6,mat='leather')]
def bottle(c,glow=False):
    o=[lathe([(.07,.15),(.062,.195),(.034,.215),(.032,.275),(.04,.28),(.04,.295),(.032,.3)],18,'#b9d2cf',mat='ice',cap=False),lathe([(.0,.0),(.07,.0),(.088,.02),(.096,.08),(.092,.13),(.076,.17),(.0,.172)],18,c,mat='ice'),lathe([(.02,.1),(.03,.12),(.02,.14)],10,'#ffffff',mat='ice').tr((-.06,-.066,-.01))]+([lathe([(.0975,.07),(.0975,.082)],18,c,cap=False,glow=True)] if glow else [])+[cyl(.029,.05,10,'#9a7a52',mat='bark').tr((0,0,.29))]
    return o+[tube([(.036*math.cos(a),.036*math.sin(a),.235+.002*a) for a in np.linspace(0,12.6,20)],[.006]*20,'#c9b98a',4),box((.09,.006,.07),'#d8cfa8',.0,mat='cloth').tr((0,-.096,.085))]
def meat(c,f):return [ell((.18,.12,.075),c,16,10,mat='skin').tr((0,0,.08)).noise(.03,7),ell((.186,.128,.04),f,16,8,mat='skin').tr((.01,.01,.055)).noise(.025,8),tube([(.12,0,.08),(.22,0,.09),(.31,0,.1)],[.024,.017,.02],'#eee6d0',9,mat='bone'),ell((.028,.024,.026),'#eee6d0',9,7,mat='bone').tr((.325,.018,.1)),ell((.028,.024,.026),'#eee6d0',9,7,mat='bone').tr((.325,-.018,.1))]+[tube([(-.12+.07*i,-.1,.1),(-.1+.07*i,0,.155),(-.12+.07*i,.09,.1)],[.004,.008,.004],f,4) for i in range(4)]
def bowl(c,bits):return [lathe([(.0,.0),(.09,.0),(.16,.04),(.2,.12),(.205,.14),(.19,.14),(.183,.11)],22,'#7a5c3e',mat='planks',cap=False),ell((.187,.187,.012),c,22,6,mat='skin').tr((0,0,.118)),tube([(.05,.02,.13),(.2,.1,.2),(.3,.15,.26)],[.018,.012,.014],'#8a6a48',7,mat='bark')]+[rock(U(.022,.036),bits,1,.3,(1,1,.6),i).tr((.12*math.cos(i*2.1)*U(.4,1),.12*math.sin(i*2.1)*U(.4,1),.128)) for i in range(9)]+[leafq((U(-.1,.1),U(-.1,.1),.128),U(0,6),.04,.012,'#5f8a3a','#8fbf62',.1) for i in range(4)]

IT=dict(i_wood=M['log'],i_core=lambda:[cyl(.1,.9,8,'#4a3423').tr((-.45,y,z),(0,90,0)) for y,z in((-.1,.1),(.1,.1),(0,.27))]+[cyl(.08,.905,8,'#d29a5a').tr((-.4525,y,z),(0,90,0)) for y,z in((-.1,.1),(.1,.1),(0,.27))],
 i_stone=lambda:lump('#8a8c89'),i_flint=lambda:[rock(.15,'#3a3d44',1,.5,(1.3,.7,.6),3).tr((0,0,.06)),rock(.1,'#565a63',1,.5,(1.2,.7,.6),4).tr((.16,.1,.04))],i_fiber=lambda:grass('#8a9a4a','#c9c97a',26,.5,.07,.014)+[tube([(-.07,0,.2),(0,-.07,.2),(.07,0,.2),(0,.07,.2),(-.07,0,.2)],[.014]*5,'#8a6a48',4)],
 i_resin=lambda:[ell((.12,.1,.09),'#e09a2a',9,6).tr((0,0,.08)),ell((.07,.07,.06),'#f0b84a',8,5).tr((.12,.06,.05))],i_hide=lambda:fold('#8a6240','#c9a878'),i_pelt=lambda:fold('#8c8d90','#4d4f55'),i_fur=lambda:fold('#e6eef2','#8fa3ad'),i_cloth=lambda:fold('#c9922f','#2a2a2c'),
 i_bone=lambda:[tube([(-.22,0,.05),(.22,0,.05)],[.028,.028],'#e6dec8',6)]+[ell(.045,'#e6dec8',6,5).tr((x*.23,y,.05)) for x in(-1,1) for y in(-.03,.03)],i_feather=lambda:[Part([(0,0,.02),(.05,.1,.03),(.05,.32,.04),(0,.45,.02),(-.05,.32,.04),(-.05,.1,.03)],[(0,1,2,3,4,5)],'#5a6472',smooth=False),tube([(0,-.12,.03),(0,.4,.035)],[.008,.004],'#e6dec8',4)],
 i_berry=lambda:[ell(.06,'#d23a4a',8,6).tr(p) for p in((0,0,.06),(.1,.02,.06),(.04,.1,.06),(.05,.04,.14))]+fronds(3,.16,.04,'#4f7a3a','#7fa04a'),i_frostberry=lambda:[ell(.055,'#7fd4ff',8,6,glow=True).tr(p) for p in((0,0,.06),(.1,.02,.06),(.04,.1,.06),(.05,.04,.14))]+fronds(3,.16,.04,'#50666a','#e8f0f3'),i_mushroom=lambda:shroom('#b5552f',1.4,False,2),i_mushroom_blue=lambda:shroom('#59b8ff',1.4,True,2),i_herb=M['herb'],i_reed=lambda:M['reed']()[:14],
 i_meat=lambda:meat('#b5473a','#e8b8a0'),i_meat_c=lambda:meat('#7a4426','#b07a45'),i_coal=lambda:lump('#26262a'),i_copper_ore=lambda:lump('x','#b8683a'),i_tin_ore=lambda:lump('x','#d5d8e0'),i_iron_ore=lambda:lump('x','#a2452a'),i_star_ore=lambda:lump('x','#cfe6ff',True),
 i_copper=lambda:ingot('#c0703c'),i_tin=lambda:ingot('#cfd2da'),i_bronze=lambda:ingot('#b8893a'),i_iron=lambda:ingot('#7f8993'),i_star=lambda:ingot('#cfe6ff'),i_crystal=lambda:[cone(.06,.3,'#6ff0e0',5,glow=True,smooth=False).tr((.08*i-.08,0,0),(0,20*i-20,0)) for i in range(3)],
 i_scrap=lambda:[box((.3,.2,.04),'#6c7477',.01).tr((0,0,.03),(5,8,20)),box((.2,.12,.05),'#8a4538',.01).tr((.08,.05,.09),(12,-10,60)),cyl(.05,.12,8,'#4b555b').tr((-.1,-.05,.05))],i_board=lambda:[box((.32,.24,.02),'#2f6a45',.0).tr((0,0,.03)),box((.08,.08,.03),'#1a1a1c').tr((-.05,.02,.05)),box((.05,.1,.03),'#1a1a1c').tr((.08,-.03,.05))]+[ell(.014,'#e0c27a',5,4).tr((-.13+.04*i,-.09,.045)) for i in range(7)],i_battery=lambda:[cyl(.08,.24,9,'#3d4246'),cyl(.082,.1,9,'#6ff0e0',glow=True).tr((0,0,.07)),cyl(.03,.03,7,'#c9ced1').tr((0,0,.24))],
 i_gland=lambda:[ell((.12,.09,.08),'#7fae3a',9,6).tr((0,0,.08)),ell(.05,'#c9e06a',7,5,glow=True).tr((.08,.03,.12))],i_glow=lambda:[ell(.11,'#d8ffb0',10,7,glow=True).tr((0,0,.13)),lathe([(.13,.05),(.14,.12)],9,'#4d5b45',cap=False)],i_chain=lambda:[tube([(.07*math.cos(a)+.12*i,.045*math.sin(a) if i%2 else 0,.08+(0 if i%2 else .045*math.sin(a))) for a in np.linspace(0,6.283,9)],[.014]*9,'#6a5a50',4) for i in range(-2,3)],i_icecore=lambda:[rock(.16,'#a8e4ff',1,.25,(1,1,1.1),3,glow=True).tr((0,0,.16)),rock(.19,'#8fc4dc',1,.3,(1,1,.5),5).tr((0,0,.05))],
 i_tok1=lambda:[tube([(0,0,0),(.05,0,.2),(.16,0,.36),(.14,0,.55)],[.035,.03,.022,.006],'#e6d9b4',6),tube([(.05,0,.2),(-.1,0,.34)],[.022,.005],'#e6d9b4',5),tube([(.15,0,.36),(.27,0,.44)],[.018,.005],'#e6d9b4',5)],i_tok2=lambda:[ell((.12,.1,.14),'#ff8a2a',10,7,glow=True).tr((0,0,.17))]+[tube([(.05*math.cos(i),.05*math.sin(i),0),(.14*math.cos(i),.12*math.sin(i),.16),(.05*math.cos(i+.4),.05*math.sin(i+.4),.33)],[.02,.022,.008],'#4a3a28',5) for i in range(6)],i_tok3=lambda:[bell(.32,'#6a8a68')],i_tok4=lambda:[box((.22,.22,.22),'#4b555b',.04).tr((0,0,.16)),ell(.1,'#5ff0dd',9,6,glow=True).tr((0,-.08,.16)),box((.3,.05,.05),'#c9922f').tr((0,0,.29))],i_tok5=lambda:[tube([(-.2,0,.05),(-.05,0,.12),(.1,0,.24),(.2,0,.42)],[.02,.04,.06,.1],'#cfe8f2',8),tube([(.17,0,.38),(.2,0,.43)],[.1,.11],'#b5803f',8)],i_tok6=lambda:[lathe([(.15,-.02),(.15,.02)],12,'#d8d6cc'),ell(.03,'#9fd8ff',6,4,glow=True).tr((.05,-.05,.03)),ell(.03,'#9fd8ff',6,4,glow=True).tr((-.05,-.05,.03))],
 i_soup=lambda:bowl('#b5722a','#e0c27a'),i_stew=lambda:bowl('#7a3a22','#c9a05a'),i_bluesoup=lambda:bowl('#4a7ab5','#a8d8ff'),i_jam=lambda:bottle('#b52a3a'),i_sausage=lambda:[tube([(-.2,0,.05),(-.05,.06,.06),(.1,.04,.06),(.2,-.06,.05)],[.03,.045,.045,.03],'#8a3b2a',8)],i_pie=lambda:[lathe([(.17,0),(.2,.05),(.17,.1),(0,.13)],12,'#c98f45'),box((.24,.02,.02),'#8a5a2a').tr((0,0,.12)),box((.02,.24,.02),'#8a5a2a').tr((0,0,.12))],i_can=lambda:[cyl(.1,.22,11,'#9aa3a6'),cyl(.102,.13,11,'#8a4538').tr((0,0,.045))],i_roast=lambda:meat('#5d3018','#9a5a2a'),i_feast=lambda:[lathe([(.26,0),(.28,.03)],12,'#9aa3a6')]+meat('#6a3a1c','#b07a45')+[ell(.04,'#7fd4ff',7,5,glow=True).tr((.17*math.cos(i),.17*math.sin(i),.06)) for i in range(5)],
 i_m_heal=lambda:bottle('#d23a3a',True),i_m_stam=lambda:bottle('#e8c23a',True),i_m_cold=lambda:bottle('#ff8a3a',True),i_m_anti=lambda:bottle('#7fd04a',True),i_m_hum=lambda:bottle('#6ff0e0',True),i_bandage=lambda:[cyl(.08,.13,10,'#e6dec8'),cyl(.03,.135,8,'#8a7a5a'),box((.12,.02,.12),'#e6dec8').tr((.08,-.06,.065),(0,0,20))],i_bomb=lambda:[ell(.12,'#4b555b',9,7).tr((0,0,.12)),lathe([(.122,.1),(.122,.14)],10,'#6ff0e0',cap=False,glow=True),cyl(.03,.06,6,'#c9922f').tr((0,0,.23))],
 i_scroll=scroll,i_tape=lambda:[box((.3,.2,.04),'#2a2d31',.01).tr((0,0,.03)),box((.24,.09,.045),'#c9b98a').tr((0,.03,.03))]+[cyl(.03,.05,8,'#e6e6e0').tr((x*.06,-.02,.01)) for x in(-1,1)],i_note=lambda:[box((.24,.32,.006),'#d8cfa8').tr((0,0,.02),(0,0,8))]+[box((.17,.012,.01),'#4a4438').tr((0,.1-.04*i,.022),(0,0,8)) for i in range(5)],i_photo=lambda:[box((.3,.22,.008),'#e6dec8').tr((0,0,.02)),box((.25,.16,.01),'#6b6a60').tr((0,.01,.021))]+[box((.03,.07,.012),'#2a2824' if i<3 else '#c9b98a').tr((-.08+.05*i,0,.022)) for i in range(4)],i_radio=lambda:[box((.3,.1,.2),'#5a6a4c',.02).tr((0,0,.1)),ell((.06,.02,.06),'#2a2d31',9,6).tr((-.07,-.05,.1)),cyl(.008,.32,4,'#c9ced1').tr((.12,.03,.18)),ell(.015,'#ff5a3c',5,4,glow=True).tr((.08,-.055,.15))],i_key=lambda:[box((.24,.15,.01),'#c9ced1',.004).tr((0,0,.02)),box((.24,.03,.012),'#8a4538').tr((0,.05,.02)),box((.06,.07,.012),'#4b555b').tr((-.07,-.02,.021))],
 w_club=lambda:[tube([(0,0,-.16),(0,0,.3),(0,0,.72),(0,0,.8)],[.025,.035,.07,.05],'#6b4f35',7)],w_axe_stone=lambda:axe('#8a8c89',.8),w_axe_flint=lambda:axe('#4a4e58',.85),w_axe_bronze=lambda:axe('#b8893a'),w_axe_iron=lambda:axe('#8f99a3',1.1),w_axe_star=lambda:axe('#cfe6ff',1.2),w_pick_horn=lambda:pick('#e6d9b4'),w_pick_bronze=lambda:pick('#b8893a'),w_pick_iron=lambda:pick('#8f99a3'),w_pick_star=lambda:pick('#cfe6ff'),
 w_spear_flint=lambda:spear('#4a4e58'),w_spear_bronze=lambda:spear('#b8893a'),w_spear_iron=lambda:spear('#8f99a3'),w_sword_bronze=lambda:sword('#c99a48',.75),w_sword_iron=lambda:sword('#a2acb5',.9),w_sword_star=lambda:sword('#dcecff',1.,'#b5803f','#7fd8ff'),w_mace_bronze=lambda:mace('#b8893a',False),w_mace_iron=lambda:mace('#7f8993'),w_mace_bell=lambda:haft(.7)+[bell(.32,'#b5803f').tr((0,0,.6))],w_bow_wood=lambda:bow('#7a5c3e'),w_bow_core=lambda:bow('#4a3423','#b8893a'),w_bow_star=lambda:bow('#cfe6ff','#b5803f'),
 w_shield_wood=lambda:shield('#7a5c3e','#5a4330','#777d82'),w_shield_bronze=lambda:shield('#8a5b2a','#b8893a','#c99a48'),w_shield_iron=lambda:shield('#3a4a52','#8f99a3','#a2acb5'),w_hammer=lambda:haft(.45)+[box((.09,.2,.1),'#777d82',.015).tr((0,0,.45))],w_torch=lambda:[cyl(.025,.55,6,'#5a4330').tr((0,0,-.12)),ell((.05,.05,.07),'#3d342c',7,5).tr((0,0,.45))]+[p.tr((0,0,.46)) for p in fire(0,.42)],w_lantern=lambda:[cyl(.02,.2,5,'#3d4246').tr((0,0,-.1)),box((.14,.14,.2),'#d8ffb0',.02,glow=True).tr((0,0,.22)),box((.17,.17,.03),'#4b555b').tr((0,0,.11)),box((.17,.17,.04),'#4b555b',.01).tr((0,0,.34))]+[box((.015,.015,.22),'#4b555b').tr((x*.075,y*.075,.22)) for x in(-1,1) for y in(-1,1)],
 w_reson=lambda:[box((.08,.12,.3),'#4b555b',.02).tr((0,0,.12)),lathe([(.05,.25),(.06,.5),(.13,.72),(.12,.72)],10,'#b5803f',cap=False),ell(.05,'#6ff0e0',7,5,glow=True).tr((0,0,.5)),box((.04,.14,.06),'#2a2d31',.01).tr((0,.08,.0),(20,0,0)),cone(.03,.16,'#6ff0e0',5,glow=True,smooth=False).tr((0,-.08,.2),(60,0,0))],
 w_arrow_wood=lambda:arrow('#6b4f35'),w_arrow_flint=lambda:arrow('#4a4e58'),w_arrow_bronze=lambda:arrow('#b8893a'),w_arrow_iron=lambda:arrow('#a2acb5'),w_arrow_star=lambda:arrow('#6ff0e0'),
 a_1=lambda:armor('#7b5a3c','#6d4a2f'),a_2=lambda:armor('#a9743a','#c99a48'),a_3=lambda:armor('#6f7881','#8f99a3'),a_4=lambda:armor('#c9ced1','#3a4a52')+[box((.1,.02,.06),'#7ff5e6',0,glow=True).tr((0,-.16,.28))],a_5=lambda:armor('#cfe6ff','#b5803f'),
 t_cape=lambda:[lathe([(.09,.42),(.2,.3),(.27,0)],11,'#6d6e74',cap=False).tr(sc=(1,.6,1)),lathe([(.1,.4),(.14,.42),(.1,.46)],10,'#8c8d90',cap=False)],t_ears=lambda:[tube([(-.15,0,.12),(-.12,0,.26),(0,0,.32),(.12,0,.26),(.15,0,.12)],[.014]*5,'#6b4f35',5)]+[ell((.05,.07,.08),'#b5803f',8,6).tr((x*.15,0,.1)) for x in(-1,1)],t_amul=lambda:[tube([(.13*math.cos(a),0,.2+.13*math.sin(a)) for a in np.linspace(0,6.283,13)],[.008]*13,'#8a6a48',4),bell(.12,'#b5803f').tr((0,-.01,-.03))],t_belt=lambda:[lathe([(.17,0),(.17,.07)],13,'#5a3d28',cap=False),box((.09,.03,.09),'#b98a3a',.01).tr((0,-.17,.035))],
 i_arrow_fly=lambda:[cyl(.01,.8,4,'#8a6a48').tr(rot=(90,0,0)),cone(.03,.12,'#9aa0a4',4).tr((0,-.78,0),(90,0,0)),box((.06,.12,.004),'#d8d0ba').tr((0,-.08,0)),box((.004,.12,.06),'#d8d0ba').tr((0,-.08,0))],fx_orb=lambda:[ell(.16,'#ffffff',9,7,glow=True)],fx_spike=lambda:[cone(.22,1.8,'#ffffff',5,smooth=False).tr((U(-.4,.4),U(-.4,.4),-.1),(U(-20,20),U(-20,20),0)) for _ in range(5)])
IT.update(w_dag_flint=lambda:dagger('#4a4e58',flint=True),w_dag_bronze=lambda:dagger('#c99a48'),w_dag_iron=lambda:dagger('#a2acb5','#4b4038'),w_dag_star=lambda:dagger('#dcecff','#b5803f','#7fd8ff'),
 w_rod=lambda:[tube([(0,0,-.3),(0,.01,.5),(0,.05,1.2),(0,.14,1.75)],[.018,.014,.009,.004],'#8a6a48',7,mat='bark')]+grip(-.28,-.05,.02)+[lathe([(.045,0),(.05,.01),(.05,.05),(.045,.06)],12,'#b5803f',mat='metal').tr((0,-.05,.05),(0,90,0)),tube([(0,.14,1.75),(0,.5,.9),(0,.42,.4)],[.0025]*3,'#e6dcc4',3)],
 i_fish=lambda:fish_('#a9b8bf','#5a6f7a',.42),i_fish_red=lambda:fish_('#d88a5a','#8a3b2a',.46,.13),i_fish_glow=lambda:fish_('#7fd8e0','#2f5a7a',.5,.1)+[ell(.012,'#aef6ff',6,5,glow=True).tr((x,y,.0)) for x in(-.032,.032) for y in(.1,.18,.26)],i_fish_c=lambda:fish_('#a8743a','#5a3418',.42),i_kelp=lambda:[leafq((U(-.05,.05),U(-.2,.0),.01+.01*i),1.2+U(-.4,.4),U(.3,.45),.035,'#4f6a2a','#8a9a3a',.15) for i in range(8)],i_chowder=lambda:bowl('#d8c9a0','#d88a5a'),i_pearl=lambda:[ell(.07,'#e8e4f2',14,10,mat='ice').tr((0,0,.1)),lathe([(.0,0),(.14,.03),(.16,.08)],12,'#6f6a72',cap=False,mat='chitin')],
 w_flask=flask,t_box=mbox,i_box=mbox,t_fang=lambda:[tube([(-.14,0,.3),(-.08,0,.14),(0,0,.09),(.08,0,.14),(.14,0,.3)],[.008]*5,'#6b4a2c',5),tube([(0,0,.1),(.01,0,.0),(.05,0,-.1)],[.028,.022,.004],'#e6dec8',8,mat='bone')],t_ring=lambda:[tube([(.1*math.cos(a),0,.12+.1*math.sin(a)) for a in np.linspace(0,6.283,21)],[.016]*21,'#7d8a92',7,mat='metal'),ell(.03,'#6ff0e0',9,7,glow=True).tr((0,0,.235))],t_silk=lambda:fold('#d8dce0','#8a8f9a'),i_kit=lambda:[box((.34,.24,.09),'#7a5230',.03,mat='leather').tr((0,0,.05)),tube([(-.17,0,.1),(.17,0,.1)],[.045,.045],'#8a6240',9,mat='leather')]+[tube([(x,-.05,.12),(x,.12,.12)],[.01,.01],c,6,mat='metal') for x,c in((-.09,'#8f99a3'),(0,'#c99a48'),(.09,'#8f99a3'))]+[box((.05,.05,.03),'#777d82',.008,mat='metal').tr((0,-.06,.13))])
M.update(IT)
sys.modules['props']=sys.modules[__name__]
from items import IT2
M.update(IT2)
def regem(P,n):   # светящееся в предметах получает грани и объём
    if n[:2] in('i_','t_','w_','u_'):
        for p in P:
            if p.glow:p.glow=False;p.m=mid('gem')
            elif p.m==mid('metal') and n!='w_mace_bell':p.m=mid('polish')
    return P
if __name__=='__main__':
    for n in (sys.argv[1:] or M):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=regem(M[n](),n);big=n[0] in 'tbrs' and n[1]!='_' and n[:3]!='sc_' ;to_mesh(P,n,True,14 if len(P)>30 else 20,1.2 if n[:2] in('b_','r_','s_','tr') or n in('rock3','door_ice') else .5);export(n)
    print('OK',len(M))
