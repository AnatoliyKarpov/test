# 1.7: тёмный бор Рогача и Ходячая роща Корневика. Предметы мира только дописываются в конец: старые сохранения помнят их по номерам
import json,numpy as np,sys
D=__file__.rsplit('/',2)[0]+'/data';W=json.load(open(D+'/world.json'));r=open(D+'/props.bin','rb').read();pc=int(np.frombuffer(r[:4],np.uint32)[0]);pt=np.frombuffer(r[4:4+pc],np.uint8).copy();px=np.frombuffer(r[4+pc:4+pc*9],'<f4').reshape(-1,2).copy()
if 'bor' in W['poi']:pc=W['pc0'];pt=pt[:pc];px=px[:pc];W['zones']=[z for z in W['zones'] if z[3] not in('e_elk','e_tree')];[W['poi'].pop(k) for k in('bor','grove')]
W['pc0']=pc;N=1024;b=open(D+'/world.bin','rb').read();H=np.frombuffer(b[:N*N*4],'<f4').reshape(N,N);B=np.frombuffer(b[N*N*4:N*N*5],np.uint8).reshape(N,N);h=lambda x,z:H[int((z+1024)/2),int((x+1024)/2)];bi=lambda x,z:B[int((z+1024)/2),int((x+1024)/2)];T={t:i for i,t in enumerate(W['types'])};q=np.random.default_rng(71)
O=[(p['x'],p['z'],p['r']) for p in W['poi'].values()]+[(s[1],s[2],3) for s in W['st']]+[(z[0],z[1],min(z[2],14)) for z in W['zones']]+[(c['x'],c['z'],30) if isinstance(c,dict) else (c[0],c[1],30) for c in W.get('camps',[]) if not isinstance(c,str)]
wk=np.array(W.get('walk',[])).reshape(-1,2) if W.get('walk') else np.zeros((0,2))
def find(R,bio,zr,far):
    best=None
    for _ in range(6000):
        x,z=q.uniform(-620,620),q.uniform(*zr)
        if bi(x,z)!=bio:continue
        a=np.linspace(0,6.28,16,endpoint=False);P=[(x+R*k*np.cos(t),z+R*k*np.sin(t)) for t in a for k in(.35,.7,1.)];hh=np.array([h(*p) for p in P])
        if hh.min()<.8 or np.mean([bi(*p)==bio for p in P])<.9:continue
        d=min(np.hypot(x-o[0],z-o[1])-o[2]-R for o in O+far)
        if d<4:continue
        sl=np.ptp(hh);sc=sl-min(d,30)*.12
        if best is None or sc<best[0]:best=(sc,x,z,sl,d)
    return best
def grow(x,z,R,clear,kinds,step,under):
    global pt,px
    near=np.hypot(px[:pc,0]-x,px[:pc,1]-z);k=(near<clear)&(np.array([t not in(T['none'],) for t in pt[:pc]]));pt[:pc][k]=T['none']
    paths=[(q.uniform(0,6.28),q.uniform(-.5,.5)) for _ in range(2)];paths[1]=(paths[0][0]+2.4+q.uniform(-.4,.4),paths[1][1]);A=[];C=px[:pc][near<R+3].tolist();sol=[W['types'][t][:4] in('tree','rock') for t in pt[:pc][near<R+3]];C=[c for c,s in zip(C,sol) if s]
    for _ in range(9000):
        a,u=q.uniform(0,6.283),R*np.sqrt(q.uniform(0,1));X,Z=x+u*np.cos(a),z+u*np.sin(a)
        if u<clear or h(X,Z)<.5:continue
        if any(abs((a-(p0+cv*u/R)+np.pi)%(2*np.pi)-np.pi)*u<2.3 for p0,cv in paths):continue
        s=step*(1+.9*max(0,(u/R-.75)/.25))
        if min([9]+[np.hypot(X-c[0],Z-c[1]) for c in C[-900:]])<s:continue
        C.append([X,Z]);A.append((T[kinds[q.integers(len(kinds))]],X,Z))
    n=len(A)
    for _ in range(under[1]):
        a,u=q.uniform(0,6.283),R*np.sqrt(q.uniform(0,1));A.append((T[under[0][q.integers(len(under[0]))]],x+u*np.cos(a),z+u*np.sin(a)))
    pt=np.r_[pt,np.array([a[0] for a in A],np.uint8)];px=np.r_[px,np.array([a[1:] for a in A],'f4')];print('деревьев',n,'всего',len(A))
f=find(46,2,(60,480),[]);print('бор',f);_,x,z,_,_=f;grow(x,z,46,12.5,['tree_spruce','tree_spruce','tree_fir','tree_fir','tree_pine','tree_spruce2','tree_dead'],2.9,(['mushroom','mushroom_blue','glowshroom','p_branch','bones','stump','bush','herb'],90))
W['poi']['bor']=dict(x=round(x,1),z=round(z,1),r=40,y=float(h(x,z)));W['zones'].append([round(x,1),round(z,1),6,'e_elk',1])
f=find(26,2,(40,480),[(x,z,60)]);print('роща',f);_,x2,z2,_,_=f;grow(x2,z2,26,11.5,['tree_oak','tree_maple','tree_oak','tree_dead'],3.6,(['mushroom','herb','bush','p_branch','stump','glowshroom'],36))
W['poi']['grove']=dict(x=round(x2,1),z=round(z2,1),r=22,y=float(h(x2,z2)));W['zones'].append([round(x2,1),round(z2,1),5,'e_tree',1])
open(D+'/props.bin','wb').write(np.uint32(len(pt)).tobytes()+pt.astype(np.uint8).tobytes()+px.astype('<f4').tobytes());json.dump(W,open(D+'/world.json','w'));print(len(pt))
