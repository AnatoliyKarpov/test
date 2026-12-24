# 1.5: руины, рощи и поля, олово. Берёт карту 1.4 (папка SRC) и дописывает в конец; номера старых вещей не меняются.
import json,os,math,numpy as np
from scipy.ndimage import map_coordinates,maximum_filter,minimum_filter,gaussian_filter
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data');SRC='/home/claude/src/w14';N=1024;rng=np.random.default_rng(150)
W=json.load(open(SRC+'/world.json'));b=open(SRC+'/world.bin','rb').read();H=np.frombuffer(b[:N*N*4],'<f4').reshape(N,N).astype(float).copy();BI=np.frombuffer(b[N*N*4:N*N*5],np.uint8).reshape(N,N);H0=H.copy()
r=open(SRC+'/props.bin','rb').read();pc=int(np.frombuffer(r[:4],np.uint32)[0]);pt=np.frombuffer(r[4:4+pc],np.uint8).copy();px=np.frombuffer(r[4+pc:4+pc*9],'<f4').reshape(-1,2).astype(float).copy()
T=W['types'];T+=['tree_maple','tree_aspen','tree_fir','tree_larch','stump','wheat','heather'];ti={n:i for i,n in enumerate(T)};S=W['st'];N0=len(S)
ix=lambda x,z:(min(N-1,max(0,int((z+1024)/2))),min(N-1,max(0,int((x+1024)/2))))
def Hh(x,z):return float(map_coordinates(H,[[(z+1024)/2-.5],[(x+1024)/2-.5]],order=1,mode='nearest')[0])
def fbm(fr,o=4,seed=0):
    q=np.random.default_rng(seed);y=np.zeros((N,N));a=1;t=0
    for i in range(o):n=int(fr*2**i)+3;y+=a*map_coordinates(q.normal(size=(n+2,n+2)),np.mgrid[0:N,0:N]/N*(n-1)+.5,order=3,mode='nearest');t+=a;a*=.5
    return y/t
rl=[l for l in open(os.path.join(D,'..','tools','world.py')) if l.startswith('roads=')][0];exec(rl)
walk=np.array([np.array(p)+(np.array(q)-p)*t for R_ in roads for p,q in zip(R_,R_[1:]) for t in np.linspace(0,1,60)],float);road=lambda x,z:np.hypot(walk[:,0]-x,walk[:,1]-z).min()
def flood(h,rev=False):
    ok=h>-.9;seen=np.zeros((N,N),bool);seen[ix(0,790)]=1;fz,fx=np.nonzero(seen)
    while len(fz):
        A=[];B=[]
        for dz,dx in((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            a,c=fz+dz,fx+dx;m=(a>=0)&(a<N)&(c>=0)&(c<N);a,c,oz,ox=a[m],c[m],fz[m],fx[m];up=(h[a,c]-h[oz,ox])/(2*math.hypot(dz,dx))*(-1 if rev else 1);m=ok[a,c]&~seen[a,c]&(up<1.05);a,c=a[m],c[m];seen[a,c]=1;A.append(a);B.append(c)
        fz,fx=np.concatenate(A),np.concatenate(B);k=np.unique(fz*N+fx);fz,fx=k//N,k%N
    return seen
go=flood(H)&flood(H,True)
ORE=[i for i,n in enumerate(T) if n.startswith('ore') or n=='crystal_big'];orep=px[np.isin(pt,ORE)]
RAD=dict(q_house=5.2,q_burnt=4.6,q_tower=4.4,q_mill=4.6,q_chapel=6.6,q_barn=5.2,q_aqua=7.6,q_stilt=3.8,q_lab=5.6,q_dome=5.0,q_tomb=4.8)
CH=dict(q_house=(1.75,-2.2),q_burnt=(.6,.2),q_tower=(-.9,-.3),q_mill=(.3,.1),q_chapel=(2.2,-3.0),q_barn=(-1.6,.4),q_aqua=(2.0,1.5),q_stilt=(-.4,2.9),q_lab=(.9,-1.9),q_dome=(0,-.4),q_tomb=(0,-1.3))
TIER={1:'meadow',2:'forest',3:'swamp',4:'ash',5:'snow'}
def flat(x,z,R):
    """ровная площадка с плавным краем"""
    a,c=ix(x,z);k=int(R/2)+6;zz,xx=np.mgrid[max(0,a-k):min(N,a+k+1),max(0,c-k):min(N,c+k+1)];d=np.hypot(xx*2+1-1024-x,zz*2+1-1024-z);sl=(zz,xx);lv=float(np.median(H[sl][d<R]));w=np.clip((R+6.5-d)/6.,0,1);w=w*w*(3-2*w);H[sl]=H[sl]*(1-w)+lv*w;return lv
def put(m,x,z,rot,k='',a='',s=1.):S.append([m,round(float(x),2),round(float(z),2),round(float(rot),3),k,a,s,0])
def ruin(m,x,z,rot,bm,chest=True,mob=None):
    flat(x,z,RAD[m]);put(m,x,z,rot);w=lambda u,v:(x+u*math.cos(rot)+v*math.sin(rot),z-u*math.sin(rot)+v*math.cos(rot))
    if chest:put('chest_old' if bm not in(4,) and m!='q_lab' else 's_crate',*w(*CH[m]),rot+rng.uniform(-.3,.3),'chest',TIER[bm])
    if mob:W['zones'].append([round(float(x),1),round(float(z),1),8,*mob])
    a=np.hypot(px[:,0]-x,px[:,1]-z)<RAD[m]+.6;pt[a&~np.isin(pt,ORE)]=ti['none'];DONE.append((x,z,RAD[m]))
DONE=[]
# старые одинаковые развалины получают разный облик (сундук и свиток стоят на прежних местах)
for i,m in {193:'q_burnt',199:'q_barn',201:'q_house',214:'q_tower',217:'q_burnt',222:'q_house',220:'q_chapel',261:'q_stilt',316:'q_burnt',322:'q_house'}.items():
    s=S[i];assert s[0]=='r_house';s[0]=m;s[3]=round(float(rng.uniform(-.45,.45)),3);flat(s[1],s[2],RAD[m]);a=np.hypot(px[:,0]-s[1],px[:,1]-s[2])<RAD[m]+.6;pt[a&~np.isin(pt,ORE)]=ti['none'];DONE.append((s[1],s[2],RAD[m]))
    # сундук и свиток: на свободное место внутри нового дома
    q=S[i+1];u,v=CH[m];q[1]=round(s[1]+u*math.cos(s[3])+v*math.sin(s[3]),2);q[2]=round(s[2]-u*math.sin(s[3])+v*math.cos(s[3]),2);q[3]=s[3]
    if S[i+2][4]=='scroll' and math.hypot(S[i+2][1]-s[1],S[i+2][2]-s[2])<4:
        u,v={'q_house':(-.6,.9),'q_burnt':(.7,-.3),'q_barn':(.2,1.2),'q_tower':(.6,.6),'q_chapel':(0,-2.4),'q_stilt':(.8,3.1)}[m];q=S[i+2];q[1]=round(s[1]+u*math.cos(s[3])+v*math.sin(s[3]),2);q[2]=round(s[2]-u*math.sin(s[3])+v*math.cos(s[3]),2)
P=np.array([[p['x'],p['z'],p['r']] for p in W['poi'].values()]+[[a,c,16] for a,c in W['camps']])
rg={k:maximum_filter(H0,k)-minimum_filter(H0,k) for k in(7,9)}
def spot(bm,R,near=None):
    k=rg[7] if R<5 else rg[9];ST=np.array([[s[1],s[2]] for s in S]);zz,xx=np.nonzero((BI==bm)&(H0>(.55 if bm==3 else 1.1))&go&(k<(1.3 if bm<4 else 2.0)));best=None
    for i in rng.permutation(len(zz))[:1500]:
        x,z=xx[i]*2-1023.,zz[i]*2-1023.
        if abs(x)>770 and abs(z)>770 or np.hypot(ST[:,0]-x,ST[:,1]-z).min()<R+16 or (np.hypot(P[:,0]-x,P[:,1]-z)-P[:,2]).min()<R+18:continue
        if bm==1 and np.hypot(x,z-800)<70 or np.hypot(orep[:,0]-x,orep[:,1]-z).min()<R+2.5:continue
        rd=road(x,z)
        if rd<R+7:continue
        dn=min([np.hypot(a-x,c-z) for a,c,_ in DONE] or [999]);v=abs(rd-34)*.6+k[zz[i],xx[i]]*12-min(dn,170)*.5+rng.uniform(0,20)
        if dn<62:continue
        if best is None or v<best[0]:best=(v,x,z)
    if best is None:raise Exception((bm,R))
    return best[1:]
for m,bm,ch,mob in [('q_house',1,1,None),('q_mill',1,1,None),('q_tower',1,1,('husk',2)),('q_barn',1,1,('boar',2)),('q_aqua',1,0,None),('q_chapel',1,1,None),
  ('q_house',2,1,('wood',2)),('q_tower',2,1,('spider',3)),('q_aqua',2,1,None),('q_mill',2,1,('wolf',3)),('q_tomb',2,1,('spider',3)),('q_dome',2,1,('wood',2)),('q_barn',2,1,None),('q_lab',2,1,('husk',3)),
  ('q_stilt',3,1,None),('q_stilt',3,1,('toad',2)),('q_chapel',3,1,('drowned',3)),('q_tower',3,1,('drowned',2)),
  ('q_lab',4,1,('hazmat',3)),('q_dome',4,1,('shard',3)),('q_burnt',4,1,('hazmat',2)),('q_lab',4,1,('probe',3)),
  ('q_tomb',5,1,('wolf2',3)),('q_chapel',5,1,('brute',2)),('q_lab',5,1,('echo',2)),('q_tomb',5,1,('brute',1)),('q_aqua',5,0,None),('q_tower',5,1,('wolf2',3))]:
    x,z=spot(bm,RAD[m]);ruin(m,x,z,rng.uniform(-.5,.5),bm,ch,mob);print(m,bm,round(x),round(z),'дорога',round(road(x,z)))
# --- рощи и поля: в каждом краю две непохожие части, старые номера живут, лишнее становится пустым
f=fbm(13,3,151);f=(f-f.mean())/f.std();f2=fbm(60,2,152);f2/=f2.std();rg3=maximum_filter(H0,3)-minimum_filter(H0,3)
F=np.array([f[ix(*p)] for p in px]);B=np.array([BI[ix(*p)] for p in px]);nm=np.array(T)[pt];tr=np.char.startswith(nm,'tree');bu=np.isin(nm,['bush','bush_berry','bush_snow'])
cave=(abs(px[:,0])>770)&(abs(px[:,1])>770);rn=rng.random(pc);fld=F<-.62;den=F>.62
kill=fld&~cave&((tr&(rn<np.where(B==3,.6,.93)))|(bu&(rn<.45)))&(B<6);pt[kill]=ti['none'];print('в полях убрано',kill.sum())
# в чащах часть старых деревьев другой породы (тип меняется, место и номер прежние)
for bm,frm,to,q in((1,('tree_birch','tree_birch2'),'tree_maple',.45),(1,('tree_oak',),'tree_maple',.3),(2,('tree_spruce','tree_spruce2'),'tree_fir',.4),(5,('tree_snow','tree_snow2'),'tree_larch',.0)):
    m=den&(B==bm)&np.isin(nm,frm)&(rng.random(pc)<q)&~kill;pt[m]=ti[to]
m=(F>.05)&(F<.62)&(B==2)&(nm=='tree_spruce2')&(rng.random(pc)<.45)&~kill;pt[m]=ti['tree_aspen'];m=(abs(F)<.62)&(F<0)&(B==5)&(nm=='tree_snow2')&(rng.random(pc)<.5)&~kill;pt[m]=ti['tree_larch']
grid={}
def reg(x,z,q):grid.setdefault((int(x//4),int(z//4)),[]).append((x,z,q))
RR=lambda n:1.25 if n[:4]=='tree' else 1.5 if n[:4]=='rock' or n[:3]=='ore' else .35
for i in range(pc):
    if T[pt[i]]!='none':reg(px[i,0],px[i,1],RR(T[pt[i]]))
for s in S:reg(s[1],s[2],2.4)
def free(x,z,q):
    a,c=int(x//4),int(z//4)
    return all(math.hypot(x-u,z-v)>q+w for i in(-1,0,1) for j in(-1,0,1) for u,v,w in grid.get((a+i,c+j),()))
add=[]
def grow(name,mask,n,q,big):
    zz,xx=np.nonzero(mask&(H0>.7)&(rg3<(3.2 if big else 2.6)));c=0
    if len(zz)==0:return
    for i in rng.integers(0,len(zz),n*5):
        if c>=n:break
        x,z=xx[i]*2-1024+rng.uniform(0,2),zz[i]*2-1024+rng.uniform(0,2)
        if abs(x)>770 and abs(z)>770 or not free(x,z,q) or road(x,z)<(4.5 if big else 2.4) or (np.hypot(P[:,0]-x,P[:,1]-z)-P[:,2]*(1. if big else .6)).min()<0 or any(math.hypot(x-a,z-b_)<R+1.5 for a,b_,R in DONE):continue
        add.append((ti[name],x,z));reg(x,z,q);c+=1
    print(name,c,'/',n,end='; ')
A=f>.62;P_=f<-.62;cl=f2>.55
# 1 луга: клёны и берёзы / поля с колосьями; 2 лес: ельник / вересковая пустошь; 3 топь; 4 пепел; 5 снег
grow('tree_maple',A&(BI==1),330,1.15,1);grow('tree_birch',A&(BI==1),260,1.0,1);grow('bush',A&(BI==1),200,.4,0);grow('stump',A&(BI==1),22,.6,1)
grow('wheat',P_&(BI==1)&cl,2600,.27,0);grow('herb',P_&(BI==1),70,.4,0);grow('tree_oak',P_&(BI==1),14,1.6,1)
grow('tree_fir',A&(BI==2),520,1.2,1);grow('tree_spruce2',A&(BI==2),330,1.0,1);grow('stump',(BI==2)&(abs(f)<.6),90,.6,1);grow('tree_aspen',(BI==2)&(f>.05)&~A,220,1.0,1)
grow('heather',P_&(BI==2)&cl,1500,.36,0);grow('bush_berry',P_&(BI==2),110,.5,0)
grow('tree_dead',A&(BI==3),200,.9,1);grow('tree_willow',(BI==3)&(f>0)&(f<.7),90,1.4,1);grow('heather',P_&(BI==3)&cl,260,.42,0)
grow('tree_burn',A&(BI==4),330,.95,1);grow('tree_burn2',A&(BI==4),160,.8,1);grow('rock_ash',P_&(BI==4),70,1.7,1)
grow('tree_snow',A&(BI==5),480,1.15,1);grow('tree_larch',A&(BI==5),330,1.05,1);grow('rock_snow',P_&(BI==5),70,1.8,1)
# олово: +10% жил
tin=int((pt==ti['ore_tin']).sum());k=len(add);grow('ore_tin',(BI==1),7,1.6,1);grow('ore_tin',(BI==2),math.ceil(tin*.1)-4,1.6,1);print('\nолово было',tin,'стало',tin+sum(a[0]==ti['ore_tin'] for a in add[k:]))
# поваленные стволы
k=0
for i in rng.permutation(len(add)):
    t,x,z=add[i]
    if k>=46:break
    if T[t]!='heather' and T[t]!='bush' and T[t]!='stump':continue
    a=rng.uniform(0,6.28);x+=rng.uniform(-3,3);z+=rng.uniform(-3,3)
    if BI[ix(x,z)] in(1,2) and rg3[ix(x,z)]<1.2 and road(x,z)>5 and free(x,z,1.9):put('log_fallen',x,z,a);reg(x,z,2.4);k+=1
pt=np.r_[pt,np.array([a[0] for a in add],np.uint8)];px=np.r_[px,np.array([a[1:] for a in add])];W['np15']=pc
open(D+'/props.bin','wb').write(np.uint32(len(pt)).tobytes()+pt.astype(np.uint8).tobytes()+px.astype('<f4').tobytes())
open(D+'/world.bin','wb').write(H.astype('<f4').tobytes()+BI.tobytes()+b[N*N*5:]);open(D+'/flat.bin','wb').write(np.clip((H-H0)[1::2,1::2]*40,-127,127).round().astype(np.int8).tobytes())
json.dump(W,open(D+'/world.json','w'));print('st',N0,'->',len(S),'props',pc,'->',len(pt),'dh',np.abs(H-H0).max(),'зон',len(W['zones']))
G=flood(H)&flood(H,True);print('недоступные руины:',[s[:3] for s in S if s[0][:2]=='q_' and not G[ix(s[1],s[2]+0)]]);a=H>-.9;print('потеряно проходимых клеток',int((go&~G).sum()))
import collections;print(collections.Counter(np.array(T)[pt]).most_common(60))
Image.fromarray((np.dstack([np.clip(f*60+128,0,255)]*3)).astype(np.uint8)).resize((512,512)).save('/tmp/s/fmap.png')
