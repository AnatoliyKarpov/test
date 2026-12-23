import sys;sys.path.insert(0,__file__.rsplit('/',1)[0])
from mk import *
from creatures import bell
M={}
def prop(f):M[f.__name__]=f;return f
U=lambda a,b:rng.uniform(a,b)
def trunk(h,r,c,bend=.15,seg=7,top=.35,roots=True,c2=None):
    pts=[np.array([bend*math.sin(t*2.2)*h*.25,bend*math.cos(t*1.7)*h*.12,h*t]) for t in np.linspace(0,1,6)];rs=[r*(1.35 if i==0 and roots else 1)*(1-(1-top)*i/5) for i in range(6)]
    o=[tube(pts,rs,c,seg)]
    if c2:o[0].speck(c2,.18)
    if roots:
        for i in range(5):
            a=i/5*6.28+U(-.3,.3);d=np.array([math.cos(a),math.sin(a),0]);o.append(tube([d*r*.6+[0,0,r*1.4],d*r*1.7+[0,0,r*.35],d*r*2.6+[0,0,-.08]],[r*.5,r*.36,r*.12],c,5))
    return o,pts
def birch(h=6.2,s=1,c1='#5d7a2c',c2='#b4c254'):
    o,p=trunk(h,.16,'#d9d5c8',.22,7,.3,True,'#2d2a27')
    for i in range(7):
        a=i*2.4;z=h*(.5+.07*i);b=p[min(5,int(z/h*5))]*[1,1,0]+[0,0,z];d=np.array([math.cos(a),math.sin(a),.45])*(1.25-.1*i);o.append(tube([b,b+d*.6,b+d],[.05,.035,.01],'#c9c4b5',5));o.append(leaves(b+d*1.0,(.85,.85,.62),64,.3,c1,c2,s*10+i,.2))
    o.append(leaves(p[-1]+[0,0,.1],(.8,.8,.75),60,.3,c1,c2,s*10+9,.2));return o
@prop
def tree_birch():return birch()
@prop
def tree_birch2():return birch(5.2,3,'#7a6a22','#dba93c')
@prop
def tree_oak():
    o,p=trunk(4.4,.34,'#54412f',.2,9,.55)
    for i in range(8):
        a=i*2.4;z=2.4+.27*i;b=np.array([p[3][0],p[3][1],z]);d=np.array([math.cos(a),math.sin(a),.55])*(2.-.12*i);o.append(tube([b,b+d*.55,b+d],[.13,.09,.03],'#54412f',5));o.append(leaves(b+d*1.05,(1.15,1.15,.8),84,.36,'#35511f','#86a03c',40+i))
    o.append(leaves([p[-1][0],p[-1][1],5.2],(1.3,1.3,.9),90,.36,'#3b5822','#93ab43',49));return o
def conifer(h,r,n,c1,c2,snow=None,bare=0.):
    o,p=trunk(h,.2,'#4a382a',.04,7,.18)
    for i in range(n):
        t=i/(n-1);z=h*(bare+(1-bare)*(.12+.8*t));R=r*(1-t)**.8+.18;hh=R*.75+.35;k=13;v=[];f=[];nn=[];cc=[]
        for j in range(k*2):
            a=j/(k*2)*6.283+i*.7;rr=R*(1.08 if j%2==0 else .72)*U(.9,1.1);v.append((rr*math.cos(a),rr*math.sin(a),z-(.16 if j%2==0 else 0)*R-U(0,.08)));nn.append((math.cos(a)*.7,math.sin(a)*.7,.6));cc.append(lin(c2)*(1.1 if j%2==0 else .7))
        for j in range(k*2):
            a=j/(k*2)*6.283+i*.7;v.append((R*.42*math.cos(a),R*.42*math.sin(a),z+hh*.42));nn.append((math.cos(a)*.5,math.sin(a)*.5,.8));cc.append(lin(snow) if snow and U(0,1)<.75 else lin(c1)*.9+lin(c2)*.1)
        v.append((0,0,z+hh));nn.append((0,0,1));cc.append(lin(snow or c2))
        m=k*2
        for j in range(m):f.append((j,(j+1)%m,m+(j+1)%m,m+j));f.append((m+j,m+(j+1)%m,2*m))
        P=Part(v,f,'#fff',n=np.array(nn));P.c=np.array(cc);o.append(P)
    return o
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
        z=h*q.uniform(.38,.95);b=p[0]*0+[p[min(5,int(z/h*5))][0],p[min(5,int(z/h*5))][1],z];a=q.uniform(0,6.28);L=q.uniform(.6,1.5)*(1.25-z/h)*1.4;d=np.array([math.cos(a),math.sin(a),q.uniform(.2,.9)])*L;m=b+d*.5+[0,0,-.05];e=b+d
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
    for i in range(34):
        a=U(0,6.28);r=U(.7,1.9);t=np.array([r*math.cos(a),r*math.sin(a),U(3.4,4.7)-r*.3]);L=U(1.2,2.4);w=.09
        P=Part([t+[-w,0,0],t+[w,0,0],t+[w*.8,.05,-L*.6],t+[0,.1,-L],t+[-w*.8,.05,-L*.6]],[(0,1,2,3,4)],'#5d6f3c',n=np.array([[math.cos(a),math.sin(a),.5]]*5));P.grad('#83914f',t[2]-L,t[2]);o.append(P)
    o.append(leaves([0,0,4.3],(1.7,1.7,.7),110,.32,'#3b4a27','#7c8c48',5,.4));return o
@prop
def bush():return [leaves([0,0,.35],(.6,.55,.42),80,.24,'#35501f','#83a041',1)]
@prop
def bush_berry():return [leaves([0,0,.4],(.62,.58,.45),84,.22,'#2f4c22','#6d9142',2)]+[ell(.05,'#d23a4a',6,4,glow=False).tr((.58*math.cos(a)*math.cos(e),.55*math.sin(a)*math.cos(e),.42+.44*math.sin(e))) for a,e in [(i*2.4,.1+.09*(i%9)) for i in range(20)]]
@prop
def bush_snow():return [leaves([0,0,.3],(.5,.5,.36),60,.22,'#50666a','#e8f0f3',7)]+[ell(.045,'#7fd4ff',6,4,glow=True).tr((.48*math.cos(i*2.4),.48*math.sin(i*2.4),.25+.04*i)) for i in range(9)]
def fronds(n,L,w,c1,c2,up=.6,seg=4,curl=.7):
    o=[]
    for i in range(n):
        a=i/n*6.283+U(-.2,.2);d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);v=[];f=[];l=L*U(.75,1.15)
        for j in range(seg+1):
            t=j/seg;p=d*l*t*.8+np.array([0,0,l*(up*t*1.5-curl*t*t)]);ww=w*math.sin(math.pi*min(.97,t*.85+.12));v+=[p-s*ww,p+[0,0,ww*.4],p+s*ww]
        for j in range(seg):
            for k in(0,1):f.append((j*3+k,j*3+k+1,j*3+k+4,j*3+k+3))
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
@prop
def g_meadow():return grass('#ffffff','#ffffff',12,.42,.42,.032)
@prop
def g_dry():return grass('#ffffff','#ffffff',8,.5,.4,.022)
@prop
def g_moss():return grass('#ffffff','#ffffff',10,.18,.4,.045)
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
def rock1():return [rock(.75,'#7d7f7c',2,.35,(1.1,1,.8),1,'#5f7440')]
@prop
def rock2():return [rock(1.25,'#75787a',2,.4,(1,1.2,.95),2,'#5f7440'),rock(.5,'#7d7f7c',1,.35,(1,1,.8),9,'#5f7440').tr((1.1,.5,0))]
@prop
def rock3():return [rock(2.1,'#6c7072',2,.45,(1.2,1,1.25),3,'#5a6e3e'),rock(1.1,'#75787a',2,.4,(1,1,.9),5,'#5f7440').tr((1.8,-.7,0)),rock(.7,'#7d7f7c',1,.4,(1,1,.8),6,'#5f7440').tr((-1.7,.9,0))]
@prop
def rock_snow():return [rock(1.4,'#66757f',2,.42,(1.1,1,.95),4,'#eef4f7'),rock(.6,'#66757f',1,.35,(1,1,.8),9,'#eef4f7').tr((1.2,.6,0))]
@prop
def rock_ash():return [rock(1.3,'#3a3637',2,.5,(1.1,1,1.1),8),rock(.6,'#454041',1,.4,(1,1,.8),9).tr((1.1,-.6,0))]
def ore(c,base='#6d6f6e',glow=False,seed=11,spiky=False):
    o=[rock(.95,base,2,.35,(1.1,1,.85),seed)]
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
def fire(z,s=1.):return [cone(.13*s,.5*s,'#ff8a2a',6,glow=True).tr((0,0,z)),cone(.08*s,.62*s,'#ffd27a',5,glow=True).tr((.03,.02,z)),cone(.08*s,.36*s,'#ff6a1f',5,glow=True).tr((-.1*s,.05,z),(0,-14,0)),cone(.07*s,.33*s,'#ff6a1f',5,glow=True).tr((.1*s,-.05,z),(0,16,0))]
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
    o=[ell((5.,4.4,2.1),'#5b6f38',20,9).tr((0,.6,-.1)).noise(.35,.5)]
    for x in(-1,1):o+=[rock(.8,'#6a7073',1,.2,(.55,.5,1.5),7+x).tr((x*1.05,-3.6,.9))]
    return o+[rock(1.,'#6a7073',1,.15,(1.6,.6,.32),9).tr((0,-3.6,2.1)),box((1.5,.6,1.8),'#0c0b0b').tr((0,-3.3,.9))]
@prop
def r_circle():return [rock(1.,['#6a7073','#5e6467'][i%2],2,.18,(.5,.35,1.2+.25*(i%3)),50+i,'#5f7440').tr((7*math.cos(i/9*6.283),7*math.sin(i/9*6.283),.9),(U(-6,6),U(-6,6),i*40)) for i in range(9)]+[lathe([(1.6,-.2),(1.5,.3),(1.2,.45)],10,'#6a7073',smooth=False)]+[box((.08,.5,.03),'#ffb45a',0,glow=True).tr((.8*math.cos(i/6*6.28),.8*math.sin(i/6*6.28),.46),(0,0,i*60)) for i in range(6)]
@prop
def r_bell():return [box((.5,.5,5.5),POST,.06).tr((x*2.2,0,2.6),(0,-x*6,0)) for x in(-1,1)]+[box((5.4,.5,.5),POST,.06).tr((0,0,5.2)),bell(2.2,'#6d7f58').tr((0,0,2.6)),box((.12,.12,.5),'#3b3026').tr((0,0,4.95))]
@prop
def r_tent():
    c='#6d7446';v=[(-1.4,-1.6,0),(1.4,-1.6,0),(1.4,1.6,0),(-1.4,1.6,0),(0,-1.6,1.75),(0,1.6,1.75)]
    return [Part(v,[(0,3,5,4),(1,4,5,2),(3,2,5)],c,smooth=False),cyl(.04,1.85,5,POST).tr((0,-1.6,0)),box((.8,1.7,.12),'#8a7a5a',.04).tr((.3,0,.06))]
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
def fold(c,c2):return [box((.42,.3,.06),c,.025).tr((0,0,.04+.065*i),(0,0,i*5)) for i in range(3)]+[tube([(-.03,-.17,.1),(-.03,0,.22),(-.03,.17,.1)],[.015]*3,c2,4)]
def armor(c,c2):return [lathe([(.16,0),(.19,.14),(.22,.3),(.16,.4),(.08,.43)],12,c,cap=False).tr(sc=(1,.7,1)),lathe([(.165,.0),(.175,.05)],12,c2,cap=False).tr(sc=(1,.72,1))]+[ell((.09,.09,.07),c2,8,5).tr((x*.22,0,.35)) for x in(-1,1)]
def scroll():return [tube([(-.2,0,.05),(.2,0,.05)],[.05,.05],'#d8c79a',9),tube([(-.03,0,.05),(.03,0,.05)],[.056,.056],'#8a3b2e',9)]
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
M.update(IT)
if __name__=='__main__':
    for n in (sys.argv[1:] or M):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=M[n]();big=n[0] in 'tbrs' and n[1]!='_' ;to_mesh(P,n,True,14 if len(P)>30 else 20,1.2 if n[:2] in('b_','r_','s_','tr') or n in('rock3','door_ice') else .5);export(n)
    print('OK',len(M))
