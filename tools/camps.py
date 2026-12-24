# Лагеря разбойников и руда у входов в края. Дописывает в конец списков, номера старых предметов не меняются.
import json,os,numpy as np,sys
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data');W=json.load(open(D+'/world.json'));N=1024;b=open(D+'/world.bin','rb').read();H=np.frombuffer(b[:N*N*4],np.float32).reshape(N,N);B=np.frombuffer(b[N*N*4:N*N*5],np.uint8).reshape(N,N)
r=open(D+'/props.bin','rb').read();pc=int(np.frombuffer(r[:4],np.uint32)[0]);pt=np.frombuffer(r[4:4+pc],np.uint8).copy();px=np.frombuffer(r[4+pc:4+pc+pc*8],np.float32).reshape(-1,2).copy()
if len(W['st'])>514:
    W['st']=W['st'][:514];W['zones']=[z for z in W['zones'] if not str(z[3]).startswith('bandit')];q=np.load('/tmp/props0.npz') if os.path.exists('/tmp/props0.npz') else None
    if q is None:sys.exit('нужен исходный props')
    pt,px=q['pt'],q['px'];pc=len(pt)
else:np.savez('/tmp/props0.npz',pt=pt,px=px)
g=lambda x,z:H[int((z+1024)/2),int((x+1024)/2)];bi=lambda x,z:B[int((z+1024)/2),int((x+1024)/2)]
ST=np.array([[s[1],s[2]] for s in W['st']]);P=np.array([[p['x'],p['z'],p['r']] for p in W['poi'].values()]);T=W['types'];rng=np.random.default_rng(12)
from scipy.ndimage import maximum_filter,minimum_filter
rgx=(maximum_filter(H,13)-minimum_filter(H,13));rl=[l for l in open(os.path.join(D,'..','tools','world.py')) if l.startswith('roads=')][0];exec(rl);walk=np.array([np.array(p)+(np.array(q)-p)*t for R_ in roads for p,q in zip(R_,R_[1:]) for t in np.linspace(0,1,40)],float)
from scipy.ndimage import label
lb,_=label(H>-.3);root=lb[int((790+1024)/2),512];print('дорог точек',len(walk))
old=dict(P=P)
C=[]
def near_road(x,z):return np.hypot(walk[:,0]-x,walk[:,1]-z).min() if len(walk) else 60
for k,(bm,mx) in enumerate(((1,1.6),(2,2.4),(3,1.6),(4,3.),(5,3.5))):
    zz,xx=np.nonzero((B==bm)&(H>1.1)&(rgx<mx)&(lb==root));o=rng.permutation(len(zz));best=None
    for i in o[:6000]:
        x,z=xx[i]*2-1023,zz[i]*2-1023
        if abs(x)>770 and abs(z)>770:continue
        if np.hypot(ST[:,0]-x,ST[:,1]-z).min()<26:continue
        if (np.hypot(P[:,0]-x,P[:,1]-z)-P[:,2]).min()<45:continue
        if bm==1 and np.hypot(x,z-790)<190:continue
        rd=near_road(x,z);sc=abs(rd-45)+rgx[zz[i],xx[i]]*8
        if best is None or sc<best[0]:best=(sc,x,z,rd)
    print('лагерь',k+1,best);C.append(best[1:3])
def rot(x,z,a):c,s=np.cos(a),np.sin(a);return x*c-z*s,x*s+z*c
for k,(cx,cz) in enumerate(C):
    a0=rng.uniform(0,6.28);L=[]
    put=lambda t,x,z,r,kind='',arg='',sc=1.,s=0:W['st'].append([t,round(float(cx+x),2),round(float(cz+z),2),round(float(r),3),kind,arg,sc,s])
    R=8.6;n=int(2*np.pi*R/2.02)
    for i in range(n):
        a=a0+i/n*2*np.pi;d=(a-a0+np.pi)%(2*np.pi)-np.pi
        if abs(d)<.27 or (k in(0,1) and i%6 in(3,)):continue   # проход и проломы
        put('b_palisade',R*np.cos(a),R*np.sin(a),np.pi/2-a if 0 else -(a+np.pi/2)+0)
    for j,da in enumerate((2.2,-2.2)+((3.1,) if k>1 else ())):
        a=a0+da;put('r_tent',5.3*np.cos(a),5.3*np.sin(a),np.arctan2(-np.cos(a),-np.sin(a)))
    put('b_campfire',0,0,0);put('chest_old',*rot(4.9,2.4,a0+3.0),0.4,'chest','camp%d'%(k+1),1.1)
    put('b_banner',*rot(9.6,2.6,a0),np.arctan2(np.cos(a0),np.sin(a0)));put('b_banner',*rot(9.6,-2.6,a0),np.arctan2(np.cos(a0),np.sin(a0)))
    put('b_torch',*rot(7.6,2.7,a0),0);put('b_torch',*rot(7.6,-2.7,a0),0)
    for q in range(3):put('s_crate' if q==0 else 's_barrel',*rot(5.6,(q-1)*1.5,a0+1.45),rng.uniform(0,6))
    put('b_table',*rot(3.0,0,a0+1.0),rng.uniform(0,6));put('b_chair',*rot(4.1,0,a0+.75),rng.uniform(0,6))
    m=np.hypot(px[:,0]-cx,px[:,1]-cz)<11.5;pt[m]=T.index('none')
    W['zones'].append([float(cx),float(cz),6,'bandit',[3,4,4,5,5][k]]);W['zones'].append([float(cx),float(cz),6,'bandit_b',[1,1,2,2,3][k]]);W['zones'].append([float(cx),float(cz),4,'bandit_l',1])
W['camps']=[[float(x),float(z)] for x,z in C]
# --- руда ближе к входу в край: где дорога впервые заходит в нужный биом
add=[]
for bm,ores in((2,('ore_copper','ore_tin')),(3,('ore_iron',)),(4,('ore_crystal','ore_iron')),(5,('ore_star',))):
    W_=[q for q in walk if bi(*q)==bm]
    if not W_:print('нет дороги в биом',bm);continue
    e=W_[0]   # дороги записаны от начала пути
    for ty in ores:
        ti=T.index(ty);have=np.hypot(px[pt==ti][:,0]-e[0],px[pt==ti][:,1]-e[1]);c=0
        print('вход',bm,ty,'рядом(90м):',int((have<90).sum()),'ближайшая',round(float(have.min())),end=' ')
        for _ in range(4000):
            if int((have<90).sum())+c>=5:break
            a=rng.uniform(0,6.28);d=rng.uniform(16,70);x,z=e[0]+d*np.cos(a),e[1]+d*np.sin(a)
            if bi(x,z)!=bm or g(x,z)<.8 or rgx[int((z+1024)/2),int((x+1024)/2)]>7 or np.hypot(ST[:,0]-x,ST[:,1]-z).min()<9 or np.hypot(px[:,0]-x,px[:,1]-z).min()<1.6 or near_road(x,z)<5 or any(np.hypot(q[1]-x,q[2]-z)<9 for q in add):continue
            add.append((ti,x,z));c+=1
        print('добавлено',c)
if add:pt=np.r_[pt,np.array([q[0] for q in add],np.uint8)];px=np.r_[px,np.array([q[1:] for q in add],np.float32)]
open(D+'/props.bin','wb').write(np.uint32(len(pt)).tobytes()+pt.astype(np.uint8).tobytes()+px.astype('<f4').tobytes());json.dump(W,open(D+'/world.json','w'));print('st',len(W['st']),'props',len(pt),'zones',len(W['zones']))
