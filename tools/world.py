# Запекание острова: высоты, биомы, цвет земли, дороги, реки, места, ресурсы
import numpy as np,json,os,math
from scipy.ndimage import gaussian_filter,zoom,map_coordinates,distance_transform_edt
from scipy.spatial import cKDTree
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data');N=1024;C=2.;H=N*C/2;r=np.random.default_rng(1974)
def fbm(fr,o=5,seed=0,g=.5):
    q=np.random.default_rng(seed);y=np.zeros((N,N));a=1;t=0
    for i in range(o):
        n=int(fr*2**i)+3;y+=a*map_coordinates(q.normal(size=(n+2,n+2)),np.mgrid[0:N,0:N]/N*(n-1)+.5,order=3,mode='nearest');t+=a;a*=g
    return y/t
zz,xx=np.mgrid[0:N,0:N]*C-H+C/2
wx=xx+fbm(9,3,1)*95;wz=zz+fbm(9,3,2)*95
sites=[(1,0,800),(1,-300,720),(1,300,660),(1,0,560),(1,520,580),(1,235,520),(1,200,560),(1,-540,560),(2,0,220),(2,-260,330),(2,270,270),(2,0,20),(2,-160,80),(2,170,40),(2,540,320),(2,-500,330),(3,-560,-60),(3,-660,120),(3,-420,-150),(3,-620,-260),(4,500,-150),(4,660,0),(4,620,-330),(4,400,-40),(4,770,-180),(5,-250,-450),(5,60,-560),(5,300,-560),(5,-460,-540),(5,0,-360),(5,480,-640),(5,-120,-680),(5,180,-700),(6,0,-850),(6,-50,-815),(6,55,-815)]
t=cKDTree([s[1:] for s in sites]);_,i=t.query(np.stack([wx.ravel(),wz.ravel()],1));bio=np.array([s[0] for s in sites])[i].reshape(N,N)
rad=np.hypot(xx/.93,(zz+10)*.985);edge=925+fbm(7,5,3)*120;land=np.clip((edge-rad)/110,-1,1)
land=np.where(np.hypot(xx,zz+830)<130,np.maximum(land,.6),land)
W=np.stack([gaussian_filter((bio==b).astype(float),9) for b in range(1,7)]);W/=W.sum(0)
hill=fbm(12,5,4);big=fbm(5,3,5);rid=1-abs(fbm(8,4,6))*1.6
base=[2.6+hill*2.2+big*1.5,4.8+hill*5.5+big*3,.55+hill*1.1,5.5+hill*4.5+big*2,11+hill*7+np.clip(rid,0,1)*7,3.+hill*.6]
h=sum(w*b for w,b in zip(W,base));h=np.where(land>0,h*np.clip(land*1.7,0,1)**.8+.1,land*7)
P={}
def poi(n,x,z,rr,kind=''):P[n]=dict(x=x,z=z,r=rr)
for a in(('camp',0,800,16),('village',-70,600,34),('circle1',240,520,24),('relay',-150,235,14),('circle2',165,175,24),('circle3',-570,-70,26),('station',480,-160,44),('circle4',630,-330,28),('bunker',-210,-480,14),('circle5',60,-570,28),('gate',20,-690,14),('circle6',0,-835,48),('bell',0,-908,12)):poi(*a)
def dist_poly(pts,wob=26,seed=9):
    n1=fbm(26,3,seed)*wob*.5;n2=fbm(26,3,seed+1)*wob*.5;X=xx+n1;Z=zz+n2;d=np.full((N,N),1e9)
    for (x0,z0),(x1,z1) in zip(pts,pts[1:]):
        dx,dz=x1-x0,z1-z0;u=np.clip(((X-x0)*dx+(Z-z0)*dz)/(dx*dx+dz*dz),0,1);d=np.minimum(d,np.hypot(X-x0-u*dx,Z-z0-u*dz))
    return d
roads=[[(0,800),(20,700),(-70,600),(-90,480),(-60,360),(-150,235)],[(-70,600),(90,540),(240,520)],[(-60,360),(80,280),(165,175),(110,40),(40,-120),(20,-330),(60,-570),(20,-690),(0,-800)],[(110,40),(280,-20),(480,-160),(630,-330)],[(-150,235),(-280,120),(-420,20),(-570,-70)],[(20,-330),(-120,-420),(-210,-480)]]
road=np.minimum.reduce([dist_poly(p) for p in roads])
river=dist_poly([(150,-430),(210,-260),(120,-120),(-60,60),(-20,180),(60,400),(330,430),(480,680),(520,900)],70,21);riv2=dist_poly([(-330,-330),(-500,-180),(-480,60),(-640,300),(-900,380)],80,31)
rv=np.minimum(river,riv2)
# сгладить дороги, прорезать реки (с бродами)
hs=gaussian_filter(h,5);k=np.clip(1-road/9,0,1);h=h*(1-k*.8)+hs*k*.8
bank=np.clip(1-rv/34,0,1);bank=bank*bank*(3-2*bank);bed=np.where(road<10,-.35,-1.0);h=np.where(land>0,h*(1-bank)+np.minimum(h,.9)*bank,h);cut=np.clip(1-rv/9,0,1)**.6;h=np.where(land>-.2,h*(1-cut)+np.minimum(h,bed)*cut,h)
# топи
pool=np.clip((fbm(40,3,41)-.35)*2.4,0,1)*np.clip(W[2]*1.6-.5,0,1);h-=pool*1.3
# места
for n,p in P.items():
    d=np.hypot(xx-p['x'],zz-p['z']);m=d<p['r'];lv=max(1.0,np.median(h[m]));lv={'camp':1.6,'circle3':.5,'circle6':1.2}.get(n,lv);k=np.clip((p['r']*1.7-d)/(p['r']*.7),0,1);k=k*k*(3-2*k);h=h*(1-k)+lv*k;p['y']=float(lv)
# кратер Чаши
d=np.hypot(xx,zz+850);rim=np.exp(-((d-112)/17)**2)*20;gap=np.clip(1-abs(xx-10)/14,0,1)*(zz>-850);h+=rim*(1-np.minimum(1,gap*1.8))*(land>0)
h=np.where(road<7,np.maximum(h,-.35),h);h=gaussian_filter(h,.8);sl=np.hypot(*np.gradient(h,C))
n1=fbm(60,4,51);n2=fbm(170,3,52)
b2=np.argmax(W,0)+1;b2=np.where(h<-.5,0,b2);
def Hh(x,z):return float(map_coordinates(h,[[ (z+H)/C-.5],[(x+H)/C-.5]],order=1,mode='nearest')[0])
def Bb(x,z):return int(b2[min(N-1,max(0,int((z+H)/C))),min(N-1,max(0,int((x+H)/C)))])
RD=lambda x,z:road[min(N-1,max(0,int((z+H)/C))),min(N-1,max(0,int((x+H)/C)))]
S=[];U=r.uniform
def st(m,x,z,rot=0,k='',a='',s=1.,dy=0):S.append([m,round(float(x),2),round(float(z),2),round(float(rot),2),k,a,round(float(s),2),dy])
def at(n):p=P[n];return p['x'],p['z']
zones=[] # x,z,r,моб,кол-во
# --- лагерь
x,z=at('camp');st('r_boat',x+9,z+12,1.2,'','',1.1);st('r_tent',x-4,z-3,.5);st('r_tent',x+4,z-5,-.4);st('i_radio',x-1,z-1,.3,'radio','',1.6);st('i_note',x-4,z-1.6,0,'note','camp',1.5);st('s_crate',x+7,z-1,.2,'chest','start');st('r_skel',x-9,z+5,1);st('b_waystone',x+2,z-12,0,'way','camp');st('r_rune',x+28,z-60,.2,'note','s1');st('bones',x-6,z+7,1)
# --- деревня
x,z=at('village')
for i,(a,rr) in enumerate(((.3,14),(1.6,15),(2.9,14.5),(4.1,16),(5.4,15))):
    px,pz=x+rr*math.cos(a),z+rr*math.sin(a);st('r_house',px,pz,a+1.57);st('chest_old',px+1,pz-.6,a,'chest','meadow');st('b_table',px-1.4,pz,a)
st('b_table',x+1,z+1,.3);st('i_soup',x+1,z+1,0,'note','village',1.4,.8);st('b_campfire',x-2,z-1);st('b_waystone',x-8,z+6,.4,'way','village');st('b_chime',x+6,z-7,.6);st('i_tape',x+15*math.cos(1.6)-1.4,z+15*math.sin(1.6),0,'note','t01',1.6,.78);st('i_scroll',x+16*math.cos(4.1),z+16*math.sin(4.1)+1,.4,'scroll','b_chime',1.6,.1)
for i in range(14):st('b_palisade',x+31*math.cos(i*.22+2.2),z+31*math.sin(i*.22+2.2),-(i*.22+2.2)+1.57)
def circle(n,note,nx,nz,m='r_circle'):
    x,z=at(n);st(m,x,z);st('altar',x,z,0,'altar',n);
    if note:st('r_rune',x+nx,z+nz,.3,'note',note)
    st('b_waystone',x-(17 if n!='circle6' else 30),z+13,.5,'way',n)
circle('circle1','circle',9,9);circle('circle2',None,0,0);x,z=at('circle2');st('r_barrow',x,z-19,0);st('i_scroll',x+3,z-14,0,'scroll','w_bow_core',1.6,.1)
circle('circle3','swamp1',10,8);x,z=at('circle3');st('r_bell',x,z-13,0);st('i_tape',x+2,z-6,0,'tape4','t04',1.8,.1);st('r_house',x+18,z+6,.6)
circle('circle4','ash3',10,9);x,z=at('circle4')
for i in range(5):st('s_module',x-14+7*i,z-19,0);
for s in(-1,1):st('s_tank',x+s*15,z-4);st('s_lamp',x+s*12,z+10,s*1.57)
circle('circle5','snow2',11,8);x,z=at('circle5');st('r_grave',x+16,z-12,.3);st('r_grave',x+19,z-10,.2);st('r_grave',x+22,z-11,.4)
x,z=at('gate');st('door_ice',x,z,0,'gate','',1.3)
x,z=at('circle6');st('altar',x,z,0,'altar','circle6')
for i in range(12):a=i/12*6.283;st('ice_spike' if i%2 else 'crystal_big',x+42*math.cos(a),z+42*math.sin(a),a,'','',1.4)
st('b_waystone',12,-775,.5,'way','circle6');x,z=at('bell');st('r_bell',x,z,0,'bell','',1.5);st('i_tape',x+5,z+4,0,'note','t08',1.8,.1)
# --- ретранслятор
x,z=at('relay');st('s_antenna',x,z-4);st('s_term',x+3,z+2,0,'relay','');st('s_gen',x-5,z,.4);st('i_note',x+3.6,z+3.4,0,'note','relay',1.5,.1);st('s_crate',x-4,z+5,.3,'chest','forest');st('b_waystone',x+10,z+7,0,'way','relay');[st('s_fence',x-9+2*i,z-10) for i in range(9)]
# --- станция
x,z=at('station')
for i,(dx,dz,rt) in enumerate(((-22,-16,0),(-8,-22,0),(10,-20,0),(26,-10,-1.57),(24,10,-1.57),(-26,6,1.57))):
    st('s_module',x+dx,z+dz,rt);st('s_crate',x+dx+1,z+dz+.6,rt,'chest','ash')
for i,(dx,dz) in enumerate(((-15,4),(4,14),(15,-4))):st('s_gen',x+dx,z+dz,i*1.1,'gen',str(i))
st('s_reactor',x,z-3);st('s_antenna',x-30,z-28,.4);st('s_term',x-22,z-15,0,'note','ash1');st('s_term',x+10,z-20.5,0,'note','ash2');st('b_waystone',x-4,z+30,0,'way','station');st('i_tape',x-8,z-21.5,0,'note','t03',1.7,.2);st('i_tape',x+25,z+9,0,'note','t05',1.7,.2);st('i_photo',x+26,z-10,0,'note','photo',1.6,.2)
for i in range(8):st('s_lamp',x+34*math.cos(i*.785),z+34*math.sin(i*.785),-i*.785+1.57)
for i in range(10):st('s_barrel' if i%2 else 's_scrap',x+U(-30,30),z+U(-30,30),U(0,6))
for i in range(40):
    a=i/40*6.283
    if abs(math.sin(a)-1)>.03 and r.random()<.8:st('s_fence',x+42*math.cos(a),z+42*math.sin(a),-a+1.57,'','',1.6)
zones+=[(x,z,34,'hazmat',6),(x+20,z+20,24,'probe',3)]
x,z=at('bunker');st('s_bunker',x,z-3);st('i_note',x+2,z+1.6,0,'note','snow3',1.6,.1);st('b_waystone',x+9,z+6,0,'way','bunker');st('s_crate',x-3,z+2,.2,'chest','snow');st('i_tape',x-1.2,z+1.5,0,'note','t06',1.7,.1)
x,z=at('camp')
# --- малые места
used=[(p['x'],p['z'],p['r']) for p in P.values()]
def spot(b,rr=10,tries=4000,rmin=12):
    for _ in range(tries):
        x,z=U(-960,960),U(-960,960)
        if Bb(x,z)!=b or Hh(x,z)<.7 or RD(x,z)<rmin:continue
        q=[Hh(x+dx,z+dz) for dx,dz in((-6,0),(6,0),(0,-6),(0,6))]
        if max(q)-min(q)>3.2 or min(q)<.5:continue
        if all(math.hypot(x-a,z-c)>rr+d+28 for a,c,d in used):used.append((x,z,rr));return x,z
    raise Exception(b)
mini=[]
def ruin(b,loot,mob,n,extra=None,house='r_house'):
    x,z=spot(b);a=U(0,6.28);st(house,x,z,a);st('chest_old' if b<4 else 's_crate',x+.8,z+.4,a,'chest',loot)
    if mob:zones.append((x,z,9,mob,n))
    if extra:st(extra[0],x-1.6,z-.4,U(0,6),extra[1],extra[2],1.6,.1)
    mini.append((x,z))
def camp(b,loot,note=None,scroll=None,mob=None,n=0):
    x,z=spot(b,7);st('r_tent',x,z,U(0,6));st('b_campfire',x+2.6,z+1);st('bag',x+1.6,z-1.6,U(0,6),'chest',loot);st('r_skel',x-2.6,z+1.6,U(0,6))
    if note:st('i_tape' if note[0]=='t' and note[1:].isdigit() else 'i_note',x+3.4,z-.4,U(0,6),'note',note,1.6,.1)
    if scroll:st('i_scroll',x-1.4,z+2.4,U(0,6),'scroll',scroll,1.6,.1)
    if mob:zones.append((x,z,10,mob,n))
def stone(b,note=None,scroll=None):
    x,z=spot(b,6);st('r_rune',x,z,U(-.6,.6),'note' if note else '',note or '');
    if scroll:st('i_scroll',x+1.5,z+1.2,U(0,6),'scroll',scroll,1.6,.1)
    for i in range(5):st('rock1',x+4*math.cos(i*1.26+.5),z+4*math.sin(i*1.26+.5),i,'','',.6)
ruin(1,'meadow','boar',2,('i_scroll','scroll','b_garden'));ruin(1,'meadow',None,0,('i_scroll','scroll','m_heal'));ruin(1,'meadow','husk',2);ruin(1,'meadow',None,0);camp(1,'meadow',None,'t_belt');camp(1,'meadow')
x,z=spot(1,8);st('r_barrow',x,z,U(-.5,.5));st('chest_old',x+2.6,z+4.6,.3,'chest','forest')
ruin(2,'forest','wood',2,('i_scroll','scroll','b_waystone'));ruin(2,'forest','spider',3,('i_scroll','scroll','w_mace_bronze'));ruin(2,'forest',None,0);ruin(2,'forest','wood',3);camp(2,'forest','forest1');camp(2,'forest','forest2');camp(2,'forest','t02',None,'wolf',3);stone(2,'s2');stone(2,None,'t_cape');camp(2,'forest',None,'i_pie')
x,z=spot(2,6);st('r_grave',x,z,.2,'note','grave');st('flower1',x+.6,z+.8,0)
x,z=spot(2,8);st('r_barrow',x,z,.2);st('chest_old',x-2.6,z+4.6,.3,'chest','forest');zones.append((x,z+5,8,'bear',1))
ruin(3,'swamp','drowned',4,('i_scroll','scroll','w_mace_iron'));ruin(3,'swamp','drowned',3);ruin(3,'swamp','toad',3,('i_scroll','scroll','m_anti'));camp(3,'swamp','swamp2');stone(3,'s3');stone(3,None,'t_ears');x,z=spot(3,8);st('r_boat',x,z,2.);st('chest_old',x,z+.5,0,'chest','swamp')
for i in range(4):x,z=spot(4,8);st('s_module',x,z,U(0,6));st('s_crate',x+1,z,U(0,6),'chest','ash');zones.append((x,z,10,['hazmat','probe','shard','hazmat'][i],3));st('i_scroll',x-1,z+.5,0,'scroll',['w_reson','a_4','m_hum','i_bomb'][i],1.6,.2)
stone(4,'s4');camp(4,'ash','t07');x,z=spot(4,8);st('s_scrap',x,z);st('s_scrap',x+2,z+1,2);st('s_antenna',x-3,z-3,.4);st('s_crate',x+3,z-1,0,'chest','ash')
ruin(5,'snow','brute',2,('i_scroll','scroll','w_mace_bell'));ruin(5,'snow','wolf2',4,('i_scroll','scroll','a_5'));ruin(5,'snow','brute',2,('i_scroll','scroll','w_sword_star'));camp(5,'snow','snow1');camp(5,'snow',None,'i_feast');stone(5,'s5');stone(5,None,'t_amul');stone(5,None,'w_bow_star');x,z=spot(5,8);st('s_module',x,z,.5);st('s_crate',x+1,z,0,'chest','ash');st('i_scroll',x-1,z+.5,0,'scroll','b_drill',1.6,.2)
# логова
for b,mob,n,k in((1,'boar',3,5),(1,'deer',3,7),(1,'hare',2,6),(1,'wolf',2,1),(2,'deer',3,5),(2,'wolf',3,5),(2,'wood',2,5),(2,'spider',3,5),(2,'bear',1,3),(3,'drowned',3,7),(3,'toad',3,6),(3,'wisp',2,6),(4,'hazmat',3,5),(4,'shard',3,6),(4,'probe',2,5),(5,'wolf2',3,6),(5,'brute',1,6),(5,'deer',2,3),(5,'echo',2,3)):
    for _ in range(k):
        x,z=spot(b,4,4000,20);zones.append((round(x),round(z),12,mob,n))
for a in(.6,2.5,4.2,5.4):zones.append((60*math.cos(a),-835+60*math.sin(a),8,['echo','brute2'][int(a)%2],2))
# --- ресурсы: ядовитый диск по биомам
T=['tree_birch','tree_birch2','tree_oak','tree_spruce','tree_spruce2','tree_pine','tree_dead','tree_willow','tree_burn','tree_burn2','tree_snow','tree_snow2','bush','bush_berry','bush_snow','rock1','rock2','rock3','rock_snow','rock_ash','ore_copper','ore_tin','ore_iron','ore_crystal','ore_star','ice_spike','crystal_big','p_branch','p_stone','p_flint','mushroom','mushroom_blue','herb','reed','s_scrap','s_barrel','bones'];ti={n:i for i,n in enumerate(T)}
mixb={1:[('tree_birch',22),('tree_birch2',6),('tree_oak',9),('bush',20),('bush_berry',9),('rock1',9),('rock2',4),('p_branch',34),('p_stone',26),('p_flint',10),('mushroom',9),('herb',9),('rock3',1)],2:[('tree_spruce',60),('tree_spruce2',42),('tree_pine',26),('tree_dead',5),('bush',14),('bush_berry',4),('rock1',9),('rock2',7),('rock3',3),('ore_copper',4.2),('ore_tin',2.8),('p_branch',22),('p_stone',14),('p_flint',4),('mushroom',10),('mushroom_blue',7),('herb',5)],3:[('tree_willow',22),('tree_dead',18),('reed',42),('bush',10),('ore_iron',6),('rock1',6),('p_branch',12),('mushroom_blue',9),('herb',5),('bones',5),('mushroom',5)],4:[('tree_burn',20),('tree_burn2',14),('rock_ash',18),('s_scrap',9),('s_barrel',3),('ore_crystal',7),('crystal_big',4),('p_stone',10),('bones',4)],5:[('tree_snow',34),('tree_snow2',26),('rock_snow',14),('ore_star',4.5),('ice_spike',6),('bush_snow',8),('p_branch',10),('p_stone',8),('bones',2)],6:[('ice_spike',12),('crystal_big',7),('bones',8)]}
rad_={'tree':1.7,'rock3':3.4,'rock2':2.,'ore_':2.,'reed':1.}
tot=[];pts=[];clump=fbm(34,3,71);grid={}
def ok(x,z,rr):
    gx,gz=int(x//5),int(z//5)
    for a in(-1,0,1):
        for b in(-1,0,1):
            for (u,v,q) in grid.get((gx+a,gz+b),()):
                if (u-x)**2+(v-z)**2<(q+rr)**2:return False
    grid.setdefault((gx,gz),[]).append((x,z,rr));return True
stx=cKDTree([(s[1],s[2]) for s in S])
for b,lst in mixb.items():
    area=(b2==b).sum()*C*C;w=np.array([q for _,q in lst],float);n=int(area/{1:62,2:30,3:42,4:62,5:46,6:90}[b]);iz,ix=np.nonzero((b2==b)&(h>.25));sel=r.integers(0,len(iz),n);ty=r.choice(len(lst),n,p=w/w.sum())
    for q,k in zip(sel,ty):
        x=ix[q]*C-H+U(0,C);z=iz[q]*C-H+U(0,C);nm=lst[k][0];hh=h[iz[q],ix[q]]
        big=nm[:4]=='tree' or nm[:4]=='rock' or nm[:3]=='ore'
        if big and (clump[iz[q],ix[q]]<-.28 or (b==1 and clump[iz[q],ix[q]]<.12 and nm[:4]=='tree' and r.random()<.75)):continue
        if nm!='reed' and hh<.75 and b!=3:continue
        if nm=='reed' and hh>.8:continue
        if hh<.3 and nm!='reed':continue
        if sl[iz[q],ix[q]]>.95:continue
        rr=rad_.get(nm[:4],rad_.get(nm,.5));
        if RD(x,z)<(3.+rr*.5 if big else 1.6):continue
        if stx.query((x,z))[0]<(5.5 if big else 2.2):continue
        if any(math.hypot(x-p['x'],z-p['z'])<p['r']*(.95 if big else .5) for p in P.values()):continue
        if not ok(x,z,rr*.62):continue
        pts.append((ti[nm],x,z))
pts=np.array(pts);cx=((pts[:,1]+H)//64).astype(int);cz=((pts[:,2]+H)//64).astype(int);pts=pts[np.lexsort((cx,cz))]

# ================= РЕЛЬЕФ 1.1: горы, уступы, ущелья, острова, пещеры =================
from scipy.ndimage import label,binary_dilation,minimum_filter,maximum_filter
h0=h.copy();r=np.random.default_rng(77);cl=lambda q:np.clip(q,0,1);sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(cl((x-a)/(b-a)))
F=np.minimum.reduce([road-13,rv-24,(land*110)-34]+[np.hypot(xx-p['x'],zz-p['z'])-p['r']*1.75 for p in P.values()])
mk=np.zeros((N,N),bool)
for q in S:mk[min(N-1,int((q[2]+H)/C)),min(N-1,int((q[1]+H)/C))]=True
F=np.minimum(F,distance_transform_edt(~mk)*C-15);F=np.where(np.hypot(xx,zz+850)<150,-1,F)
Fs=gaussian_filter(F,2.);amp=sm(2,46,Fs)*sm(-.12,.22,fbm(9,3,101)+.10*W[4]+.06*W[3]);HM=W[0]*13+W[1]*19+W[2]*7+W[3]*17+W[4]*24+W[5]*0
rg=1-np.abs(fbm(15,4,102))*2.1;q=amp*HM*(.45+.55*cl(rg))*(.85+.3*cl(fbm(44,3,103)+.5));gor=np.abs(fbm(8,3,104));q*=.12+.88*sm(.030,.062,gor)
ST=4.6;f=q/ST-np.floor(q/ST);ter=(np.floor(q/ST)+sm(.80,.95,f))*ST;ramp=cl(fbm(20,3,105)*3.4+.10)
q2=ter*(1-ramp)+q*ramp;h=h+np.where(h>.6,q2*sm(.6,2.,h),0)
# острова: x,z,радиус,биом,высота
IS=[(-846,640,62,1,7.),(872,-566,66,4,11.),(-838,-826,74,5,13.),(-300,905,34,1,3.)]
for x,z,R,b,hh in IS:
    d=np.hypot(xx-x,(zz-z)*1.12)+fbm(34,3,int(2000+x))*R*.34;k=sm(R*1.25,R*.55,d);top=sm(R*.75,R*.1,d+fbm(60,2,int(3000+x))*14);n=-7+k*8.6+top*(hh-1.6)*.55+np.floor(top*2.4)*hh*.18;h=np.maximum(h,n);m=d<R*1.7
    for j in range(6):W[j]=np.where(m,1. if j==b-1 else 0.,W[j])
isl=np.zeros((N,N),bool)
for x,z,R,b,hh in IS:isl|=np.hypot(xx-x,zz-z)<R*1.8
# пещеры
CV={'c1':dict(c=(850,850),n=4,name='Лисья нора'),'c2':dict(c=(962,850),n=6,name='Паучий ход'),'c3':dict(c=(850,962),n=6,name='Старая выработка'),'c7':dict(c=(962,966),n=2,name='Комната без рации'),'c4':dict(c=(850,-850),n=6,name='Вентиляция'),'c5':dict(c=(962,-850),n=6,name='Ледяная глотка'),'c6':dict(c=(850,-962),n=6,name='Затопленный склеп')}
cave=np.zeros((N,N));cz_=(xx>780)&((zz>780)|(zz<-780));nz=fbm(150,3,120);cd=np.full((N,N),1e3)
for kid,cv in CV.items():
    cx,cz=cv['c'];rm=[(cx+r.uniform(-14,14),cz+42,6.5)];t=0
    while len(rm)<cv['n'] and t<4000:
        t+=1;R=r.uniform(6.5,10.5) if len(rm)<cv['n']-1 else 12.;x=cx+r.uniform(-46+R,46-R);z=cz+r.uniform(-48+R,34)
        if all(math.hypot(x-a,z-b)>R+q_+5 for a,b,q_ in rm):rm.append((x,z,R))
    if len(rm)<cv['n'] or t>=4000:print('мало комнат',kid,len(rm))
    e=[];inn={0}
    while len(inn)<len(rm):
        w=min((math.hypot(rm[a][0]-rm[b][0],rm[a][1]-rm[b][1]),a,b) for a in inn for b in range(len(rm)) if b not in inn);e.append(w[1:]);inn.add(w[2])
    if len(rm)>4:e.append((1,len(rm)-2))
    d=np.full((N,N),1e3)
    for x,z,R in rm:d=np.minimum(d,np.hypot(xx-x,zz-z)-R)
    for a,b in e:
        (x0,z0,_),(x1,z1,_)=rm[a],rm[b];mx,mz=(x0+x1)/2+r.uniform(-9,9),(z0+z1)/2+r.uniform(-9,9)
        for (ax,az),(bx,bz) in (((x0,z0),(mx,mz)),((mx,mz),(x1,z1))):
            dx,dz=bx-ax,bz-az;u=cl(((xx-ax)*dx+(zz-az)*dz)/(dx*dx+dz*dz+1e-6));d=np.minimum(d,np.hypot(xx-ax-u*dx,zz-az-u*dz)-3.0)
    cv['rooms']=[(round(a,1),round(b,1),round(c,1)) for a,b,c in rm];far=[max(range(1,len(rm)),key=lambda i:math.hypot(rm[i][0]-rm[0][0],rm[i][1]-rm[0][1]))][0];cv['boss']=far;cd=np.minimum(cd,d+nz*2.6)
fl=3.+fbm(120,3,121)*.5;wet=cl((fbm(70,2,122)-.25)*3)*np.where((np.abs(xx-850)<56)&(np.abs(zz+962)<56),1,0)
h=np.where(cz_,np.where(cd<0,fl-wet*3.4*sm(0,-3,cd),fl+sm(0,2.4,cd)*4.4),h);cave=np.where(cz_,1.,0.)
for j in range(6):W[j]=np.where(cz_,0.,W[j])
h[:4]=np.where(cz_[:4],9,h[:4])
# проходимость: вверх круче MAXUP нельзя, вниз можно. Ниоткуда не должно быть невозврата.
MAXUP=1.12
def flood(h,seeds,rev=False):
    ok=h>-1.05;seen=np.zeros((N,N),bool);fr=[]
    for z,x in seeds:seen[z,x]=True
    fz,fx=np.nonzero(seen)
    while len(fz):
        nzl=[];nxl=[]
        for dz,dx in((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            a,b=fz+dz,fx+dx;m=(a>=0)&(a<N)&(b>=0)&(b<N);a,b,oz,ox=a[m],b[m],fz[m],fx[m];L=C*math.hypot(dz,dx);up=(h[a,b]-h[oz,ox])/L*(-1 if rev else 1);m=ok[a,b]&~seen[a,b]&(up<MAXUP);a,b=a[m],b[m];seen[a,b]=True;nzl.append(a);nxl.append(b)
        fz,fx=np.concatenate(nzl),np.concatenate(nxl);k=np.unique(fz*N+fx);fz,fx=k//N,k%N
    return seen
ix_=lambda x,z:(int((z+H)/C),int((x+H)/C));seed=[ix_(0,790)]
for it in range(40):
    A=flood(h,seed);B=flood(h,seed,True);bad=A&~B&~cz_
    if it%5==0:print('ловушки',it,bad.sum(),'недоступно',((h>.3)&~A&~cz_&~isl).sum())
    if bad.sum()==0:break
    m=binary_dilation(bad,iterations=2+it//6)&~cz_;g=gaussian_filter(h,1.6+it*.12);h=np.where(m,g*.8+h*.2,h)
A=flood(h,seed);sl=np.hypot(*np.gradient(h,C))
def Hh(x,z):return float(map_coordinates(h,[[(z+H)/C-.5],[(x+H)/C-.5]],order=1,mode='nearest')[0])
# входы: ровная площадка, стена к северу
b3=np.argmax(W,0)+1
def mouth(b,avoid,near=None):
    best=None
    for z in range(20,N-20):
        for x in np.nonzero((b3[z]==b)&A[z]&(h[z]>1.)&(sl[z]<.35)&(road[z]>16)&(~isl[z]))[0]:
            up=min(h[z-4,x-1],h[z-4,x+1],h[z-5,x])-h[z,x]
            if up<3.3 or np.ptp(h[z:z+4,x-2:x+3])>1.6:continue
            X,Z=(x+.5)*C-H,(z+.5)*C-H
            if any(math.hypot(X-a,Z-c)<120 for a,c in avoid):continue
            v=up-road[z,x]*.012-(math.hypot(X-near[0],Z-near[1])*.03 if near else 0)
            if best is None or v>best[0]:best=(v,X,Z)
    return best
ents=[]
for kid,b,near in(('c1',1,(60,690)),('c2',2,(-250,330)),('c3',2,(270,150)),('c4',4,None),('c5',5,(-300,-400)),('c6',3,None),('c7',1,(-220,700))):
    m=mouth(b,ents,near)
    if m is None:print('НЕТ ВХОДА',kid);m=(0,)+spot(b,6)
    X,Z=m[1],m[2];ents.append((X,Z))
    if m[0]<4:kn=np.hypot((xx-X)*.8,zz-Z+13)+nz*3;kk=sm(11.5,8.2,kn)*(1-sm(-6.5,-3.5,zz-Z));h=np.where(kk>0,np.maximum(h,(Hh(X,Z)+6.2)*kk+h*(1-kk)),h);sl=np.hypot(*np.gradient(h,C))
    st('cave_mouth',X,Z-1.6,0,'cave',kid);x,z,R=CV[kid]['rooms'][0];st('rope_exit',x,z,0,'cave','out_'+kid);CV[kid]['at']=[round(X,1),round(Z+2.2,1)];CV[kid]['in']=[round(x,1),round(z+2.6,1)];print(kid,round(X),round(Z),'up',round(m[0],1))
# наполнение пещер
tn=len(T);T+=['stalag','glowshroom','none','kelp','crystal_small'];ti={n:i for i,n in enumerate(T)};add=[]
def inroom(q,k=.75):
    a,b=r.uniform(0,6.28),math.sqrt(r.uniform(0,1))*q[2]*k;return q[0]+b*math.cos(a),q[1]+b*math.sin(a)
def ores(kid,lst):
    for i,(x,z,R) in enumerate(CV[kid]['rooms']):
        for nm,n in lst:
            for _ in range(n if i else n//3):
                a=r.uniform(0,6.28);k=r.uniform(.72,.98);X,Z=x+R*k*math.cos(a),z+R*k*math.sin(a)
                if i==0 and math.hypot(X-x,Z-z-R)<5:continue
                if Hh(X,Z)<4.6 and Hh(X,Z)>1.:add.append((ti[nm],X,Z))
ores('c1',[('stalag',2),('glowshroom',3),('mushroom',2),('bones',1),('rock1',1)]);ores('c2',[('stalag',2),('glowshroom',3),('mushroom_blue',2),('bones',2)]);ores('c3',[('stalag',2),('ore_copper',2),('ore_tin',2),('ore_iron',1),('glowshroom',2),('rock2',1),('s_scrap',1)])
ores('c4',[('stalag',1),('s_scrap',2),('s_barrel',1),('ore_crystal',2),('crystal_big',1)]);ores('c5',[('ice_spike',3),('ore_star',2),('crystal_small',2),('bones',1)]);ores('c6',[('stalag',3),('glowshroom',3),('bones',2),('ore_iron',2),('reed',1)]);ores('c7',[('glowshroom',4),('herb',5),('mushroom',3)])
def inside(kid,things,mobs,elite,lamp=None):
    R=CV[kid]['rooms'];bi=CV[kid]['boss'];mid=[i for i in range(1,len(R)) if i!=bi]
    for i,(m,k,a,s) in enumerate(things):x,z=(R[mid[i%len(mid)]] if mid else R[bi])[:2];st(m,x+r.uniform(-2,2),z-1.5+r.uniform(-1,1),r.uniform(-.5,.5),k,a,s,.05)
    for i,(m,n) in enumerate(mobs):q=R[mid[i%len(mid)]] if mid else R[bi];zones.append((q[0],q[1],q[2],m,n))
    if elite:x,z,rr=R[bi];zones.append((x,z,4,elite,1));st('chest_old' if kid not in('c4','c5') else 's_crate',x,z-rr*.6,0,'chest','deep_'+kid,1.1)
inside('c1',[('i_note','note','c1',1.6),('chest_old','chest','meadow',1.)],[('spider',2)],None);x,z,_=CV['c1']['rooms'][CV['c1']['boss']];st('chest_old',x,z-4,0,'chest','deep_c1');st('i_scroll',x+2,z-3,.3,'scroll','w_dag_bronze',1.6,.1)
inside('c2',[('i_note','note','c2',1.6),('chest_old','chest','forest',1.),('r_skel','','',1.),('bag','chest','forest',1.)],[('spider',2),('spider',3),('spider',2)],'e_weaver')
inside('c3',[('i_tape','note','c3',1.6),('s_crate','chest','forest',1.),('s_lamp','','',1.),('r_skel','','',1.)],[('husk',2),('wood',1)],None);x,z,_=CV['c3']['rooms'][CV['c3']['boss']];st('s_crate',x,z-5,0,'chest','deep_c3');st('s_lamp',x+4,z-5,0)
inside('c4',[('s_term','note','c4',1.),('s_crate','chest','ash',1.),('s_lamp','','',1.),('s_tank','','',1.)],[('hazmat',3),('probe',2),('shard',3)],'e_foreman')
inside('c5',[('s_crate','chest','snow',1.),('r_skel','','',1.),('i_note','note','c5',1.6)],[('wolf2',3),('wolf2',2),('brute',1)],'e_mother')
inside('c6',[('i_note','note','c6',1.6),('chest_old','chest','swamp',1.),('r_grave','','',1.),('r_rune','','',1.)],[('drowned',3),('toad',3),('drowned',2)],'e_toad')
x,z,R=CV['c7']['rooms'][1];st('b_bed',x-6,z-5,0);st('b_table',x+3,z-6,0);st('i_note',x+3,z-6,0,'note','c7',1.5,.8);st('b_campfire',x,z+1);st('b_rug',x,z+3.4,0);st('b_chair',x+3,z-4.4,3.14);st('i_box',x+3.7,z-6.1,.3,'gift','t_box',1.2,.8);st('b_banner',x-3,z-8,0);st('b_garden',x+7,z+2,0)
# острова
def ip(i,dx,dz):return IS[i][0]+dx,IS[i][1]+dz
for i,(a,b) in enumerate(((-6,-18),(8,-22),(-10,-26))):x,z=ip(i,a,b);st('beacon',x,z,0,'beacon',str(i))
x,z=ip(0,8,2);st('r_house',x,z,.4);st('chest_old',x+.6,z-.6,.4,'chest','isle');st('i_note',x-1.4,z+.4,0,'note','m1',1.6,.1);st('b_waystone',x-14,z+14,0,'way','isle1');zones.append((x-20,z+4,14,'boar',3))
x,z=ip(1,-10,4);st('s_module',x,z,0);st('s_crate',x+1,z+.6,0,'chest','isle');st('i_note',x-1.5,z+.8,0,'note','m2',1.6,.2);st('s_antenna',x+16,z+8,.3);st('b_waystone',x+4,z+18,0,'way','isle2');zones.append((x+22,z-14,12,'shard',4));zones.append((x-14,z-14,10,'hazmat',2))
x,z=ip(2,6,6);st('r_tent',x,z,.3);st('b_campfire',x+3,z+2);st('i_note',x-1.6,z+.8,0,'note','m3',1.6,.1);st('chest_old',x+1.4,z-1.6,0,'chest','isle');st('b_waystone',x+14,z+12,0,'way','isle3');zones.append((x-24,z-10,12,'e_bear',1));zones.append((x+20,z-20,12,'echo',2))
x,z=ip(3,0,0);st('r_boat',x+6,z+4,.9);st('r_skel',x-3,z+2,1.);st('bag',x-2,z,0,'chest','fisher')
# хижина рыбака и причал у лагеря
def shore(x0,z0,rr=170):
    bst=None
    for z in np.arange(z0-rr,z0+rr,3.):
        for x in np.arange(x0-rr,x0+rr,3.):
            if 1.2<Hh(x,z)<2.6 and stx.query((x,z))[0]>12 and math.hypot(x-x0,z-z0)>10:
                for k in range(16):
                    a=k/16*6.283;u,v=math.sin(a),math.cos(a)
                    if v>.2 and Hh(x+u*15,z+v*15)<-.75 and Hh(x+u*24,z+v*24)<-1.1:
                        w=math.hypot(x-x0,z-z0)
                        if bst is None or w<bst[0]:bst=(w,x,z,a)
    return bst[1:]
x,z,pa=shore(60,790);print('причал',x,z,pa);st('npc',x,z,0,'npc','fisher');st('r_tent',x-3.4,z-2.4,.5);st('b_campfire',x+2.4,z-.6);pu=next(d for d in np.arange(1,16,.5) if Hh(x+d*math.sin(pa),z+d*math.cos(pa))<.45);st('pier',x+pu*math.sin(pa),z+pu*math.cos(pa),pa,'','',1.);PI=(x,z)
WALK=[(4,786),(20,700),(-40,620),(-70,590),(-90,480),(-60,360),(-140,240)]
# элиты и редкие встречи на поверхности
def wild(b,mob,n,rr=20):
    for _ in range(6000):
        X,Z=r.uniform(-900,900),r.uniform(-900,900);i=ix_(X,Z)
        if b3[i]==b and A[i] and sl[i]<.4 and h[i]>1. and road[i]>40 and F[i]>10 and all(math.hypot(X-q[0],Z-q[1])>70 for q in zones if str(q[3]).startswith('e_')):zones.append((round(X),round(Z),rr,mob,n));return X,Z
for b,m in((1,'e_boar'),(2,'e_bear'),(2,'e_wolf'),(3,'e_toad'),(4,'e_foreman'),(5,'e_brute')):print(m,wild(b,m,1))
for b,m,n,k in((1,'deer',5,4),(1,'hare',3,4),(2,'deer',4,3),(1,'wolf',3,2),(2,'wolf',4,2),(5,'wolf2',4,2)):
    for _ in range(k):wild(b,m,n)
# добыча на уступах: руда и тайники, до которых надо долезть
hi=A&(q2>5)&(sl<.45)&(F>8);iz,ix=np.nonzero(hi);pk=r.permutation(len(iz));cnt=0;used2=[]
for k in pk:
    X,Z=(ix[k]+.5)*C-H,(iz[k]+.5)*C-H
    if any(math.hypot(X-a,Z-c)<95 for a,c in used2):continue
    b=int(b3[iz[k],ix[k]]);used2.append((X,Z));cnt+=1
    if b not in(1,2,3,4,5):continue
    ore=[None,'ore_tin','ore_copper','ore_iron','ore_crystal','ore_star'][b]
    for i in range(r.integers(1,4)):add.append((ti[ore],X+r.uniform(-4,4),Z+r.uniform(-4,4)))
    if cnt%3==0:st('chest_old' if b<4 else 's_crate',X+2,Z-1,r.uniform(0,6),'chest',['','meadow','forest','swamp','ash','snow'][b])
    elif cnt%3==1:st('r_skel',X-2,Z+1,r.uniform(0,6));st('bag',X-1,Z+1.6,0,'chest',['','meadow','forest','swamp','ash','snow'][b])
print('уступов с добычей',cnt)
# зелень островов и водоросли
def okp(X,Z,rr):return all((X-a)**2+(Z-c)**2>(rr+q_)**2 for a,c,q_ in ap)
ap=[(q[1],q[2],3.) for q in S if isl[ix_(q[1],q[2])]]
for i,(x,z,R,b,hh) in enumerate(IS):
    ls=mixb[b];w=np.array([q_ for _,q_ in ls],float);w/=w.sum()
    for _ in range(int(R*R*.09)):
        a=r.uniform(0,6.28);d=R*1.1*math.sqrt(r.uniform(0,1));X,Z=x+d*math.cos(a),z+d*math.sin(a);nm=ls[r.choice(len(ls),p=w)][0]
        if Hh(X,Z)<1. or sl[ix_(X,Z)]>.8:continue
        rr=1.3 if nm[:4] in('tree','rock') or nm[:3]=='ore' else .4
        if okp(X,Z,rr):ap.append((X,Z,rr));add.append((ti[nm],X,Z))
sh=np.argwhere((h<-1.)&(h>-3.6)&(~cz_));sh=sh[r.permutation(len(sh))[:900]]
for a,b in sh:add.append((ti['kelp'],(b+.5)*C-H,(a+.5)*C-H))
# прежние деревья и камни, что оказались на отвесе или в воде, убираем (номера сохраняются)
gone=0
for i in range(len(pts)):
    a,b=ix_(pts[i,1],pts[i,2]);nm=T[int(pts[i,0])]
    if sl[a,b]>(1.0 if nm[:4]=='tree' or nm[:4]=='rock' or nm[:3]=='ore' else 1.3) and h[a,b]!=h0[a,b]:pts[i,0]=ti['none'];gone+=1
    elif any(math.hypot(pts[i,1]-e[0],pts[i,2]-e[1])<5 for e in ents) or math.hypot(pts[i,1]-PI[0],pts[i,2]-PI[1])<6:pts[i,0]=ti['none'];gone+=1
print('убрано',gone,'добавлено',len(add));NP0=len(pts);pts=np.concatenate([pts,np.array(add)])
for q in S:q[1]=float(q[1]);q[2]=float(q[2])
def col(c):return np.array([int(c[i:i+2],16) for i in(1,3,5)],float)/255
n1=fbm(60,4,51);n2=fbm(170,3,52)
pal=[('#4c7030','#768a3e'),('#34522a','#4b6a33'),('#4b5534','#5d5a3a'),('#4a4342','#5c4f49'),('#dfe7ec','#c9d6de'),('#5f7f92','#8fb0c2')]
mix=np.clip(.5+n1*.55,0,1)[...,None];rgb=sum(W[j][...,None]*(col(a)*(1-mix)+col(b)*mix) for j,(a,b) in enumerate(pal))
def lay(rgb,c,m):m=np.clip(m,0,1)[...,None];return rgb*(1-m)+col(c)*m
rgb=lay(rgb,'#5a534b',cave);rgb=lay(rgb,'#7fa6b8',cave*((zz<-790)&(xx>906)));rgb=lay(rgb,'#4f3f2c',(W[1])*np.clip(n2*1.3-.1,0,.55));rgb=lay(rgb,'#2f6f6a',W[3]*np.clip(n1*2-1.1,0,.8))
rgb=lay(rgb,'#6c6a66',np.clip((sl-.62)*2.6,0,.9));sand=np.clip((1.0-h)*1.6,0,1)*(W[0]+W[1]*.6+W[3]*.3);rgb=lay(rgb,'#c9b88a',sand);rgb=lay(rgb,'#3b3a28',W[2]*np.clip((.45-h)*1.6,0,1));rgb=lay(rgb,'#8fa9b5',W[4]*np.clip((.9-h),0,1))
rm=np.clip(1.25-road/2.6+n2*.4,0,1)*(1-np.clip(W[5]*2,0,1));rgb=lay(rgb,'#7b6748',rm*(1-.55*W[4]));rgb=np.clip(rgb*(1+n2[...,None]*.09),0,1)
for n,p in P.items():
    if n in('village','camp','station','circle1','circle2','circle5'):
        d=np.hypot(xx-p['x'],zz-p['z'])+n1*8;rgb=lay(rgb,{'station':'#55524e','circle5':'#9fb0ba','circle2':'#4a4a36'}.get(n,'#6f6644'),np.clip((p['r']*(.8 if n in('camp','station') else .5)-d)/7,0,.6))
grass=np.clip(W[0]*1.+W[1]*.55+W[2]*.75+W[3]*.12+W[4]*.06,0,1)*np.clip(1-rm*1.6,0,1)*np.clip((h-.55)*2,0,1)*np.clip(1-(sl-.45)*3,0,1)*np.clip(.75+n1*.9,0,1)
Image.fromarray((np.dstack([rgb,grass])*255).astype(np.uint8),'RGBA').save(D+'/ground.png')
# слои земли: трава, мох, хвоя, тропа | песок, скала, снег, спёкшаяся зола | грязь, лёд, камешки, -
n3=fbm(90,4,61);n4=fbm(34,3,62);cl=lambda q:np.clip(q,0,1)
L=np.zeros((12,N,N));L[0]=W[0]*(1-.55*cl(n3*2.2-.2))+W[1]*cl(n4*1.8-.35)*.8;L[1]=W[1]*cl(.62+n3*1.6)+W[2]*.55*cl(.6+n4)+W[0]*cl(n3*2.2-.35)*.7;L[2]=W[1]*cl(.55-n3*1.7)+W[0]*cl(-n4*1.6-.55)*.35;L[3]=W[0]*cl(-n3*2.-.75)*.6+W[3]*cl(n3*1.6+.05)*.7
L[7]=W[3]*cl(.95-n3*.9);L[6]=W[4]*cl(1.1-cl(n4*1.8-1.)*.8)+W[5]*cl(.5+n3*1.5);L[9]=W[5]*cl(.62-n3*1.5)+W[4]*cl(n4*1.9-1.05)*.7;L[8]=W[2]*cl(.55-n3*1.2)
ci=cave*((zz<-790)&(xx>906));cg=cl(.5+n3*1.6);L[3]+=cave*cg*(1-ci);L[5]+=cave*(1-cg)*(1-ci);L[8]+=cave*cl(n4*2)*(1-ci);L[9]+=ci*cg;L[6]+=ci*(1-cg)
def ov(i,m):
    global L
    m=cl(m);L*=(1-m);L[i]+=m
ov(4,cl((1.15-h)*1.5)*cl(W[0]+W[1]*.6+W[3]*.5));ov(8,W[2]*cl((.5-h)*1.8));ov(3,cl((1-rv/16)*1.6)*cl(W[0]+W[1])*cl((1.6-h)*1.2)*.85);ov(5,cl((sl-.5-.28*W[4])*2.6)*(1-cave));ov(3,cl(1.35-road/2.7+n2*.5)*(1-cl(W[5]*2)))
for n,p in P.items():
    d=np.hypot(xx-p['x'],zz-p['z'])+n1*8;i=dict(village=3,camp=3,station=3,circle1=5,circle2=5,circle3=8,circle4=7,circle5=9,relay=3,bunker=5,gate=9,circle6=9,bell=9)[n];ov(i,cl((p['r']*.55-d)/7)*(.75 if n!='camp' else .55))
L=np.stack([gaussian_filter(q,.7) for q in L]);L/=L.sum(0)+1e-6;L[11]=cave
for i in range(3):Image.fromarray((np.dstack(list(L[i*4:i*4+4]))*255).round().astype(np.uint8),'RGBA').save(f'/tmp/sp{i}.png');os.replace(f'/tmp/sp{i}.png',f'{D}/../tex/splat{i}.dat')
# карта
gx,gz=np.gradient(gaussian_filter(h,1.2),C)[::-1];sh=np.clip(1+(-gx-gz)*.9,.55,1.4)[...,None];m=rgb*.8*sh+.12;m=np.clip(m*np.array([1.06,.98,.84]),0,1);wa=((h<0)|cz_)[...,None];dp=np.where(cz_,1,np.clip(-h/6,0,1))[...,None];m=np.where(wa,col('#52788a')*(1-dp)+col('#24394a')*dp,m)
co=(np.hypot(*np.gradient(((h>0)&~cz_).astype(float)))>0)[...,None];m=np.where(co,m*.45,m);Image.fromarray((m*255).astype(np.uint8)).save(D+'/map.png')

b2=np.argmax(W,0)+1;b2=np.where(h<-.5,0,b2);b2=np.where(cz_,7,b2)
def ad(z,x):return (h[z,x]-h0[z,x])
np.save('/tmp/h2.npy',h);np.savez('/tmp/w.npz',h=h,b=b2)
with open(D+'/world.bin','wb') as f:f.write(h.astype('<f4').tobytes());f.write(b2.astype(np.uint8).tobytes())
with open(D+'/shift.bin','wb') as f:f.write(np.clip((h-h0)[1::2,1::2]*4,-127,127).round().astype(np.int8).tobytes())
with open(D+'/props.bin','wb') as f:f.write(np.uint32(len(pts)).tobytes());f.write(pts[:,0].astype(np.uint8).tobytes());f.write(pts[:,1:].astype('<f4').tobytes())
json.dump(dict(poi=P,st=S,zones=[[round(float(a),1),round(float(b),1),c,d,e] for a,b,c,d,e in zones],types=T,caves={k:dict(at=v['at'],to=v['in'],n=v['name']) for k,v in CV.items()},walk=WALK,np0=NP0),open(D+'/world.json','w'))
from scipy.ndimage import label
lb,_=label(h>-1.15);g=lambda x,z:lb[int((z+H)/C),int((x+H)/C)]
root=g(0,790);bad=[(q[0],q[4],q[5],q[1],q[2]) for q in S if g(q[1],q[2])!=root];print('недостижимо:',bad)
print('props',len(pts),'static',len(S),'zones',len(zones),'h',h.min(),h.max());print({b:int((b2==b).sum()*4) for b in range(7)})
bc=np.bincount(pts[:,0].astype(int));print({T[i]:int(c) for i,c in enumerate(bc)})
